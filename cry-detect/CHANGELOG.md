# Changelog

## 0.2.1

- Status page moved to port 18097 (8097 is taken on some hosts) and bound before any camera stream is opened.

## 0.2.0

- Thresholds and an on/off switch per camera can come from Home Assistant helpers (read every 30 s).
- New sound level sensor per camera (loudest second of every 10 s) for history graphs.
- Reconnect backoff (10 s doubling to 5 min) when a stream keeps dropping.

## 0.1.0

- First release: per-camera loudness detector (floor, margin over the room's 2-minute quiet median, N loud seconds out of a window, quiet timeout), binary sensor with level attributes through the Supervisor API, JSON status page for the watchdog and Uptime Kuma.
