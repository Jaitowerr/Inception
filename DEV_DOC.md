# DEV_DOC

## Arquitectura

La infraestructura se ejecuta en una máquina virtual Debian y se gestiona con
Docker Compose. Cada servicio se construye localmente desde su propio Dockerfile.

- **NGINX**: entrada HTTPS en el puerto 443; sirve los archivos estáticos de
  WordPress y reenvía las peticiones PHP a PHP-FPM.
- **WordPress**: ejecuta PHP-FPM en el puerto 9000 y se conecta a MariaDB.
- **MariaDB**: almacena la base de datos de WordPress. Su puerto no se publica
  en el host.

Los servicios comparten la red Docker dedicada `inception_net`. Se descubren
entre sí por nombre de servicio. No se usa `network: host` ni `links`.

## Estructura

- `Makefile`: comandos habituales del proyecto.
- `srcs/docker-compose.yml`: definición de servicios, imágenes, red y volúmenes.
- `srcs/requirements/mariadb/`: Dockerfile, configuración y script de inicialización.
- `srcs/requirements/wordpress/`: Dockerfile, configuración PHP-FPM y script de inicio.
- `srcs/requirements/nginx/`: Dockerfile y configuración TLS/NGINX.

## Configuración local

Compose lee las variables `MYSQL_ROOT_PASSWORD`, `MYSQL_DATABASE`,
`MYSQL_USER` y `MYSQL_PASSWORD` desde un archivo `.env` situado junto a
`srcs/docker-compose.yml` (`srcs/.env`). Ese archivo es local y no debe
incluirse en Git. No escribas credenciales en Dockerfiles, scripts ni
documentación.

## Construcción y ejecución

Desde la raíz del repositorio:

- `make`: construye las imágenes y arranca los servicios.
- `make build`: construye las imágenes sin arrancar los servicios.
- `make ps`: muestra el estado de los contenedores.
- `make logs`: sigue los registros de los servicios.
- `make down`: elimina contenedores y red; conserva los volúmenes.
- `make re`: elimina contenedores y red, reconstruye las imágenes y vuelve
  a arrancar los servicios.
- `make reset`: elimina también los volúmenes y sus datos. Después, hay que
  arrancar de nuevo con `make up`.
- `make help`: muestra la lista de targets disponibles.

**Atención:** `make reset` borra los datos persistentes de MariaDB y WordPress.

**Atención:** `make fclean` y `make clean` borran los datos persistentes de
MariaDB y WordPress.

## Persistencia y red

Los volúmenes nombrados `mariadb_data` y `wordpress_data` conservan,
respectivamente, la base de datos y los archivos de WordPress cuando se
eliminan los contenedores. El proyecto usa el almacenamiento Docker de la VM;
la ruta configurada para `data-root` es `/home/aitorres/data/docker`.

Solo NGINX publica un puerto en el host: `443`. MariaDB y PHP-FPM solo son
accesibles desde la red interna del proyecto.

## TLS y dominio

El sitio se sirve en `https://aitorres.42.fr`. El certificado TLS es
autofirmado y se genera al construir la imagen de NGINX; el navegador puede
mostrar una advertencia de confianza. Para acceder desde otra máquina, el
dominio debe resolver a la dirección de la VM.

## Verificación

1. Ejecuta `make`.
2. Ejecuta `make ps` y confirma que los tres servicios están en estado `Up`.
3. Abre `https://aitorres.42.fr` y verifica que WordPress carga.
4. Inicia sesión en `/wp-admin` con una cuenta de WordPress local.
5. Para comprobar persistencia, ejecuta `make down` y luego `make`; confirma
   que el sitio sigue instalado y los datos permanecen.