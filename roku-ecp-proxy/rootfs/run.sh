#!/bin/sh
# Renders the nginx config from the add-on options and starts nginx in the foreground.
set -eu

OPTIONS=/data/options.json
opt() { jq -r "$1 // empty" "$OPTIONS"; }

TARGET="${TARGET:-$(opt .target)}"
ROKU_IP="${ROKU_IP:-$(opt .roku_ip)}"
LISTEN_PORT="${LISTEN_PORT:-$(opt .listen_port)}"
LISTEN_PORT="${LISTEN_PORT:-8060}"

case "$TARGET" in
    *[!0-9A-Za-z.:-]*|"") echo "target must be host:port (got: $TARGET)" >&2; exit 1 ;;
esac
case "$ROKU_IP" in
    *[!0-9.]*|"") echo "roku_ip must be an IPv4 address (got: $ROKU_IP)" >&2; exit 1 ;;
esac

if [ "${ALLOW_ALL:-0}" = "1" ]; then
    ACCESS_RULES="    allow all;"
else
    ACCESS_RULES=""
    for c in $(jq -r '.allowed_clients[]?' "$OPTIONS"); do
        case "$c" in
            *[!0-9./:a-fA-F]*) echo "skipping invalid allowed_clients entry: $c" >&2; continue ;;
        esac
        ACCESS_RULES="${ACCESS_RULES}    allow ${c};
"
    done
    ACCESS_RULES="${ACCESS_RULES}    deny all;"
fi

awk -v t="$TARGET" -v r="$ROKU_IP" -v p="$LISTEN_PORT" -v a="$ACCESS_RULES" '
    { gsub(/@TARGET@/, t); gsub(/@ROKU_IP@/, r); gsub(/@LISTEN_PORT@/, p) }
    /^@ACCESS_RULES@$/ { print a; next }
    { print }' /etc/nginx/templates/roku-ecp.conf > /etc/nginx/conf.d/roku-ecp.conf

sed -i 's/^worker_processes .*/worker_processes 1;/' /etc/nginx/nginx.conf

echo "Roku ECP Proxy: :${LISTEN_PORT} -> ${TARGET} (Host ${ROKU_IP}:8060)"
exec nginx -g 'daemon off;'
