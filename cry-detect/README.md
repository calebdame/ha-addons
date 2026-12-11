# Cry Detect

Sound-level crying detector for baby cameras. It listens to each camera's audio over RTSP and sets a binary sensor in Home Assistant (for example `binary_sensor.calvin_crying_sound`, device class `sound`) while sustained loud sound is heard. Automations decide what to do with it (push notifications, lights).

Camera AI "baby crying" detection can miss real crying; this add-on only looks at loudness relative to the room, which makes it predictable and easy to tune.

## How it decides

- ffmpeg decodes the audio to 16 kHz mono; the add-on computes the RMS level of every 0.1 s block and keeps each second's peak.
- **Room baseline:** the median of the last 2 minutes of *quiet* seconds (loud seconds never raise it). After every (re)connect the baseline is learned for `learn_seconds` and the sensor cannot turn on meanwhile.
- **Loud second:** peak above `loud_db` **and** above baseline + `above_baseline_db`.
- **On:** at least `on_loud_seconds` of the last `window_seconds` seconds were loud.
- **Off:** `off_quiet_seconds` without a loud second.

Timing is counted in seconds of audio, not wall-clock time.

Sensor attributes: `level_dbfs` (last second's peak), `baseline_dbfs`, `threshold_dbfs`, `loud_seconds`, the configured thresholds and the add-on version. States created through the API are not kept across Home Assistant restarts, so the add-on re-posts the state every 60 seconds and on every reconnect.

## Configuration

| Option | Default | Description |
| --- | --- | --- |
| `cameras` | | List of `name`, `url`, optional `username`/`password`, `entity_id`, optional `friendly_name`. `{username}` and `{password}` in `url` are replaced by the URL-encoded fields, so the password stays in a password field. |
| `loud_db` | `-40` | Loudness floor in dBFS. |
| `above_baseline_db` | `20` | Margin above the room baseline. |
| `window_seconds` | `10` | Sliding window length. |
| `on_loud_seconds` | `8` | Loud seconds in the window that turn the sensor on. |
| `off_quiet_seconds` | `45` | Quiet seconds that turn it off. |
| `learn_seconds` | `60` | Baseline learning time after every (re)connect. |
| `health_port` | `8097` | Read-only JSON status page on the host network (`/` always 200, `/ok` 503 when no audio arrived for 60 s). |

Any stream that carries the camera's audio works; a Reolink sub stream (`h264Preview_01_sub`) has the same audio as the main stream at a fraction of the bandwidth.

## Requirements

- `homeassistant_api` access (built in): the add-on writes the sensor through the Supervisor.
- Host network, so it can reach cameras on the LAN.
