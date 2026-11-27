#!/usr/bin/env bash
set -Eeuo pipefail

PGDATA="${PGDATA:-/var/lib/postgresql/data}"
WALG_RESTORE_BACKUP_NAME="${WALG_RESTORE_BACKUP_NAME:-LATEST}"

mkdir -p "${PGDATA}"
if [ -n "$(find "${PGDATA}" -mindepth 1 -maxdepth 1 -print -quit)" ]; then
    echo "Refusing to restore: PGDATA is not empty: ${PGDATA}" >&2
    exit 1
fi

wal-g backup-fetch "${PGDATA}" "${WALG_RESTORE_BACKUP_NAME}"
touch "${PGDATA}/recovery.signal"
chown -R postgres:postgres "${PGDATA}"
