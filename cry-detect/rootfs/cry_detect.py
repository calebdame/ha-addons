#!/usr/bin/env python3
"""Cry Detect add-on: sound-level crying detector for baby cameras.

For every configured camera, ffmpeg decodes the RTSP audio to 16 kHz mono PCM and the add-on computes the RMS
level of every 0.1 s block. Each second's peak level is compared with the room: a second is "loud" when its peak is above both the
loudness floor and the room's 2-minute quiet median plus a margin. The camera's binary sensor turns on when
enough seconds of the sliding window were loud, and off again after a quiet stretch. Only quiet seconds feed
the baseline, so long crying does not raise it. After every (re)connect the baseline is learned first and no
alert can fire meanwhile.

The sensor is written through the Supervisor's Home Assistant API (POST /api/states/<entity_id>). Such states
are not stored across Home Assistant restarts, so the add-on re-posts every 60 seconds and on every reconnect.
A small read-only JSON status page on health_port serves the add-on watchdog and Uptime Kuma.
"""
import array
import http.server
import math
import json
import os
import re
import statistics
import subprocess
import sys
import threading
import time
import urllib.parse
import urllib.request
from collections import deque

OPTIONS_FILE = os.environ.get("CRY_DETECT_OPTIONS", "/data/options.json")
HA_URL = os.environ.get("CRY_DETECT_HA_URL", "http://supervisor/core/api")
TOKEN = os.environ.get("SUPERVISOR_TOKEN", "")
VERSION = os.environ.get("CRY_DETECT_VERSION", "dev")
RATE = 16000
CHUNKS_PER_SECOND = 10
CHUNK_BYTES = 2 * RATE // CHUNKS_PER_SECOND  # 0.1 s of s16 mono

STATUS = {}  # name -> dict shown on the health page
STATUS_LOCK = threading.Lock()


def log(msg):
    print(time.strftime("%Y-%m-%d %H:%M:%S ") + msg, flush=True)


def load_options():
    with open(OPTIONS_FILE) as f:
        return json.load(f)


def stream_url(cam):
    url = cam["url"]
    for key in ("username", "password"):
        url = url.replace("{" + key + "}", urllib.parse.quote(cam.get(key) or "", safe=""))
    return url


def redact(url):
    return re.sub(r"//[^@/]*@", "//", url)


class Camera:
    def __init__(self, cam, opts):
        self.name = cam["name"]
        self.url = stream_url(cam)
        self.entity_id = cam["entity_id"]
        self.friendly_name = cam.get("friendly_name") or f"{self.name.capitalize()} crying (sound)"
        self.loud_db = float(opts["loud_db"])
        self.above = float(opts["above_baseline_db"])
        self.window = int(opts["window_seconds"])
        self.on_loud = int(opts["on_loud_seconds"])
        self.off_quiet = int(opts["off_quiet_seconds"])
        self.learn = int(opts["learn_seconds"])

    def set_status(self, **kw):
        with STATUS_LOCK:
            STATUS.setdefault(self.name, {}).update(kw, updated=time.time())

    def publish(self, on, level, base, loud_count):
        attrs = {
            "friendly_name": self.friendly_name,
            "device_class": "sound",
            "icon": "mdi:emoticon-cry-outline" if on else "mdi:emoticon-happy-outline",
            "level_dbfs": round(level, 1),
            "baseline_dbfs": None if base is None else round(base, 1),
            "threshold_dbfs": round(self.loud_db if base is None else max(self.loud_db, base + self.above), 1),
            "floor_dbfs": self.loud_db,
            "above_baseline_db": self.above,
            "loud_seconds": loud_count,
            "window_seconds": self.window,
            "on_loud_seconds": self.on_loud,
            "source": "cry-detect add-on " + VERSION,
        }
        body = json.dumps({"state": "on" if on else "off", "attributes": attrs}).encode()
        req = urllib.request.Request(f"{HA_URL}/states/{self.entity_id}", data=body, method="POST",
                                     headers={"Authorization": "Bearer " + TOKEN,
                                              "Content-Type": "application/json"})
        try:
            urllib.request.urlopen(req, timeout=10).read()
            self.set_status(last_post_ok=time.time())
        except Exception as e:  # HA restarting, network blip: the next post retries
            log(f"{self.name}: Home Assistant update failed: {e}")
            self.set_status(last_post_error=str(e))

    def run(self):
        while True:
            try:
                self.listen()
            except Exception as e:
                log(f"{self.name}: error: {e}")
            self.set_status(connected=False)
            log(f"{self.name}: audio stream ended, retrying in 10 s")
            time.sleep(10)

    def listen(self):
        if self.url.startswith("rtsp"):
            # TCP, and a 15 s socket timeout so a stalled stream reconnects instead of hanging.
            src = ["-rtsp_transport", "tcp", "-timeout", "15000000"]
        else:
            src = []
        # Raw 16 kHz mono PCM on stdout; levels are computed here. (ffmpeg's astats/ametadata text output is
        # written through a 32 KB buffer, so it arrives in ~25 s bursts and cannot drive per-second decisions.)
        cmd = ["ffmpeg", "-hide_banner", "-nostats", "-loglevel", "error", *src, "-i", self.url,
               "-vn", "-ac", "1", "-ar", str(RATE), "-f", "s16le", "-"]
        p = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0)
        seconds = deque(maxlen=self.window)  # one bool per second of audio: was that second loud?
        history = deque(maxlen=120)          # quiet per-second peaks: the room baseline
        crying, last_push = False, 0.0
        audio_t, last_loud = 0.0, -1e9       # audio time in seconds since connect (sample count based)
        sec_peak, chunk_in_sec = -120.0, 0
        self.publish(False, -120.0, None, 0)  # (re)create the sensor on every (re)connect
        self.set_status(connected=True, crying=False, learning=True, connected_since=time.time())
        log(f"{self.name}: listening ({redact(self.url)})")
        try:
            while True:
                buf = read_exact(p.stdout, CHUNK_BYTES)
                if buf is None:
                    break
                sec_peak = max(sec_peak, rms_dbfs(buf))
                chunk_in_sec += 1
                if chunk_in_sec < CHUNKS_PER_SECOND:
                    continue
                chunk_in_sec = 0
                audio_t += 1.0
                now = time.time()
                self.set_status(level_dbfs=round(sec_peak, 1), last_audio=now)
                if len(history) < self.learn:  # learn the room first; never alert while learning
                    history.append(sec_peak)
                    if now - last_push > 60:
                        self.publish(False, sec_peak, None, 0); last_push = now
                    sec_peak = -120.0
                    continue
                base = statistics.median(history)
                loud = sec_peak > max(self.loud_db, base + self.above)
                if not loud:
                    history.append(sec_peak)  # only quiet seconds feed the baseline
                seconds.append(loud)
                if loud:
                    last_loud = audio_t
                loud_count = sum(seconds)
                self.set_status(learning=False, baseline_dbfs=round(base, 1), loud_seconds=loud_count)
                if not crying and loud_count >= self.on_loud:
                    crying = True
                    log(f"{self.name}: CRYING (peak {sec_peak:.1f} dBFS, room baseline {base:.1f})")
                    self.publish(True, sec_peak, base, loud_count); last_push = now
                    self.set_status(crying=True, last_crying=now)
                elif crying and audio_t - last_loud > self.off_quiet:
                    crying = False
                    log(f"{self.name}: quiet again")
                    self.publish(False, sec_peak, base, loud_count); last_push = now
                    self.set_status(crying=False)
                elif now - last_push > 60:  # keep the state alive (API states are lost on HA restarts)
                    self.publish(crying, sec_peak, base, loud_count); last_push = now
                sec_peak = -120.0
        finally:
            if p.poll() is None:
                p.kill()
            p.wait()


def read_exact(f, n):
    data = b""
    while len(data) < n:
        part = f.read(n - len(data))
        if not part:
            return None
        data += part
    return data


def rms_dbfs(buf):
    """RMS level of signed 16-bit little-endian samples in dBFS (full scale = 0 dB), like ffmpeg astats."""
    samples = array.array("h")
    samples.frombytes(buf)
    if sys.byteorder != "little":
        samples.byteswap()
    if not samples:
        return -120.0
    ms = sum(x * x for x in samples) / len(samples)
    if ms <= 0:
        return -120.0
    return max(-120.0, 10 * math.log10(ms / (32768.0 * 32768.0)))


class Health(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        now = time.time()
        with STATUS_LOCK:
            cams = {k: dict(v) for k, v in STATUS.items()}
        ok = bool(cams) and all(now - c.get("last_audio", 0) < 60 for c in cams.values())
        body = json.dumps({"ok": ok, "version": VERSION, "cameras": cams}, indent=1).encode()
        self.send_response(200 if ok or self.path != "/ok" else 503)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


def main():
    opts = load_options()
    if not TOKEN:
        log("SUPERVISOR_TOKEN missing: sensor updates will fail (homeassistant_api must be enabled)")
    cams = [Camera(c, opts) for c in opts["cameras"]]
    log(f"cry-detect {VERSION}: {len(cams)} camera(s); floor {opts['loud_db']} dBFS, +{opts['above_baseline_db']} dB, "
        f"{opts['on_loud_seconds']} of {opts['window_seconds']} s, off after {opts['off_quiet_seconds']} s quiet")
    for cam in cams:
        threading.Thread(target=cam.run, name=cam.name, daemon=True).start()
    srv = http.server.ThreadingHTTPServer(("0.0.0.0", int(opts.get("health_port", 8097))), Health)
    srv.serve_forever()


if __name__ == "__main__":
    main()
