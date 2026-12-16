#!/bin/sh
set -eu
umask 077
mkdir -p /backups
{
  echo "MYSQL_HOST=${MYSQL_HOST:-mariadb}"
  echo "MYSQL_DATABASE=${MYSQL_DATABASE}"
  echo "MYSQL_USER=${MYSQL_USER}"
  echo "MYSQL_PASSWORD=${MYSQL_PASSWORD}"
  echo "BACKUP_RETENTION_DAYS=${BACKUP_RETENTION_DAYS:-7}"
} > /etc/backup.env
exec cron -f
