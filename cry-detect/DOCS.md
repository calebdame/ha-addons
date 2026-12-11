# Cry Detect

1. Add one entry per camera under **cameras**: an RTSP `url` with the camera's audio (use `{username}`/`{password}` placeholders and fill the username/password fields), and the `entity_id` to create, for example `binary_sensor.calvin_crying_sound`.
2. Start the add-on. For the first minute after every (re)connect it learns the room's background level and never reports crying.
3. Build an automation on the binary sensor (state `on`).

Tuning: watch the sensor's `level_dbfs` and `baseline_dbfs` attributes while the room is quiet and while the baby cries. Raise `loud_db` or `above_baseline_db` if talking or play triggers it; lower `on_loud_seconds` if short cries are missed.

Status page: `http://<home-assistant-ip>:18097/` (read-only JSON).
