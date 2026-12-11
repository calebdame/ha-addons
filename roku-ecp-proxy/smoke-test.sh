#!/bin/sh
# CI smoke test: the proxy forwards to a fake Roku and rewrites the Host header. $1 = local image name.
set -eu
dir="$(mktemp -d)"
printf '{"target":"127.0.0.1:18060","roku_ip":"10.1.2.3","listen_port":18061,"allowed_clients":["127.0.0.1"]}' > "$dir/options.json"
cat > "$dir/fakeroku.py" <<'PY'
import http.server
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        ok = self.headers["Host"] == "10.1.2.3:8060"
        self.send_response(200 if ok else 403); self.end_headers()
        self.wfile.write(b"<device-info/>" if ok else b"bad host")
    def log_message(self, *a): pass
http.server.HTTPServer(("127.0.0.1", 18060), H).serve_forever()
PY
python3 "$dir/fakeroku.py" &
fake=$!
docker run -d --name ecp --network host -v "$dir/options.json:/data/options.json:ro" "$1"
sleep 3
docker logs ecp
code="$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:18061/query/device-info)"
kill "$fake"
echo "status: $code"
[ "$code" = 200 ]
