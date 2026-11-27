#!/usr/bin/env bash
set -Eeuo pipefail

case "${WALG_RESTORE_ON_START:-true}" in
    true|false) ;;
    *) echo "WALG_RESTORE_ON_START must be 'true' or 'false'" >&2; exit 1 ;;
esac
case "${WALG_BACKUP_ENABLED:-true}" in
    true|false) ;;
    *) echo "WALG_BACKUP_ENABLED must be 'true' or 'false'" >&2; exit 1 ;;
esac

case "${WALG_RESTORE_ON_START:-true}" in
    true)
        BACKUP_LIST_FILE="$(mktemp)"
        if wal-g backup-list > "${BACKUP_LIST_FILE}" 2>/dev/null; then
            if awk '$1 ~ /^base_[[:xdigit:]]+$/ { found = 1 } END { exit !found }' "${BACKUP_LIST_FILE}"; then
                if [ "${WALG_RESTORE_BACKUP_NAME:-LATEST}" != "LATEST" ] \
                    && ! awk -v name="${WALG_RESTORE_BACKUP_NAME}" '$1 == name { found = 1 } END { exit !found }' "${BACKUP_LIST_FILE}"; then
                    echo "Configured WAL-G backup was not found: ${WALG_RESTORE_BACKUP_NAME}" >&2
                    rm -f "${BACKUP_LIST_FILE}"
                    exit 1
                fi

                mkdir -p "${PGDATA}"
                if [ "${PGDATA}" = "/" ]; then
                    echo "Refusing to clear PGDATA=/" >&2
                    rm -f "${BACKUP_LIST_FILE}"
                    exit 1
                fi
                echo "WAL-G backup found; restoring ${WALG_RESTORE_BACKUP_NAME:-LATEST} into ${PGDATA}"
                find "${PGDATA}" -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +
                wal-g backup-fetch "${PGDATA}" "${WALG_RESTORE_BACKUP_NAME:-LATEST}"
                touch "${PGDATA}/recovery.signal"
                chown postgres:postgres "${PGDATA}/recovery.signal"
            else
                echo "No WAL-G base backups found; leaving PGDATA unchanged"
            fi
        else
            echo "Could not list WAL-G backups; leaving PGDATA unchanged" >&2
        fi
        rm -f "${BACKUP_LIST_FILE}"
        ;;
    false)
        echo "Startup restore disabled; leaving PGDATA unchanged"
        ;;
    *)
        echo "WALG_RESTORE_ON_START must be 'true' or 'false'" >&2
        exit 1
        ;;
esac

case "${WALG_BACKUP_ENABLED:-true}" in
    true)
        # Cron does not inherit this container's environment. Escape values as Bash
        # assignments so spaces and shell metacharacters survive when cron sources it.
        while IFS= read -r -d '' entry; do
            key="${entry%%=*}"
            value="${entry#*=}"
            if [[ "${key}" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
                printf 'export %s=%q\n' "${key}" "${value}"
            fi
        done < <(env -0) > /etc/default/wal-g
        chmod 0600 /etc/default/wal-g

        cat > /etc/cron.d/wal-g <<EOF
SHELL=/bin/bash
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
${WALG_BACKUP_CRON_SCHEDULE:-0 5 * * *} root . /etc/default/wal-g && /usr/local/bin/backup.sh >> /var/log/wal-g-backup.log 2>&1
EOF
        chmod 0644 /etc/cron.d/wal-g
        service cron start
        ;;
    false)
        rm -f /etc/cron.d/wal-g
        echo "Scheduled WAL-G base backups disabled"
        ;;
    *)
        echo "WALG_BACKUP_ENABLED must be 'true' or 'false'" >&2
        exit 1
        ;;
esac

if [ "${WALG_BACKUP_ENABLED:-true}" = "false" ] && [ "${1:-}" = "postgres" ]; then
    # Keep restore_command available for recovery, but disable WAL uploads.
    set -- "$@" -c archive_mode=off
fi

exec /usr/local/bin/docker-entrypoint.sh "$@"
