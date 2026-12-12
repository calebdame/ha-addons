# Tautulli

The web interface is on port 8181 of the Home Assistant host (also linked from the add-on page).

## Data

Everything Tautulli keeps (`tautulli.db`, `config.ini`, logs, backups, cached images) lives in this add-on's
config folder: `/addon_configs/<repository>_tautulli/` (the `addon_configs` Samba share). It is included in Home
Assistant backups.

## Moving an existing Tautulli here

1. Stop the old Tautulli.
2. Stop this add-on, copy the old Tautulli's config folder contents (`tautulli.db`, `config.ini`, `backups/`, ...)
   into the add-on config folder, start the add-on.
3. In Tautulli, Settings > Plex Media Server: point it at the Plex server's current address if it changed.

## Home Assistant

Add the built-in **Tautulli** integration (host = the Home Assistant IP, port 8181, API key from Tautulli
Settings > Web Interface) to get Plex activity sensors.
