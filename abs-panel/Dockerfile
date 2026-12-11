FROM docker.io/library/nginx:1.29-alpine

RUN apk add --no-cache jq \
    && rm -f /etc/nginx/conf.d/default.conf

COPY rootfs/ /

ARG VERSION=dev
LABEL io.hass.type="addon" \
      io.hass.version="${VERSION}" \
      org.opencontainers.image.title="Audiobookshelf Panel" \
      org.opencontainers.image.source="https://github.com/calebdame/ha-addons" \
      org.opencontainers.image.licenses="MIT"

ENTRYPOINT ["/run.sh"]
