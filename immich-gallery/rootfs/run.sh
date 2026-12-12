#!/bin/sh
# Renders the nginx config from the add-on options and starts nginx in the foreground.
# The gallery page (/www) talks only to the few read-only Immich endpoints allowed in panel.conf;
# nginx adds the API key, so the key never reaches the browser.
set -eu

OPTIONS="${OPTIONS:-/data/options.json}"
UPSTREAM="$(jq -r '.immich_url // empty' "$OPTIONS" | sed 's#/*$##')"
KEY="$(jq -r '.api_key // empty' "$OPTIONS")"
case "$UPSTREAM" in
    http://*|https://*) ;;
    *) echo "immich_url must start with http:// or https:// (got: $UPSTREAM)" >&2; exit 1 ;;
esac
case "$UPSTREAM" in
    *[!A-Za-z0-9.:/_-]*) echo "immich_url has unexpected characters" >&2; exit 1 ;;
esac
if [ -z "$KEY" ] || printf '%s' "$KEY" | grep -q '[^A-Za-z0-9._~+/=-]'; then
    echo "api_key is empty or has unexpected characters; set it in the add-on options" >&2
    exit 1
fi

if [ "${ALLOW_ALL:-0}" = "1" ]; then
    ACCESS_RULES="allow all;"
else
    ACCESS_RULES="allow 172.30.32.2; deny all;"
fi

umask 077
sed -e "s#@UPSTREAM@#${UPSTREAM}#g" -e "s#@ACCESS_RULES@#${ACCESS_RULES}#g" -e "s#@API_KEY@#${KEY}#g" \
    /etc/nginx/templates/panel.conf > /etc/nginx/conf.d/panel.conf
sed -i 's/^worker_processes .*/worker_processes 1;/' /etc/nginx/nginx.conf

echo "Immich Gallery: read-only proxy to ${UPSTREAM}"
exec nginx -g 'daemon off;'
