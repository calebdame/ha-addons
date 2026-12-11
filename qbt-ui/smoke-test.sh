#!/bin/sh
# CI smoke test: the proxy starts and answers. $1 = local image name.
set -eu
docker run -d --name qbt-ui -e ALLOW_ALL=1 -e QBT_URL=http://example.com -p 8099:8099 "$1"
sleep 3
docker logs qbt-ui
curl -fsS -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8099/
