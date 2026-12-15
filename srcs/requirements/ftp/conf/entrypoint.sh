#!/bin/sh
# Detiene el script si un comando falla, para no arrancar con el usuario a medias.
set -e

# Comprueba que las credenciales FTP llegan desde el .env.
if [ -z "$FTP_USER" ] || [ -z "$FTP_PASSWORD" ]; then
  # Mensaje claro en los logs de Docker para saber qué variable falta.
  echo "ERROR: define FTP_USER y FTP_PASSWORD en el .env" >&2
  # Sale con error para que el contenedor no arranque sin credenciales.
  exit 1
fi

# Crea el usuario FTP solo si todavía no existe en el contenedor.
if ! id "$FTP_USER" >/dev/null 2>&1; then
  # Home en el volumen de WordPress, shell válida para PAM y sin crear la home.
  useradd -d /var/www/wordpress -s /bin/bash -M "$FTP_USER"
fi

# Asigna la contraseña recibida por entorno, sin escribirla en la imagen.
echo "$FTP_USER:$FTP_PASSWORD" | chpasswd

# Mete al usuario FTP en el grupo de www-data para compartir los archivos.
usermod -aG www-data "$FTP_USER"

# Ajusta el grupo del volumen para que el usuario FTP pueda escribir en él.
chgrp -R www-data /var/www/wordpress

# Da permiso de escritura al grupo sin cambiar el dueño de los archivos.
chmod -R g+w /var/www/wordpress

# Si el entorno define FTP_PASV_ADDRESS, sustituye la dirección pasiva por defecto.
if [ -n "$FTP_PASV_ADDRESS" ]; then
  # Reescribe pasv_address en la copia del contenedor, no en el archivo del repo.
  sed -i "s|^pasv_address=.*|pasv_address=$FTP_PASV_ADDRESS|" /etc/vsftpd.conf
fi

# Arranca vsftpd como PID 1 para que Docker lo supervise y lo reinicie.
exec vsftpd /etc/vsftpd.conf
