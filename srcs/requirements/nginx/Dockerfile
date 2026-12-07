# Usa Debian Bookworm como base del contenedor.
FROM debian:bookworm

# Evita preguntas interactivas durante la instalación de paquetes.
ENV DEBIAN_FRONTEND=noninteractive

# Instala NGINX y OpenSSL, necesarios para el servidor y el certificado TLS.
RUN apt-get update && apt-get install -y --no-install-recommends nginx openssl && rm -rf /var/lib/apt/lists/*

# Directorio donde vivirán la clave y el certificado TLS de NGINX.
# req -x509: genera directamente un certificado autofirmado (sin CA externa).
# -nodes: guarda la clave SIN contraseña (si la tuviera, nginx no arrancaría solo).
# -newkey rsa:2048: crea una clave RSA de 2048 bits nueva junto al certificado.
# -days 365: validez de un año, suficiente para las pruebas del proyecto.
# -subj "/CN=aitorres.42.fr": el nombre común debe coincidir con el dominio del enunciado.
# -keyout/-out: dónde escribir la clave privada y el certificado público.
RUN mkdir -p /etc/nginx/ssl && \
    openssl req -x509 -nodes -newkey rsa:2048 -days 365 \
      -keyout /etc/nginx/ssl/aitorres.42.fr.key \
      -out /etc/nginx/ssl/aitorres.42.fr.crt \
      -subj "/CN=aitorres.42.fr"
      
# Copia nuestro servidor virtual al directorio que incluye nginx.conf.
COPY conf/inception.conf /etc/nginx/conf.d/inception.conf

# Elimina el sitio predeterminado de Debian para que no escuche en el puerto 80.
RUN rm -f /etc/nginx/sites-enabled/default

# Deja NGINX en primer plano para que Docker supervise el proceso.
CMD ["nginx", "-g", "daemon off;"]
