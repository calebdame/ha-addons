#!/bin/sh
# Renders the nginx config from the add-on options and starts nginx in the foreground.
# Users: every entry maps a Home Assistant user (id or username, as sent by ingress in X-Remote-User-Id /
# X-Remote-User-Name) to that person's API key. Unknown users get 403.
set -eu

OPTIONS="${OPTIONS:-/data/options.json}"
UPSTREAM="${UPSTREAM:-$(jq -r '(.komga_url // .abs_url) // empty' "$OPTIONS")}"
UPSTREAM="$(printf '%s' "$UPSTREAM" | sed 's#/*$##')"
case "$UPSTREAM" in
    http://*|https://*) ;;
    *) echo "upstream URL must start with http:// or https:// (got: $UPSTREAM)" >&2; exit 1 ;;
esac

umask 077
MAP=/etc/nginx/users.map
: > "$MAP"
n=0
jq -r '.users[]? | "\(.ha_user)\t\(.api_key)"' "$OPTIONS" | while IFS="$(printf '\t')" read -r user key; do
    case "$user" in *[!A-Za-z0-9_.@-]*|"") echo "skipping invalid ha_user: $user" >&2; continue ;; esac
    if [ -z "$key" ] || printf '%s' "$key" | grep -q '[^A-Za-z0-9._~+/=-]'; then
        echo "skipping invalid api_key for $user" >&2; continue
    fi
    esc="$(printf '%s' "$user" | sed 's/[.]/\\./g')"
    printf '    "~^%s\\|" "%s";\n    "~\\|%s$" "%s";\n' "$esc" "$key" "$esc" "$key" >> "$MAP"
done
n="$(grep -c '~^' "$MAP" || true)"

if [ "${ALLOW_ALL:-0}" = "1" ]; then
    ACCESS_RULES="allow all;"
else
    ACCESS_RULES="allow 172.30.32.2; deny all;"
fi

sed -e "s#@UPSTREAM@#${UPSTREAM}#g" -e "s#@ACCESS_RULES@#${ACCESS_RULES}#g" \
    /etc/nginx/templates/panel.conf > /etc/nginx/conf.d/panel.conf
sed -i 's/^worker_processes .*/worker_processes 1;/' /etc/nginx/nginx.conf

echo "Panel: proxying ingress to ${UPSTREAM} for ${n} user(s)"
exec nginx -g 'daemon off;'
