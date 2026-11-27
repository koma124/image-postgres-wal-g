# syntax=docker/dockerfile:1

ARG POSTGRES_VERSION=latest
ARG WALG_VERSION=3.0.0

FROM golang:1.20-bookworm AS wal-g-builder
ARG WALG_VERSION

RUN apt-get update \
    && apt-get install --no-install-recommends -y \
        ca-certificates \
        git \
        make \
    && rm -rf /var/lib/apt/lists/*

RUN git clone --depth 1 --recurse-submodules --branch "v${WALG_VERSION}" \
        https://github.com/wal-g/wal-g.git /src/wal-g

WORKDIR /src/wal-g

# LZO support is optional and GPL-3.0-or-later; it is not needed by this image.
RUN env -u USE_LZO make deps \
    && env -u USE_LZO make pg_build

FROM postgres:${POSTGRES_VERSION}

ARG WALG_VERSION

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
