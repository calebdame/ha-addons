# Roku ECP Proxy

Lets Home Assistant control a Roku TV that is behind a second router (for example a travel router in front of the TV), without a Tailscale subnet route or a helper computer.

Roku's External Control Protocol (ECP, port 8060) answers `403 Forbidden` unless the HTTP `Host` header is the TV's own IP address. A plain port forward on the router therefore fails, because Home Assistant sends the router's address as `Host`. This add-on is a tiny nginx proxy on the Home Assistant host that forwards ECP requests to the router's port forward and sets `Host` to the TV's address.

```
Home Assistant Roku integration (host 127.0.0.1)
  -> add-on 127.0.0.1:8060 (Host rewritten to <roku_ip>:8060)
  -> router WAN <target> (port forward TCP 8060 -> TV)
  -> Roku TV
```

## Setup

1. On the router in front of the TV, forward WAN TCP 8060 to the TV's port 8060. Restrict the source to the Home Assistant host if the router allows it.
2. On the TV: *Settings → System → Advanced system settings → Control by mobile apps → Network access* = **Permissive** (the default mode refuses requests from other subnets).
3. Set `target` (router WAN address and port) and `roku_ip` (the TV's address behind the router) and start the add-on.
4. Point the Roku integration at `127.0.0.1` (*Settings → Devices & services → Roku → Reconfigure*).

## Configuration

| Option | Description |
| --- | --- |
| `target` | `host:port` of the router's port forward, for example `192.168.0.58:8060`. |
| `roku_ip` | The TV's own IP address behind the router; used as the `Host` header. |
| `listen_port` | Port on the Home Assistant host (default 8060). |
| `allowed_clients` | Addresses/CIDRs that may use the proxy. Default: the host itself and the add-on network (`172.30.32.0/23`), so other add-ons such as AppDaemon can use `http://172.30.32.1:8060`. |

## Security

The proxy listens on the host network but only answers the allowed clients; everyone else gets 403. It passes requests through unchanged apart from the `Host` header.
