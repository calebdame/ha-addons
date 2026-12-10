#!/bin/sh
# Renders the nginx config from the add-on options and starts nginx in the foreground.
set -eu

OPTIONS=/data/options.json
QBT_URL="${QBT_URL:-}"
if [ -z "$QBT_URL" ] && [ -f "$OPTIONS" ]; then
    QBT_URL="$(jq -r '.qbt_url // empty' "$OPTIONS")"
fi
QBT_URL="${QBT_URL:-http://192.168.0.109:8078}"
# nginx proxy_pass must not carry a path here; strip trailing slashes.
QBT_URL="$(printf '%s' "$QBT_URL" | sed 's#/*$##')"

case "$QBT_URL" in
    http://*|https://*) ;;
    *) echo "qbt_url must start with http:// or https:// (got: $QBT_URL)" >&2; exit 1 ;;
esac

# Only the Supervisor's ingress proxy may connect, unless ALLOW_ALL=1 (local testing).
if [ "${ALLOW_ALL:-0}" = "1" ]; then
    ACCESS_RULES="allow all;"
else
    ACCESS_RULES="allow 172.30.32.2; deny all;"
fi

sed -e "s#@QBT_URL@#${QBT_URL}#g" -e "s#@ACCESS_RULES@#${ACCESS_RULES}#g" \
    /etc/nginx/templates/qbt-ui.conf > /etc/nginx/conf.d/qbt-ui.conf

sed -i 's/^worker_processes .*/worker_processes 1;/' /etc/nginx/nginx.conf

echo "qBittorrent UI: proxying ingress to ${QBT_URL}"
exec nginx -g 'daemon off;'
