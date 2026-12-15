# Imagen base Debian Bookworm, la misma familia que el resto de servicios del proyecto.
FROM debian:bookworm

# Evita preguntas interactivas durante la instalación de paquetes.
ENV DEBIAN_FRONTEND=noninteractive

# Instala Apache, el módulo PHP para Apache y el paquete adminer, que ya trae el archivo PHP listo.
RUN apt-get update && apt-get install -y --no-install-recommends \
        apache2 \
        libapache2-mod-php \
        adminer \
    && rm -rf /var/lib/apt/lists/*

# Fija el nombre del servidor para que Apache no avise de que no puede resolver su propio hostname.
RUN echo "ServerName localhost" > /etc/apache2/conf-available/servername.conf \
    && a2enconf servername

# Copia el archivo de Adminer a la raíz del sitio como index.php para que se sirva al entrar en la URL.
RUN cp /usr/share/adminer/adminer.php /var/www/html/index.php

# Borra el index.html de bienvenida: DirectoryIndex lo pone antes que index.php y tapaba Adminer.
RUN rm -f /var/www/html/index.html

# Apache en primer plano: es el proceso principal del contenedor, no un bucle infinito.
CMD ["apache2ctl", "-D", "FOREGROUND"]

# Documenta el puerto en el que escucha Apache dentro del contenedor.
EXPOSE 80