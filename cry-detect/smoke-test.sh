#!/bin/sh
# CI smoke test: a generated tone is detected as "crying" and posted to a fake Home Assistant API. $1 = local image name.
set -eu
dir="$(mktemp -d)"
cat > "$dir/options.json" <<'JSON'
{"cameras": [{"name": "test", "url": "/tmp/t/tone.mka", "entity_id": "binary_sensor.test_crying_sound"}],
 "loud_db": -40, "above_baseline_db": 20, "window_seconds": 10, "on_loud_seconds": 8,
 "off_quiet_seconds": 45, "learn_seconds": 5, "health_port": 18097}
JSON
# 20 s of near-silence, then 20 s of a loud tone.
docker run --rm -v "$dir:/tmp/t" --entrypoint sh "$1" -c \
  'ffmpeg -loglevel error -f lavfi -i "sine=f=440:d=20,volume=0.0005" -f lavfi -i "sine=f=440:d=20,volume=0.5" -filter_complex "[0][1]concat=n=2:v=0:a=1" -c:a pcm_s16le /tmp/t/tone.mka'
cat > "$dir/fakeha.py" <<'PY'
import http.server, sys
class H(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        body = self.rfile.read(int(self.headers["Content-Length"])).decode()
        print(self.path, body, flush=True)
        self.send_response(200); self.end_headers(); self.wfile.write(b"{}")
    def log_message(self, *a): pass
http.server.HTTPServer(("127.0.0.1", 18123), H).serve_forever()
PY
docker run -d --name cry --network host -v "$dir:/tmp/t" -e CRY_DETECT_OPTIONS=/tmp/t/options.json \
  -e CRY_DETECT_HA_URL=http://127.0.0.1:18123/api -e SUPERVISOR_TOKEN=x \
  --entrypoint sh "$1" -c 'python3 /tmp/t/fakeha.py > /tmp/t/posts.log & exec python3 /cry_detect.py'
# The file is decoded faster than real time (detection counts seconds of audio, not wall-clock time).
sleep 8
docker logs cry
cat "$dir/posts.log"
grep -q '"state": "on"' "$dir/posts.log"
echo "smoke test ok: crying detected"
