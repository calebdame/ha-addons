#!/bin/sh
# CI smoke test: the proxy forwards to fake Rokus and rewrites the Host header, for the main TV
# and for an extra_tvs entry on 127.0.0.2. $1 = local image name.
set -eu
dir="$(mktemp -d)"
printf '{"target":"127.0.0.1:18060","roku_ip":"10.1.2.3","listen_port":18061,"allowed_clients":["127.0.0.1"],"extra_tvs":[{"listen_ip":"127.0.0.2","target":"127.0.0.1:18062","roku_ip":"10.1.2.4"}]}' > "$dir/options.json"
cat > "$dir/fakeroku.py" <<'PY'
import http.server, sys
port, want = int(sys.argv[1]), sys.argv[2]
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        ok = self.headers["Host"] == want
        self.send_response(200 if ok else 403); self.end_headers()
        self.wfile.write(b"<device-info/>" if ok else b"bad host")
    def log_message(self, *a): pass
http.server.HTTPServer(("127.0.0.1", port), H).serve_forever()
PY
python3 "$dir/fakeroku.py" 18060 10.1.2.3:8060 &
fake1=$!
python3 "$dir/fakeroku.py" 18062 10.1.2.4:8060 &
fake2=$!
docker run -d --name ecp --network host -v "$dir/options.json:/data/options.json:ro" "$1"
sleep 3
docker logs ecp
code1="$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:18061/query/device-info)"
code2="$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.2:18061/query/device-info)"
kill "$fake1" "$fake2"
echo "status: main $code1, extra $code2"
[ "$code1" = 200 ] && [ "$code2" = 200 ]
