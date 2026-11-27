#!/usr/bin/env bash
set -Eeuo pipefail

cat >> "${PGDATA}/postgresql.conf" <<'EOF'
restore_command = 'wal-g wal-fetch "%f" "%p"'
archive_mode = on
archive_command = 'wal-g wal-push %p'
archive_timeout = 60
wal_level = replica
EOF
