#!/usr/bin/env bash
set -Eeuo pipefail

wal-g backup-push "${PGDATA}"
wal-g delete retain "${WALG_BACKUP_RETAIN_COUNT}" --confirm
