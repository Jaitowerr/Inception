#!/bin/sh
set -e

if [ -z "$FTP_USER" ] || [ -z "$FTP_PASSWORD" ]; then
  echo "ERROR: set FTP_USER and FTP_PASSWORD in .env" >&2
  exit 1
fi

if ! id "$FTP_USER" >/dev/null 2>&1; then
  useradd -d /var/www/wordpress -s /bin/bash -M "$FTP_USER"
fi

echo "$FTP_USER:$FTP_PASSWORD" | chpasswd

usermod -aG www-data "$FTP_USER"

chgrp -R www-data /var/www/wordpress

chmod -R g+w /var/www/wordpress

if [ -n "$FTP_PASV_ADDRESS" ]; then
  sed -i "s|^pasv_address=.*|pasv_address=$FTP_PASV_ADDRESS|" /etc/vsftpd.conf
fi

exec vsftpd /etc/vsftpd.conf
