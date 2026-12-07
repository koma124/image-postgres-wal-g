ARG POSTGRES_VERSION=latest
ARG WALG_VERSION=3.0.9

FROM ubuntu:26.04 AS ubuntu-base
RUN apt-get update \
    && apt-get install --no-install-recommends -y ca-certificates curl \
    && rm -rf /var/lib/apt/lists/*

# Buildx builds WAL-G for the target platform.
FROM ubuntu-base AS wal-g-builder
ARG TARGETARCH
ARG WALG_VERSION
ENV PATH="/usr/local/go/bin:${PATH}" \
    GOTOOLCHAIN=local

RUN apt-get update \
    && apt-get install --no-install-recommends -y gcc git libc6-dev make \
    && rm -rf /var/lib/apt/lists/*

RUN set -eu; \
    go_version=1.27.4; \
    case "$TARGETARCH" in \
        amd64) checksum=7226736c2339719cda28fbf3a54d71aa63bcefe376e98cef00034268dab24840 ;; \
        arm64) checksum=3392582988a273a87ab5043ee1b2c9c17a2c3c00580bf9326c47a2e0aaaeac92 ;; \
        *) echo "Unsupported Go architecture: $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    curl -fsSL --retry 3 -o /tmp/go.tar.gz "https://go.dev/dl/go${go_version}.linux-${TARGETARCH}.tar.gz"; \
    printf '%s  %s\n' "$checksum" /tmp/go.tar.gz | sha256sum -c -; \
    tar -xzf /tmp/go.tar.gz -C /usr/local; \
    rm /tmp/go.tar.gz

RUN git clone --depth 1 --recurse-submodules --branch "v${WALG_VERSION}" \
        https://github.com/wal-g/wal-g.git /src/wal-g

WORKDIR /src/wal-g

# LZO support is optional and GPL-3.0-or-later; it is not needed by this image.
RUN env -u USE_LZO make deps \
    && env -u USE_LZO make pg_build

FROM postgres:${POSTGRES_VERSION}

ENV PGPORT=5432 \
    PGHOST=/var/run/postgresql \
    WALG_COMPRESSION_METHOD=lz4 \
    WALG_RESTORE_ON_START=true \
    WALG_BACKUP_ENABLED=true \
    WALG_BACKUP_CRON_SCHEDULE="0 5 * * *" \
    WALG_BACKUP_RETAIN_COUNT=2 \
    WALG_RESTORE_BACKUP_NAME=LATEST

RUN apt-get update \
    && apt-get install --no-install-recommends -y \
        ca-certificates \
        cron \
        locales \
    && localedef -f UTF-8 -i ja_JP ja_JP.UTF-8 \
    && rm -rf /var/lib/apt/lists/*

COPY --from=wal-g-builder /src/wal-g/main/pg/wal-g /usr/local/bin/wal-g
COPY --from=wal-g-builder /src/wal-g/LICENSE.md /usr/share/doc/postgres-wal-g/WAL-G-LICENSE.md
RUN chmod 0755 /usr/local/bin/wal-g

COPY scripts/setup.sh /docker-entrypoint-initdb.d/setup.sh
COPY scripts/startup.sh /usr/local/bin/startup.sh
COPY scripts/backup.sh /usr/local/bin/backup.sh
COPY scripts/restore.sh /usr/local/bin/restore.sh
COPY LICENSE THIRD_PARTY_NOTICES.md /usr/share/doc/postgres-wal-g/

RUN chmod 0755 \
    /docker-entrypoint-initdb.d/setup.sh \
    /usr/local/bin/startup.sh \
    /usr/local/bin/backup.sh \
    /usr/local/bin/restore.sh

ENTRYPOINT ["/usr/local/bin/startup.sh"]
CMD ["postgres"]
