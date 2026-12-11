# TCP Forward

Forwards TCP ports on the Home Assistant host to devices on the LAN, using nginx's stream module (plain TCP, no protocol handling).

Typical use: reach LAN-only devices from a phone over Tailscale without a separate relay computer. With the Tailscale add-on running on Home Assistant, a forward on port 9000 to a camera's `192.168.0.10:9000` makes the camera reachable as `<home-assistant tailnet name>:9000` (for example in the Reolink app), even if the camera itself is blocked from the internet.

## Configuration

| Option | Description |
| --- | --- |
| `forwards` | List of `name`, `listen_port` (port on the Home Assistant host) and `target` (`host:port`). |
| `allowed_clients` | Source addresses/CIDRs that may connect (default: the Tailscale range `100.64.0.0/10` and `192.168.0.0/24`). Everyone else is refused. An empty list allows everyone. |

Ports must not collide with anything else on the host (Home Assistant 8123, add-ons with host networking).

## Security

Forwards are reachable from the LAN and, with the Tailscale add-on, from your tailnet. Only forward to devices you would expose to those networks anyway, and use `allowed_clients` to narrow it.
