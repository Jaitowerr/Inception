#!/bin/sh
# sh y no bash: es el intérprete que Debian garantiza y evita depender de bash en la imagen.
set -eu
# Aborta si un comando falla o si falta una variable: mejor no generar copia que generar una vacía.
set -a
# Activa la exportación automática para que lo que se lea del fichero quede como variable de entorno.
. /etc/backup.env
# Carga las credenciales que dejó el entrypoint, porque cron no hereda el entorno del contenedor.
set +a
# Desactiva la exportación automática una vez cargado el fichero.
STAMP="$(date -u +%Y%m%d-%H%M%S)"
# Marca de tiempo en UTC: nombre único, ordenable alfabéticamente y sin depender de la zona horaria.
TARGET="/backups/${MYSQL_DATABASE}_${STAMP}.sql.gz"
# Ruta final en el volumen backup_data, con el nombre de la base y la fecha en el propio nombre.
echo "[$(date -u +%FT%TZ)] inicio del volcado a ${TARGET}"
# Traza de inicio con hora UTC, para que el log del contenedor cuente la historia completa.
# MYSQL_PWD en vez de --password evita que la contraseña aparezca en la lista de procesos.
# --single-transaction da un volcado consistente sin bloquear las tablas de WordPress.
# --quick vuelca fila a fila en lugar de cargar la tabla entera en memoria.
# --databases incluye CREATE DATABASE y USE, para restaurar sin crear la base a mano.
MYSQL_PWD="${MYSQL_PASSWORD}" mysqldump --host="${MYSQL_HOST}" --user="${MYSQL_USER}" --single-transaction --quick --databases "${MYSQL_DATABASE}" | gzip > "${TARGET}"
# La tubería a gzip comprime al vuelo: el texto plano ocuparía mucho más y llenaría el volumen antes.
[ -s "${TARGET}" ]
# Comprueba que el fichero no está vacío; si lo está, set -e corta y el fallo queda en el log.
echo "[$(date -u +%FT%TZ)] volcado correcto: $(du -h "${TARGET}" | cut -f1)"
# Traza de cierre con el tamaño real, que es la prueba visible de que la copia se hizo.
find /backups -type f -name '*.sql.gz' -mtime +"${BACKUP_RETENTION_DAYS}" -delete
# Retención: borra las copias más antiguas que el límite para que el volumen no crezca sin control.
echo "[$(date -u +%FT%TZ)] retención aplicada: se conservan ${BACKUP_RETENTION_DAYS} días"
# Traza final para dejar constancia de que la limpieza también se ejecutó.