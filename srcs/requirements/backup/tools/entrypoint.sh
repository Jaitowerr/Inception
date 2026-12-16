#!/bin/sh
# Mismo intérprete que el resto de scripts del servicio.
set -eu
# Falla si algo va mal: arrancar con el fichero de credenciales a medias es peor que no arrancar.
umask 077
# Crea el fichero con permisos 0600, de modo que solo root pueda leer la contraseña dentro del contenedor.
mkdir -p /backups
# Asegura el punto de montaje del volumen antes de que cron intente escribir en él.
{
  echo "MYSQL_HOST=${MYSQL_HOST:-mariadb}"
  # Host con valor por defecto: si el compose no lo define, apunta al servicio mariadb de la red.
  echo "MYSQL_DATABASE=${MYSQL_DATABASE}"
  # Nombre de la base a volcar, tal como llega del .env.
  echo "MYSQL_USER=${MYSQL_USER}"
  # Usuario con permisos de lectura sobre esa base.
  echo "MYSQL_PASSWORD=${MYSQL_PASSWORD}"
  # Contraseña del usuario anterior, nunca escrita en la imagen ni en el repo.
  echo "BACKUP_RETENTION_DAYS=${BACKUP_RETENTION_DAYS:-7}"
  # Días de retención con valor por defecto, para ajustarlo desde el compose sin tocar la imagen.
} > /etc/backup.env
# Escribe el fichero de una sola vez, ya con el umask restrictivo aplicado.
exec cron -f
# exec sustituye el shell por cron: cron pasa a ser PID 1 y se queda en primer plano, sin bucles de espera.