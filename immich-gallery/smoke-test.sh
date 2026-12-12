#!/bin/sh
# CI smoke test: start the image with a dummy upstream and check that only the allowed paths are served.
set -eu
IMAGE="$1"
dir="$(mktemp -d)"
printf '{"immich_url":"http://127.0.0.1:9","api_key":"dummy-key"}' > "$dir/options.json"
cid="$(docker run -d -e ALLOW_ALL=1 -v "$dir/options.json:/data/options.json:ro" -p 18099:8099 "$IMAGE")"
trap 'docker rm -f "$cid" >/dev/null 2>&1 || true; rm -rf "$dir"' EXIT
sleep 2
code() { curl -s -o /dev/null -w '%{http_code}' "$@"; }
[ "$(code http://127.0.0.1:18099/)" = 200 ] || { echo "index not served" >&2; exit 1; }
[ "$(code http://127.0.0.1:18099/api/users/me)" = 404 ] || { echo "other API path not refused" >&2; exit 1; }
[ "$(code -X DELETE http://127.0.0.1:18099/api/search/metadata)" = 403 ] || { echo "non-POST search not refused" >&2; exit 1; }
[ "$(code -X DELETE http://127.0.0.1:18099/api/assets/00000000-0000-0000-0000-000000000000/thumbnail)" = 403 ] \
    || { echo "non-GET asset call not refused" >&2; exit 1; }
echo "smoke test ok"
