# Komga Panel

Shows Komga as a Home Assistant sidebar panel through ingress, **signed in automatically as the Home Assistant user** who opens it. Works wherever Home Assistant works (LAN, Tailscale, the Companion app) without exposing Komga or adding another login.

## How it works

Home Assistant's ingress tells the add-on which HA user is asking (`X-Remote-User-Id` / `X-Remote-User-Name`). The add-on maps that user to a Komga API key from its options and proxies the request to Komga. HA users without a key get 403. Only the Supervisor's ingress proxy (172.30.32.2) can connect, so the user headers cannot be forged.

Komga runs under HA's dynamic ingress path (`/api/hassio_ingress/<token>/`) with two adjustments: the add-on sends the path to Komga as `X-Forwarded-Prefix` (Komga then prefixes its script and style links itself) and rewrites `window.resourceBaseUrl` in `index.html`, which the web app uses for its API calls and lazily loaded chunks.

## Configuration

| Option | Description |
| --- | --- |
| `komga_url` | Komga base URL, for example `http://192.168.1.10:25600`. |
| `users` | List of `ha_user` (the Home Assistant user **id** or **username**) and `api_key`. |

API keys: Komga: *Account settings → API keys* (Komga 1.21+). The key is sent as the `X-API-Key` header on every request; it never reaches the browser.

Find user ids under *Settings → People → Users* (advanced mode) or use the username.
