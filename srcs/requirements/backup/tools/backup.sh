#!/bin/sh
set -eu
set -a
. /etc/backup.env
set +a
STAMP="$(date -u +%Y%m%d-%H%M%S)"
TARGET="/backups/${MYSQL_DATABASE}_${STAMP}.sql.gz"
echo "[$(date -u +%FT%TZ)] Starting backup to ${TARGET}"
MYSQL_PWD="${MYSQL_PASSWORD}" mysqldump --host="${MYSQL_HOST}" --user="${MYSQL_USER}" --single-transaction --quick --databases "${MYSQL_DATABASE}" | gzip > "${TARGET}"
[ -s "${TARGET}" ]
echo "[$(date -u +%FT%TZ)] Backup complete: $(du -h "${TARGET}" | cut -f1)"
find /backups -type f -name '*.sql.gz' -mtime +"${BACKUP_RETENTION_DAYS}" -delete
echo "[$(date -u +%FT%TZ)] Retention applied: keeping backups for ${BACKUP_RETENTION_DAYS} days"
