# Signal TV Guide: static web app + stream proxy + periodic guide rebuild,
# all from scripts/serve.py. Standard library only, so no pip layer.
#
# Base pinned by tag and digest; bump both together.
FROM python:3.12.15-slim-trixie@sha256:a0f57064cbdcd6285fa45f51237ab0b35ea8ebaed06a1f5973e89e19dfb86704

# Debian security updates published since the base image was built (openssl,
# zlib, zstd, apt as of 2026-12-07): the python base lags Debian, so a rebuild
# alone does not pick them up.
RUN apt-get update \
 && apt-get upgrade -y --no-install-recommends \
 && rm -rf /var/lib/apt/lists/*

# COUNTRIES: iptv-org playlist prefixes to build, e.g. us,ca,uk.
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    COUNTRIES=us

WORKDIR /app
COPY scripts/ scripts/
COPY web/index.html web/app.css web/app.js web/receiver.html web/receiver.js web/
# Owned by the app user, so a named volume mounted here starts out writable.
RUN install -d -o 1000 -g 1000 /data

# Runs as an unprivileged UID; the root filesystem can be read-only because
# the only thing written is the guide data, which goes to /data (mount an
# emptyDir there).
USER 1000:1000
EXPOSE 8080
VOLUME ["/data"]

# Healthy once the first guide build has landed (/healthz is 503 until then).
HEALTHCHECK --interval=30s --timeout=5s --start-period=2m --retries=3 \
    CMD ["python3", "-c", "import urllib.request as u; u.urlopen('http://127.0.0.1:8080/healthz', timeout=4)"]

CMD ["python3", "scripts/serve.py", "--host", "0.0.0.0", "--port", "8080", "--data", "/data", "--refresh", "1"]
