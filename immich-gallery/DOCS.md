# Immich Gallery

## Setup

1. In Immich, open **Account Settings > API Keys > New API Key**. The key needs at least `asset.read`,
   `asset.view` and `asset.download`.
2. In the add-on **Configuration**, set **Immich URL** (for example `http://192.168.1.10:2283`) and **API key**.
3. Start the add-on and turn on **Show in sidebar**.

## Who sees what

Every Home Assistant user who can open the panel sees the photos of the Immich account that owns the key
(its timeline: not archived, hidden or locked items). Use a key from an account whose photos everyone in the
household may see.

## How it works

nginx serves a small static page and proxies three Immich endpoints, adding the key:

- `POST /api/search/metadata` (pages through the timeline)
- `GET /api/assets/<id>/thumbnail` (thumbnails and previews)
- `GET /api/assets/<id>/video/playback`

Every other API path returns 404. Only Home Assistant ingress (172.30.32.2) may connect.
