# Tautulli from the LinuxServer.io image (multi-arch, s6-overlay). Home Assistant maps the add-on's own config
# folder (addon_config) to /config, which is exactly where the image keeps tautulli.db, config.ini and backups.
FROM lscr.io/linuxserver/tautulli:2.13.2

ARG VERSION=dev
LABEL io.hass.type="addon" \
      io.hass.version="${VERSION}" \
      org.opencontainers.image.title="Tautulli" \
      org.opencontainers.image.source="https://github.com/calebdame/ha-addons" \
      org.opencontainers.image.licenses="MIT"
