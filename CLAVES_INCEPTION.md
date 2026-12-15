# CLAVES DE INCEPTION — documento local, NO versionar

> Este archivo es para uso personal: imprímelo y guárdalo fuera del repositorio.
> No debe subirse a Git. Si lo copias al proyecto, añádelo al `.gitignore`.

## 1. WordPress

| Qué | Valor |
|:--- |:--- |
| URL del sitio | https://aitorres.42.fr |
| Panel de administración | https://aitorres.42.fr/wp-admin |
| Administrador — usuario | nimda_wp |
| Administrador — contraseña | Nimda-42 |
| Usuario normal (Suscriptor) — usuario | aitorres_wd |
| Usuario normal (Suscriptor) — contraseña | Nimda-24 |
| Título del sitio | Inception |
| Prefijo de tablas | wp_ |

## 2. MariaDB

| Qué | Valor |
|:--- |:--- |
| Servicio / host interno | mariadb |
| Puerto interno | 3306 |
| Base de datos | wordpress |
| Usuario de WordPress | wpuser |
| Contraseña de wpuser | (la de `MYSQL_PASSWORD` en `srcs/.env`) |
| Usuario root | root |
| Contraseña de root | (la de `MYSQL_ROOT_PASSWORD` en `srcs/.env`) |
| Acceso desde el host | no publicado, solo desde la red Docker |

Las dos contraseñas de MariaDB viven únicamente en `srcs/.env`. Anótalas aquí a mano
si quieres tenerlas en papel; no las escribas en ningún archivo del repositorio.

## 3. Máquina virtual

| Qué | Valor |
|:--- |:--- |
| Nombre de la VM | Inception |
| Sistema | Debian 13.8 (trixie), sin entorno gráfico |
| Usuario del sistema | aitorres |
| Contraseña del usuario | (la elegida en el instalador de Debian) |
| Contraseña de root de la VM | (la elegida en el instalador de Debian) |
| SSH desde Windows | `ssh -p 2222 aitorres@127.0.0.1` |
| Reenvío de puertos | 2222 del host hacia 22 de la VM |

## 4. Dominio y TLS

| Qué | Valor |
|:--- |:--- |
| Dominio | aitorres.42.fr |
| Entrada en `/etc/hosts` de la VM | `127.0.0.1 aitorres.42.fr` |
| Entrada en el `hosts` de Windows | `127.0.0.1 aitorres.42.fr` |
| Certificado | autofirmado, generado al construir la imagen |
| Nombre común (CN) | aitorres.42.fr |
| Rutas en el contenedor | `/etc/nginx/ssl/aitorres.42.fr.crt` y `.key` |
| Validez | 365 días |
| Protocolos | TLS 1.2 y TLS 1.3 |
| Puerto publicado | 443, solo NGINX |

## 5. Rutas y volúmenes

| Qué | Valor |
|:--- |:--- |
| Repositorio | https://github.com/Jaitowerr/Inception.git |
| data-root de Docker | `/home/aitorres/data/docker` |
| Volumen de la base de datos | `mariadb_data` en `/var/lib/mysql` |
| Volumen de WordPress | `wordpress_data` en `/var/www/wordpress` |
| Volúmenes en el host | `/home/aitorres/data/docker/volumes` |
| Archivo de credenciales | `srcs/.env` (ignorado por Git) |

## 6. Comandos de emergencia

```
make ps                      # ver estado de los tres contenedores
make logs                    # seguir los logs en tiempo real
make re                      # reiniciar reconstruyendo, sin perder datos
make reset                   # BORRA volúmenes y datos; luego make up

docker compose -f srcs/docker-compose.yml ps
docker inspect mariadb --format '{{range .Config.Env}}{{println .}}{{end}}' | grep MYSQL
docker exec -it mariadb mariadb -u root -p
docker exec -it wordpress sh
```

## 7. Recordatorios

- `make reset` borra la base de datos y los archivos del sitio. No es lo mismo que
  `make down`.
- El certificado es autofirmado: el navegador avisará y hay que aceptar la excepción.
- Si el sitio redirige a `/wp-admin/install.php`, WordPress no está instalado o el
  volumen se ha vaciado.
- Si `make` se queja de una variable que falta, revisa `srcs/.env`.
