# CLAVES DE INCEPTION — documento local, NO versionar

> Este archivo es para uso personal: imprímelo y guárdalo fuera del repositorio.
> No debe subirse a Git. Si lo copias al proyecto, añádelo al `.gitignore`.
> Aquí están TODAS las contraseñas del proyecto, para no tener que recordarlas.
> Antes de entregar, el `.env` se queda con placeholders y este archivo no se sube.

## 0. Contraseñas de un vistazo

| Dónde | Usuario | Contraseña | Dónde vive |
|:--- |:--- |:--- |:--- |
| Debian (VM) | `aitorres` | `passwordaitorres` | solo en la VM |
| Debian (VM), root | `root` | `password` | solo en la VM |
| MariaDB, root | `root` | `test-root-123` | `srcs/.env` |
| MariaDB / WordPress DB | `wpuser` | `test-wp-123` | `srcs/.env` |
| WordPress, administrador | `nimda_wp` | `Nimda-42` | base de datos |
| WordPress, suscriptor | `aitorres_wd` | `Nimda-24` | base de datos |
| FTP | `ftpuser` | `test-ftp-123` | `srcs/.env` |
| GitHub | `Jaitowerr` | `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` | token clásico, local |

Las dos de Debian no están escritas en ningún archivo del proyecto: se eligieron
al instalar la VM. Si no las recuerdas, hay que reiniciarlas desde el GRUB de la VM
o desde un snapshot de VirtualBox. Rellénalas aquí a mano en cuanto las tengas.

## 1. Servicios, imágenes y puertos

| Servicio | Imagen | Contenedor | Puertos host:contenedor | Tipo |
|:--- |:--- |:--- |:--- |:--- |
| mariadb | `mariadb:1.0` | `srcs-mariadb-1` | ninguno (3306 solo en la red) | obligatorio |
| wordpress | `wordpress:1.0` | `srcs-wordpress-1` | ninguno (9000 solo en la red) | obligatorio |
| nginx | `nginx:1.0` | `srcs-nginx-1` | `443:443` | obligatorio, único entrypoint |
| static | `static:1.0` | `srcs-static-1` | `8080:80` | bonus |
| adminer | `adminer:1.0` | `srcs-adminer-1` | `8081:80` | bonus |
| ftp | `ftp:1.0` | `srcs-ftp-1` | `21:21` y `21000-21010:21000-21010` | bonus |
| backup | `backup:1.0` | `srcs-backup-1` | ninguno | bonus libre |

Los servicios comparten la red `inception_net` y llevan `restart: always`.

## 2. Debian (máquina virtual)

| Qué | Valor |
|:--- |:--- |
| Nombre de la VM | Inception |
| Sistema | Debian 13.8 (trixie), sin entorno gráfico |
| Host | `debi-Inception` |
| Usuario del sistema | `aitorres` |
| Contraseña del usuario | (la elegida en el instalador de Debian) |
| Contraseña de root | (la elegida en el instalador de Debian) |
| SSH desde Windows | `ssh -p 2222 aitorres@127.0.0.1` |
| Reenvío de puertos | 2222 del host hacia 22 de la VM |
| Base de los contenedores | Debian bookworm |

## 3. WordPress

| Qué | Valor |
|:--- |:--- |
| URL del sitio | https://aitorres.42.fr |
| Panel de administración | https://aitorres.42.fr/wp-admin |
| Administrador — usuario | `nimda_wp` |
| Administrador — contraseña | `Nimda-42` |
| Usuario normal (Suscriptor) — usuario | `aitorres_wd` |
| Usuario normal (Suscriptor) — contraseña | `Nimda-24` |
| Título del sitio | Inception |
| Prefijo de tablas | `wp_` |
| Volumen de archivos | `wordpress_data` en `/var/www/wordpress` |

## 4. MariaDB

| Qué | Valor |
|:--- |:--- |
| Servicio / host interno | `mariadb` |
| Puerto interno | 3306 |
| Base de datos | `wordpress` |
| Usuario de WordPress | `wpuser` |
| Contraseña de `wpuser` | `test-wp-123` |
| Usuario root | `root` |
| Contraseña de root | `test-root-123` |
| Acceso desde el host | No publicado; solo desde la red Docker |
| Acceso desde Adminer | http://127.0.0.1:8081; servidor `mariadb` |

Estas dos viven en `srcs/.env` como `MYSQL_PASSWORD` y `MYSQL_ROOT_PASSWORD`.
No las escribas en ningún archivo versionado del repositorio.

## 5. FTP

| Qué | Valor |
|:--- |:--- |
| Servidor | `127.0.0.1` |
| Puerto | 21 |
| Rango pasivo | 21000-21010 |
| Usuario | `ftpuser` |
| Contraseña | `test-ftp-123` |
| Home | `/var/www/wordpress` |
| Dirección pasiva anunciada | `127.0.0.1` (`FTP_PASV_ADDRESS`) |

Viven en `srcs/.env` como `FTP_USER` y `FTP_PASSWORD`. En la defensa se cambia
`FTP_PASV_ADDRESS` por la IP de la VM si el cliente no conecta en modo pasivo.

## 6. Backup

| Qué | Valor |
|:--- |:--- |
| Puerto publicado | ninguno |
| Credenciales | las de MariaDB (`wpuser` / `test-wp-123`) |
| Volumen | `backup_data` en `/backups` |
| Tarea automática | cada día a las 03:00 |
| Retención | 7 días (`BACKUP_RETENTION_DAYS`) |

El backup vuelca solo la base de datos con `mysqldump`; los archivos de
`wordpress_data` no entran en la copia. `backup_data` es un volumen aparte a
propósito: `make reset` hace `down -v` y borra `mariadb_data` y `wordpress_data`,
pero las copias guardadas sobreviven.

## 7. GitHub

| Qué | Valor |
|:--- |:--- |
| Repositorio | https://github.com/Jaitowerr/Inception.git |
| Usuario | `Jaitowerr` |
| Token clásico | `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` |

El token se usa como contraseña en `git pull` dentro de la VM. No se versiona.

## 8. Dominio y TLS

| Qué | Valor |
|:--- |:--- |
| Dominio | `aitorres.42.fr` |
| Login de 42 | `aitorres` |
| Entrada en `/etc/hosts` de la VM | `127.0.0.1 aitorres.42.fr` |
| Entrada en el `hosts` de Windows | `127.0.0.1 aitorres.42.fr` |
| Certificado | Autofirmado, generado al construir la imagen |
| Nombre común (CN) | `aitorres.42.fr` |
| Rutas en el contenedor | `/etc/nginx/ssl/aitorres.42.fr.crt` y `.key` |
| Validez | 365 días |
| Protocolos | TLS 1.2 y TLS 1.3 |
| Puerto publicado | 443, solo NGINX |

## 9. Rutas y volúmenes

| Qué | Valor |
|:--- |:--- |
| data-root de Docker | `/home/aitorres/data/docker` |
| Volumen de la base de datos | `mariadb_data` en `/var/lib/mysql` |
| Volumen de WordPress | `wordpress_data` en `/var/www/wordpress` |
| Volumen de copias | `backup_data` en `/backups` |
| Volúmenes en el host | `/home/aitorres/data/docker/volumes` |
| Archivo de credenciales | `srcs/.env` (ignorado por Git) |

## 10. Comandos de emergencia

```
make ps                      # estado de los siete servicios
make logs                    # seguir los logs en tiempo real
make re                      # reiniciar reconstruyendo, sin perder datos
make reset                   # BORRA volúmenes y datos; luego make up
make help                    # lista de targets

docker compose -f srcs/docker-compose.yml ps
docker compose -f srcs/docker-compose.yml config
docker inspect mariadb --format '{{range .Config.Env}}{{println .}}{{end}}' | grep MYSQL
docker exec -it srcs-mariadb-1 mariadb -u root -p
docker exec -it srcs-wordpress-1 sh
docker exec -it srcs-nginx-1 sh -c 'kill -TERM 1'    # prueba de restart: always

make static_on / make static_off
make adminer_on / make adminer_off
make ftp_on / make ftp_off
make ftp_ls
make ftp_env FILE=prueba.txt
make ftp_down FILE=wp-login.php
make ftp_dele FILE=prueba.txt
make backup_on / make backup_off
make backup_now
make backup_ls
make backup_restore FILE=<copia>.sql.gz
make backup_clean
```

`make ps` y el resto de targets solo funcionan desde la raíz del repositorio, donde está
el `Makefile`. Los comandos `docker` sí valen desde cualquier carpeta.

## 11. Recordatorios

- `make reset` borra la base de datos y los archivos del sitio. No es lo mismo que
  `make down`, que conserva los volúmenes.
- El certificado es autofirmado: el navegador avisará y hay que aceptar la excepción.
- Si el sitio redirige a `/wp-admin/install.php`, WordPress no está instalado o el
  volumen se ha vaciado.
- Si `make` se queja de una variable que falta, revisa `srcs/.env`.
- `docker compose logs adminer` y `logs ftp` salen vacíos porque Apache y vsftpd no
  escriben en stdout. No es un fallo: se comprueba con `curl`.
- `docker kill` deja el contenedor en `Exited (137)` sin relanzar; la prueba válida de
  `restart: always` es `kill -TERM 1` dentro del contenedor.
- Primera línea obligatoria del README, en cursiva y en inglés, tal cual la pide el
  subject: `*This project has been created as part of the 42 curriculum by aitorres.*`
