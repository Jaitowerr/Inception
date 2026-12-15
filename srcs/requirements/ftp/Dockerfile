# Usa Debian Bookworm, la misma base que el resto de servicios del proyecto.
FROM debian:bookworm

# Evita preguntas interactivas al instalar paquetes.
ENV DEBIAN_FRONTEND=noninteractive

# Instala vsftpd y borra las listas de apt para no engordar la imagen.
RUN apt-get update && apt-get install -y --no-install-recommends vsftpd && rm -rf /var/lib/apt/lists/*

# Crea el directorio vacío que vsftpd exige para su chroot seguro.
RUN mkdir -p /var/run/vsftpd/empty

# Copia la configuración del servidor FTP en su ruta estándar.
COPY conf/vsftpd.conf /etc/vsftpd.conf

# Copia el script que crea el usuario FTP y arranca vsftpd en primer plano.
COPY conf/entrypoint.sh /usr/local/bin/entrypoint.sh

# Da permiso de ejecución al script de arranque.
RUN chmod +x /usr/local/bin/entrypoint.sh

# Documenta el puerto de control del protocolo FTP.
EXPOSE 21

# Documenta el rango de puertos pasivos que Docker publicará.
EXPOSE 21000-21010

# Arranca con el script: prepara el usuario y deja vsftpd como proceso principal.
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
