# Imagen base Debian: el subject prohíbe imágenes oficiales de los servicios, así que se construye en local.
FROM debian:bookworm

# Instala solo el cliente de MariaDB (para mysqldump) y cron (como demonio supervisor).
RUN apt-get update && apt-get install -y --no-install-recommends mariadb-client cron

# Borra los índices de apt en la misma imagen para no dejar basura que engorde la capa.
RUN rm -rf /var/lib/apt/lists/*

# Copia el script de volcado a una ruta del PATH para poder invocarlo sin ruta absoluta.
COPY tools/backup.sh /usr/local/bin/backup.sh

# Copia el entrypoint, que publica las credenciales y cede el primer plano a cron.
COPY tools/entrypoint.sh /usr/local/bin/entrypoint.sh

# Copia la tarea programada como /etc/cron.d/backup, sin extensión: cron ignora los ficheros con punto.
COPY conf/backup.cron /etc/cron.d/backup

# Deja los dos scripts ejecutables, que es lo que exige invocarlos directamente.
RUN chmod 0755 /usr/local/bin/backup.sh /usr/local/bin/entrypoint.sh

# Ajusta permisos y propiedad del crontab: cron descarta en silencio lo que no sea de root y 0644.
RUN chmod 0644 /etc/cron.d/backup && chown root:root /etc/cron.d/backup

# Declara el volumen de copias para que quede documentado en la propia imagen.
VOLUME ["/backups"]

# Arranca el entrypoint, que termina en exec cron -f y deja cron como PID 1.
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]