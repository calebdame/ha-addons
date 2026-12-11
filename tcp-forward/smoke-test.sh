#!/bin/sh
# CI smoke test: a forward reaches a local TCP service. $1 = local image name.
set -eu
dir="$(mktemp -d)"
printf '{"forwards":[{"name":"t","listen_port":18555,"target":"127.0.0.1:18554"}],"allowed_clients":["127.0.0.1"]}' > "$dir/options.json"
python3 -m http.server 18554 --bind 127.0.0.1 --directory "$dir" >/dev/null 2>&1 &
srv=$!
docker run -d --name tcpf --network host -v "$dir/options.json:/data/options.json:ro" "$1"
sleep 3
docker logs tcpf
code="$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:18555/options.json)"
kill "$srv"
echo "status: $code"
[ "$code" = 200 ]
