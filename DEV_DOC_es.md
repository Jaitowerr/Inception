# DEV_DOC

## Arquitectura

La infraestructura corre sobre una máquina virtual Debian y se gestiona con
Docker Compose. Cada servicio se construye localmente desde su propio Dockerfile,
sin imágenes oficiales de servicios y sin la etiqueta `latest`.

Servicios obligatorios:

- **NGINX**: entrada HTTPS por el puerto 443; sirve los archivos estáticos de
  WordPress y reenvía las peticiones PHP a PHP-FPM.
- **WordPress**: ejecuta PHP-FPM en el puerto 9000 y se conecta a MariaDB.
- **MariaDB**: almacena la base de datos de WordPress. Su puerto no está publicado
  en el host.

Servicios del bonus:

- **static**: sitio estático servido por su propio NGINX en el puerto 80 del contenedor,
  publicado en el 8080 del host. No usa PHP, ni base de datos, ni TLS
  ni volúmenes.
- **ftp**: servidor vsftpd que da acceso de lectura y escritura al volumen de
  WordPress por FTP, con el canal de control en el 21 y el canal de datos pasivo en el
  rango 21000-21010.
- **adminer**: cliente web de MariaDB para el navegador, publicado en el puerto 8081.
- **backup**: volcados programados de MariaDB guardados en el volumen `backup_data`.
- **redis**: caché de objetos de WordPress en su propio contenedor, en el puerto
  6379 de la red interna, sin puerto publicado y sin volumen.

Los ocho servicios comparten la red Docker dedicada `inception_net`. Se
encuentran entre sí por nombre de servicio. No se usan `network: host` ni `links`.

## Estructura

- `Makefile`: los comandos habituales del proyecto.
- `srcs/docker-compose.yml`: definición de servicios, imágenes, red y volúmenes.
- `srcs/.env`: variables locales del proyecto; no se versiona.
- `srcs/requirements/mariadb/`: Dockerfile, configuración y script de inicialización.
- `srcs/requirements/wordpress/`: Dockerfile, configuración de PHP-FPM y script de arranque.
- `srcs/requirements/nginx/`: Dockerfile, configuración de TLS/NGINX y certificado.
- `srcs/requirements/static/`: Dockerfile, `static.conf` e `index.html` del sitio estático.
- `srcs/requirements/ftp/`: Dockerfile, `vsftpd.conf` y `entrypoint.sh` del servidor FTP.
- `srcs/requirements/adminer/`: Dockerfile del cliente web de base de datos.
- `srcs/requirements/backup/`: Dockerfile, planificación de cron y scripts de copia.
- `srcs/requirements/redis/`: Dockerfile y `redis.conf` del servicio de caché.

## Configuración local

Compose lee las variables de un archivo `.env` situado junto a
`srcs/docker-compose.yml`, es decir, `srcs/.env`. Ese archivo es local y no debe
incluirse en Git. No escribas credenciales en Dockerfiles, scripts ni
documentación.

Variables de MariaDB y WordPress:

- `MYSQL_ROOT_PASSWORD`: contraseña de la cuenta root de MariaDB.
- `MYSQL_DATABASE`: nombre de la base de datos de WordPress.
- `MYSQL_USER`: usuario de la base de datos.
- `MYSQL_PASSWORD`: contraseña de ese usuario.

Variables del servicio FTP:

- `FTP_USER`: nombre del usuario FTP. Obligatoria.
- `FTP_PASSWORD`: contraseña de ese usuario. Obligatoria.
- `FTP_PASV_ADDRESS`: dirección que el servidor anuncia para el canal de datos
  pasivo. Opcional; si falta, se usa `127.0.0.1`.
- `BACKUP_RETENTION_DAYS`: número de días que se conservan las copias. Opcional; por defecto `7`.

Variables de WordPress:

- `WP_URL`: URL pública del sitio, guardada en `siteurl` y `home`. Opcional; por defecto `https://aitorres.42.fr`.
- `WP_TITLE`: título del sitio. Opcional; por defecto `Inception`.
- `WP_ADMIN_USER`: nombre de usuario del administrador. Obligatoria. Es el login de 42, `aitorres`.
- `WP_ADMIN_PASSWORD`: contraseña del administrador. Obligatoria.
- `WP_ADMIN_EMAIL`: correo del administrador. Opcional.
- `WP_USER`: segunda cuenta, con el rol de Suscriptor. Obligatoria.
- `WP_USER_PASSWORD`: contraseña de esa cuenta. Obligatoria.
- `WP_USER_EMAIL`: correo de esa cuenta. Opcional.

Las variables obligatorias se declaran en el compose con `:?`, de modo que si falta
alguna el arranque se detiene con un mensaje claro en lugar de levantar un
contenedor a medio funcionar.

## Construir y ejecutar

Desde la raíz del repositorio:

- `make`: construye las imágenes y arranca los servicios.
- `make build`: construye las imágenes sin arrancar los servicios.
- `make ps`: muestra el estado de los contenedores.
- `make logs`: sigue los logs de los servicios.
- `make down`: elimina contenedores y red; conserva los volúmenes.
- `make re`: elimina contenedores y red, reconstruye las imágenes y arranca
  los servicios de nuevo.
- `make reset`: elimina los volúmenes de datos de MariaDB y WordPress pero conserva
  `backup_data`. Después, vuelve a arrancar con `make up`.
- `make help`: muestra la lista de targets disponibles.

**Aviso:** `make reset` borra de forma permanente los datos persistentes de MariaDB y
WordPress. Las copias de `backup_data` se conservan.

Para trabajar con un solo servicio del bonus, sin tocar el resto:

    # Levanta solo el FTP, sin recrear los demás contenedores.
    docker compose -f srcs/docker-compose.yml up -d ftp

    # Levanta solo el sitio estático.
    docker compose -f srcs/docker-compose.yml up -d static

## Persistencia y red

Los volúmenes nombrados `mariadb_data` y `wordpress_data` conservan,
respectivamente, la base de datos y los archivos de WordPress cuando se eliminan
los contenedores. `backup_data` guarda los volcados de la base de datos por separado y sobrevive a `make reset`.
El proyecto usa el almacenamiento Docker de la VM; la ruta configurada como
`data-root` es `/home/aitorres/data/docker`.

`wordpress_data` no lo usa un único servicio:

- `wordpress` lo monta en `/var/www/wordpress` con lectura y escritura, porque ahí
  vive el sitio y ahí escribe WordPress sus archivos.
- `nginx` lo monta en la misma ruta en solo lectura (`:ro`), porque solo necesita
  leer los archivos para servirlos.
- `ftp` lo monta en la misma ruta con lectura y escritura, porque su función es
  subir y bajar archivos de ese volumen.

Que los tres apunten a la misma ruta es lo que hace que un archivo subido por FTP
aparezca en el sitio sin copiar nada a mano.

## Puertos publicados

Solo se publican en el host los puertos de los servicios que deben ser alcanzables
desde fuera:

- `443`: NGINX, la entrada HTTPS del sitio.
- `8080`: sitio estático del bonus, hacia el puerto 80 de su contenedor.
- `8081`: interfaz de Adminer del bonus.
- `21`: canal de control del FTP.
- `21000-21010`: canal de datos del FTP en modo pasivo.

MariaDB (3306), PHP-FPM (9000) y Redis (6379) no publican nada: solo se alcanzan
desde la red interna del proyecto.

El modo pasivo necesita que se publique su rango porque el servidor abre un puerto alto
para cada transferencia y le dice al cliente a cuál conectarse. Si ese rango no es
accesible, la conexión de control funciona pero la transferencia se queda colgada. Por eso `vsftpd.conf` lleva `pasv_address=127.0.0.1` como valor
por defecto y `entrypoint.sh` lo reescribe al arrancar cuando existe
`FTP_PASV_ADDRESS`, de modo que la misma imagen sirve para pruebas locales y para
conectarse desde otra máquina.

## TLS y dominio

El sitio se sirve en `https://aitorres.42.fr`. El certificado TLS es
autofirmado y se genera al construir la imagen de NGINX; el navegador puede
mostrar un aviso de confianza. Para acceder desde otra máquina, el
dominio debe resolver a la dirección de la VM.

El sitio estático no usa TLS: se sirve por HTTP en `http://127.0.0.1:8080`.

## Verificación

1. Ejecuta `make`.
2. Ejecuta `make ps` y confirma que los ocho servicios están en estado `Up`:
   `mariadb`, `wordpress`, `nginx`, `static`, `ftp`, `adminer`, `backup` y
   `redis`.
3. Abre `https://aitorres.42.fr` y verifica que WordPress carga.
4. Inicia sesión en `/wp-admin` con una cuenta local de WordPress.
5. Abre `http://127.0.0.1:8080` y verifica que el sitio estático responde.
6. Comprueba el FTP listando el volumen:

        # Lista la raíz del volumen con el usuario del bonus.
        curl --user "$FTP_USER:$FTP_PASSWORD" ftp://127.0.0.1/

7. Para comprobar la persistencia, ejecuta `make down` y luego `make`; confirma
   que el sitio sigue instalado y que los datos se mantienen.

## Bonus: Adminer

Adminer es el cliente web de base de datos del bonus. Se construye localmente,
como el resto, y se publica en el puerto `8081` del host hacia el `80` del contenedor.

### Estructura

- `srcs/requirements/adminer/Dockerfile`: imagen `adminer:1.0` sobre
  `debian:bookworm` con `apache2`, `libapache2-mod-php` y el paquete `adminer`.
- `srcs/docker-compose.yml`: servicio `adminer`, con `restart: always`,
  `depends_on: mariadb`, red `inception_net` y el mapeo `8081:80`.

### Decisiones de construcción

Se usa Apache con `mod_php` en lugar de NGINX porque Adminer es un único archivo PHP:
con `mod_php` Apache lo ejecuta sin pool, sin `fastcgi_pass` y sin un segundo
contenedor. NGINX necesitaría hablar con un PHP-FPM aparte, que es justo la
complejidad de la que el bonus no se beneficia.

El paquete de Debian coloca el programa en `/usr/share/adminer/adminer.php`. El
Dockerfile lo copia a `/var/www/html/index.php` y borra el `index.html` de
bienvenida de Debian: `DirectoryIndex` resuelve `index.html` antes que
`index.php`, así que sin ese borrado Apache servía su página de bienvenida y
Adminer quedaba tapado. El síntoma era un `200 OK` con `Content-Length: 10701`,
el tamaño de esa página.

También se fija `ServerName localhost` con `a2enconf` para que Apache no avise
en cada arranque de que no puede resolver su propio nombre.

### Conexión

El servidor que se escribe en el formulario es `mariadb`, el nombre del servicio en la
red de Compose, nunca `localhost`. Las credenciales son
`MYSQL_USER`, `MYSQL_PASSWORD` y `MYSQL_DATABASE` de `srcs/.env`; no se
duplican en el Dockerfile ni en el compose. Adminer no monta volúmenes: es un
cliente y todos los datos se quedan en `mariadb_data`.

### Verificación

1. `make ps` y confirma que `srcs-adminer-1` está `Up` con `8081->80/tcp`.
2. `curl -I http://127.0.0.1:8081` y comprueba `Server: Apache/2.4.72 (Debian)`
   y las cookies `adminer_sid` y `adminer_key`.
3. Abre `http://127.0.0.1:8081` e inicia sesión con el servidor `mariadb`, el usuario y
   la contraseña de `.env` y la base de datos `wordpress`.
4. Confirma que se listan las tablas `wp_*`.

### Resolución de problemas

- `docker compose logs adminer` sale vacío: Apache escribe en
  `/var/log/apache2/` dentro del contenedor y no en la salida estándar. No es un
  fallo.
- `curl: (56) Recv failure` justo después de recrear el contenedor: Apache aún estaba
  arrancando. Repite la petición unos segundos después.
- Desde otra máquina, el `8081` necesita su propia regla NAT en VirtualBox. La
  regla aplicada en caliente con `controlvm natpf1` no se guarda en la configuración
  de la VM; para que viaje en el OVA hay que añadirla con
  `modifyvm --natpf1` con la VM apagada.

### Makefile

`make adminer_on` levanta solo el servicio y muestra la URL;
`make adminer_off` lo para. Ambos siguen el mismo patrón que `static_on`,
`static_off`, `ftp_on` y `ftp_off`.


## Bonus: Backup

Servicio de copias de seguridad de MariaDB. Se construye localmente, como el
resto, y no publica ningún puerto: solo escribe en su volumen.

### Estructura

- `srcs/requirements/backup/Dockerfile`: imagen `backup:1.0` sobre
  `debian:bookworm` con `mariadb-client` y `cron`.
- `srcs/requirements/backup/conf/backup.cron`: tarea diaria, copiada a
  `/etc/cron.d/backup` con permisos `0644` y propietario `root:root`.
- `srcs/requirements/backup/tools/backup.sh`: volcado, compresión y retención.
- `srcs/requirements/backup/tools/entrypoint.sh`: publica las credenciales y
  arranca `cron` como proceso principal.
- `srcs/docker-compose.yml`: servicio `backup`, con `restart: always`,
  `depends_on: mariadb`, red `inception_net` y el volumen `backup_data`.

### Decisiones de construcción

`cron -f` es el PID 1 del contenedor. Es un demonio real en primer plano, no un
bucle de espera, así que cumple la regla del enunciado y el contenedor vive
mientras viva `cron`. Se comprueba con:

    # Debe imprimir cron, no sh ni tail.
    docker compose -f srcs/docker-compose.yml exec backup cat /proc/1/comm

`cron` no hereda el entorno del contenedor, así que un `mysqldump` lanzado desde el
crontab se quedaría sin credenciales. El entrypoint escribe
`/etc/backup.env` con `umask 077` antes de ceder el control, y `backup.sh`
lo carga con `set -a` y `.` al principio. El archivo queda como `-rw------- root root`,
de modo que solo root puede leerlo dentro del contenedor.

El crontab se copia sin extensión porque `cron` descarta los archivos de
`/etc/cron.d` cuyo nombre contiene un punto. Con `backup.cron` puesto así, la
tarea nunca se ejecutaría y no habría ningún error visible.

La contraseña se pasa a `mysqldump` mediante `MYSQL_PWD` y no con `--password`, para
que no aparezca en la lista de procesos del contenedor.

`--single-transaction` da un volcado consistente sin bloquear las tablas, de modo que
la copia no interrumpe a WordPress mientras se ejecuta. `--quick` vuelca
fila a fila en lugar de cargar la tabla entera en memoria. `--databases` incluye el
`CREATE DATABASE` y el `USE`, así que restaurar no requiere crear la
base de datos a mano.

### Variables

Se leen de `srcs/.env`, junto al compose:

- `MYSQL_DATABASE`, `MYSQL_USER`, `MYSQL_PASSWORD`: las mismas que usa WordPress.
- `BACKUP_RETENTION_DAYS`: días de copias que se conservan. Opcional; por defecto
  7.

`MYSQL_HOST` se define en el compose como `mariadb`, el nombre del servicio en la
red. Las credenciales no aparecen en el Dockerfile, ni en el compose ni en la
imagen.

### Volumen

`backup_data` se monta en `/backups` y es independiente de `mariadb_data` a
propósito: `make reset` elimina solo los volúmenes de MariaDB y WordPress y
conserva `backup_data`, de modo que las copias siguen disponibles para restaurar.

### Verificación

1. `make ps` y confirma que `srcs-backup-1` está `Up` con la imagen `backup:1.0`.
2. `docker compose -f srcs/docker-compose.yml exec backup cat /proc/1/comm` debe
   imprimir `cron`.
3. `docker compose -f srcs/docker-compose.yml exec backup ls -l /etc/backup.env`
   debe mostrar `-rw------- 1 root root`.
4. `make backup_now` debe terminar con las tres trazas y un tamaño distinto
   de cero.
5. `make backup_ls` debe listar el `.sql.gz` con su fecha.
6. Para comprobar que la tarea programada escribe en el log, reproduce su línea
   a mano:

        # La misma redirección que usa backup.cron hacia la stdout del PID 1.
        docker compose -f srcs/docker-compose.yml exec backup sh -c '/usr/local/bin/backup.sh >> /proc/1/fd/1 2>&1'

        # Ahora las trazas deben aparecer en el log del servicio.
        docker compose -f srcs/docker-compose.yml logs --tail=20 backup

### Resolución de problemas

- `docker compose logs backup` sale vacío tras `make backup_now`: no es un fallo.
  `make backup_now` usa `exec`, y la salida de un `exec` va al terminal, no a la
  stdout del PID 1. La tarea de `cron` sí escribe en el log porque su línea
  redirige a `/proc/1/fd/1`.
- El volcado existe pero está vacío: `backup.sh` comprueba el tamaño con `[ -s ]`
  y aborta con `set -e`, así que un fallo de credenciales deja el error en el log
  en lugar de un archivo medio válido.
- Restaurar borra y recrea las tablas: `mysqldump` incluye
  `--add-drop-table` por defecto. No es una fusión de datos.

### Makefile

`make backup_on` levanta solo el servicio, `make backup_off` lo para,
`make backup_now` ejecuta un volcado inmediato, `make backup_ls` lista las copias y
`make backup_restore FILE=<copia>` restaura una concreta. Siguen el mismo patrón
que `static_on`, `static_off`, `ftp_on`, `ftp_off`, `adminer_on` y `adminer_off`.


## Bonus: Redis

Caché de objetos de WordPress. Se construye localmente, como el resto, y no
publica ningún puerto: solo responde a WordPress por la red interna.

### Estructura

- `srcs/requirements/redis/Dockerfile`: imagen `redis:1.0` sobre `debian:bookworm`
  con `redis-server`.
- `srcs/requirements/redis/conf/redis.conf`: límite de memoria y política de desalojo.
- `srcs/docker-compose.yml`: servicio `redis`, con `restart: always`, red
  `inception_net`, sin `ports`, sin volumen y sin `depends_on`.
- `srcs/requirements/wordpress/Dockerfile`: extensión `php-redis`, el cliente
  PhpRedis que WordPress usa para hablar con Redis.
- `srcs/requirements/wordpress/tools/init-wordpress.sh`: escribe las constantes de
  Redis, instala y activa el plugin y activa la caché.

### Decisiones de construcción

`maxmemory 128mb` con `allkeys-lru` mantiene la caché acotada: cuando se llena,
Redis descarta lo que lleva más tiempo sin usarse en lugar de rechazar escrituras.
Una caché que crece sin límite acaba compitiendo por la memoria de la VM con
MariaDB y PHP-FPM.

Sin volumen: la caché es desechable y WordPress la reconstruye en la siguiente
visita. Persistirla solo añadiría un volumen que mantener para datos que se
pueden regenerar.

Sin puerto publicado: solo lo usa WordPress y ambos están en `inception_net`, así
que se alcanza como `redis:6379`. Publicarlo lo expondría al host para nada.

Sin `depends_on: redis` en el servicio `wordpress`: el plugin reintenta la
conexión, así que un Redis que arranque un segundo después no bloquea el sitio.
El sitio sigue funcionando sin caché hasta que Redis responde.

### Las constantes en wp-config.php

`wp config set` inserta la constante antes de una línea ancla. Por defecto busca
el comentario estándar de WordPress, que el `wp-config.php` generado por el script
no tiene, así que abortaba con `Unable to locate placement anchor` y, con `set -e`
y `restart: always`, el contenedor entraba en un bucle de reinicios. El ancla se
pasa de forma explícita:

    # Las dos constantes van justo encima del require_once, antes de que cargue wp-settings.php.
    wp config set WP_REDIS_HOST "$REDIS_HOST" --type=constant --anchor="require_once ABSPATH" --placement=before

La llamada es idempotente: se ejecuta en cada arranque y deja las mismas dos líneas.

### Variables

`REDIS_HOST` y `REDIS_PORT` se definen en el compose para el servicio `wordpress`
como `redis` y `6379`; no son secretos y no viven en `srcs/.env`. El script exige
las dos y se detiene con un mensaje claro si falta alguna.

### Verificación

1. `make ps` y confirma que `srcs-redis-1` está `Up` con `6379/tcp` y sin mapeo
   al host.
2. `docker compose -f srcs/docker-compose.yml exec redis redis-cli ping` debe
   responder `PONG`.
3. `make redis_status` debe responder `Status: Connected`, `Client: PhpRedis` y
   `Ping: 1`.
4. `make redis_demo` debe mostrar el conteo pasando de un número positivo a `0` y
   de vuelta a un número positivo tras la petición.
5. `make redis_ls` debe listar claves con el prefijo `wp:`.

### Resolución de problemas

- `Warning: 'redis' is not a registered wp command`: el plugin `redis-cache` aún
  no está activo, así que `wp redis` no existe. Compruébalo con
  `docker compose -f srcs/docker-compose.yml exec wordpress wp --allow-root --path=/var/www/wordpress plugin list`
  y confirma que `redis-cache` está `active` y `object-cache.php` es `dropin`.
- `Unable to locate placement anchor` al arrancar: falta el ancla en la llamada a
  `wp config set`, como se explica arriba.
- `dbsize` devuelve `0` justo después de un reinicio: la caché estaba vacía y aún
  no había llegado ninguna petición. Abre el sitio y vuelve a contar.
- `--scan --pattern 'wp_*'` no devuelve nada: el separador es dos puntos, no un
  guion bajo. El prefijo es `wp:`.

### Makefile

`make redis_on` levanta solo el servicio, `make redis_off` lo para,
`make redis_ls` muestra las claves, `make redis_clean` vacía la caché,
`make redis_status` muestra el estado del plugin y `make redis_demo` ejecuta la
secuencia vaciar-pedir-contar. Siguen el mismo patrón que `static_on`,
`static_off`, `ftp_on`, `ftp_off`, `adminer_on`, `adminer_off`, `backup_on` y
`backup_off`. `REDIS_URL` (por defecto `https://aitorres.42.fr`) es la URL que
pide `redis_demo`.
