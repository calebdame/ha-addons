FROM docker.io/library/python:3.13-alpine

RUN apk add --no-cache ffmpeg

COPY rootfs/ /

ARG VERSION=dev
ENV CRY_DETECT_VERSION="${VERSION}" PYTHONUNBUFFERED=1
LABEL io.hass.type="addon" \
      io.hass.version="${VERSION}" \
      org.opencontainers.image.title="Cry Detect" \
      org.opencontainers.image.source="https://github.com/calebdame/ha-addons" \
      org.opencontainers.image.licenses="MIT"

ENTRYPOINT ["python3", "/cry_detect.py"]
