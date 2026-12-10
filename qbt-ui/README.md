# qBittorrent UI

Shows the Web UI of a qBittorrent server as a Home Assistant sidebar panel ("Torrents"), behind the Home Assistant login and reachable through Home Assistant ingress (including the Companion app).

The add-on is a small nginx reverse proxy. It does not contain a UI of its own: it passes the page and the `/api/v2` calls through to qBittorrent, so whatever qBittorrent serves (the built-in UI or an alternative Web UI such as VueTorrent) appears in the panel. The UI must use relative URLs, which VueTorrent and the built-in UI do.

## Configuration

| Option | Description |
| --- | --- |
| `qbt_url` | Base URL of the qBittorrent Web UI, for example `http://192.168.0.10:8080`. |

## qBittorrent settings

Requests reach qBittorrent from the Home Assistant host's IP address. Either log in once inside the panel, or add the Home Assistant host to *Options → Web UI → Bypass authentication for clients in whitelisted IP subnets* (for example `192.168.1.50/32`). The panel itself is only reachable for logged-in Home Assistant users, but anyone who can reach qBittorrent from that IP can then use it without a password.

Host header validation can stay enabled: the add-on sends qBittorrent's own address as the Host header and drops the forwarding headers that Home Assistant adds.

## Security

Only the Home Assistant Supervisor's ingress proxy (172.30.32.2) may connect to the add-on; it exposes no ports.
