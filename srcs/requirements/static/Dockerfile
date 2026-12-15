# Usa Debian Bookworm, la misma base que el resto de servicios del proyecto.
FROM debian:bookworm

# Evita preguntas interactivas al instalar paquetes.
ENV DEBIAN_FRONTEND=noninteractive

# Instala solo NGINX: el sitio es estático y no necesita PHP ni base de datos.
RUN apt-get update && apt-get install -y --no-install-recommends nginx && rm -rf /var/lib/apt/lists/*

# Copia la página del sitio al directorio que sirve NGINX por defecto.
COPY conf/index.html /var/www/html/index.html

# Copia el server block que hace escuchar a NGINX en el puerto 80.
COPY conf/static.conf /etc/nginx/conf.d/static.conf

# Elimina el sitio predeterminado de Debian para no duplicar el server block.
RUN rm -f /etc/nginx/sites-enabled/default

# Deja NGINX en primer plano para que Docker supervise el proceso.
CMD ["nginx", "-g", "daemon off;"]
