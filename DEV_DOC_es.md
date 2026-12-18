# DEV_DOC

## Arquitectura

La infraestructura se ejecuta en una máquina virtual Debian y se gestiona con
Docker Compose. Cada servicio se construye localmente desde su propio Dockerfile,
sin imágenes oficiales de los servicios y sin etiqueta `latest`.

Servicios obligatorios:

- **NGINX**: entrada HTTPS en el puerto 443; sirve los archivos estáticos de
  WordPress y reenvía las peticiones PHP a PHP-FPM.
- **WordPress**: ejecuta PHP-FPM en el puerto 9000 y se conecta a MariaDB.
- **MariaDB**: almacena la base de datos de WordPress. Su puerto no se publica
  en el host.

Servicios del bonus:

- **static**: sitio estático servido por su propio NGINX en el puerto 80 del
  contenedor, publicado en el 8080 del host. No usa PHP, ni base de datos, ni TLS,
  ni volúmenes.
- **ftp**: servidor vsftpd que da acceso de lectura y escritura al volumen de
  WordPress por FTP, con canal de control en el 2121 y canal de datos pasivo en el
  rango 21000-21010.
- **adminer**: cliente MariaDB en el navegador, publicado en el puerto 8081.
- **backup**: copias programadas de MariaDB guardadas en el volumen `backup_data`.

Los siete servicios comparten la red Docker dedicada `inception_net`. Se
descubren entre sí por nombre de servicio. No se usa `network: host` ni `links`.

## Estructura

- `Makefile`: comandos habituales del proyecto.
- `srcs/docker-compose.yml`: definición de servicios, imágenes, red y volúmenes.
- `srcs/.env`: variables locales del proyecto; no se versiona.
- `srcs/requirements/mariadb/`: Dockerfile, configuración y script de inicialización.
- `srcs/requirements/wordpress/`: Dockerfile, configuración PHP-FPM y script de inicio.
- `srcs/requirements/nginx/`: Dockerfile, configuración TLS/NGINX y certificado.
- `srcs/requirements/static/`: Dockerfile, `static.conf` e `index.html` del sitio estático.
- `srcs/requirements/ftp/`: Dockerfile, `vsftpd.conf` y `entrypoint.sh` del servidor FTP.
- `srcs/requirements/adminer/`: Dockerfile del cliente web de base de datos.
- `srcs/requirements/backup/`: Dockerfile, tarea cron y scripts de copias.

## Configuración local

Compose lee las variables de un archivo `.env` situado junto a
`srcs/docker-compose.yml`, es decir `srcs/.env`. Ese archivo es local y no debe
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
- `BACKUP_RETENTION_DAYS`: días que se conservan las copias. Opcional; por defecto `7`.

Las variables obligatorias se declaran en el compose con `:?`, de modo que si
falta alguna el arranque se detiene con un mensaje claro en lugar de levantar un
contenedor a medias.

## Construcción y ejecución

Desde la raíz del repositorio:

- `make`: construye las imágenes y arranca los servicios.
- `make build`: construye las imágenes sin arrancar los servicios.
- `make ps`: muestra el estado de los contenedores.
- `make logs`: sigue los registros de los servicios.
- `make down`: elimina contenedores y red; conserva los volúmenes.
- `make re`: elimina contenedores y red, reconstruye las imágenes y vuelve
  a arrancar los servicios.
- `make reset`: elimina los volúmenes de MariaDB y WordPress, pero conserva
  `backup_data`. Después, arranca de nuevo con `make up`.
- `make help`: muestra la lista de targets disponibles.

**Atención:** `make reset` borra permanentemente los datos persistentes de MariaDB
y WordPress. Las copias del volumen `backup_data` se conservan.

Para trabajar solo con un servicio del bonus, sin tocar el resto:

    # Levanta únicamente el FTP, sin recrear los demás contenedores.
    docker compose -f srcs/docker-compose.yml up -d ftp

    # Levanta únicamente el sitio estático.
    docker compose -f srcs/docker-compose.yml up -d static

## Persistencia y red

Los volúmenes nombrados `mariadb_data` y `wordpress_data` conservan,
respectivamente, la base de datos y los archivos de WordPress cuando se
eliminan los contenedores. `backup_data` guarda los volcados por separado y
sobrevive a `make reset`. El proyecto usa el almacenamiento Docker de la VM;
la ruta configurada para `data-root` es `/home/aitorres/data/docker`.

`wordpress_data` no lo usa un solo servicio:

- `wordpress` lo monta en `/var/www/wordpress` con lectura y escritura, porque
  es donde vive el sitio y donde WordPress escribe sus archivos.
- `nginx` lo monta en la misma ruta en solo lectura (`:ro`), porque solo necesita
  leerlos para servirlos.
- `ftp` lo monta en la misma ruta con lectura y escritura, porque su función es
  subir y bajar archivos de ese volumen.

Que los tres apunten a la misma ruta es lo que hace que un archivo subido por FTP
aparezca en el sitio sin copiar nada a mano.

## Puertos publicados

Solo se publican en el host los puertos de los servicios que deben ser
alcanzables desde fuera:

- `443`: NGINX, entrada HTTPS del sitio.
- `8080`: sitio estático del bonus, hacia el puerto 80 de su contenedor.
- `8081`: interfaz Adminer del bonus.
- `2121`: canal de control del FTP.
- `21000-21010`: canal de datos del FTP en modo pasivo.

MariaDB (3306) y PHP-FPM (9000) no publican nada: solo son accesibles desde la
red interna del proyecto.

El modo pasivo necesita su rango publicado porque el servidor abre un puerto alto
para cada transferencia y le indica al cliente a cuál conectarse. Si ese rango no
está accesible, la conexión de control funciona pero la transferencia se queda
colgada. Por eso `vsftpd.conf` trae `pasv_address=127.0.0.1` como valor por
defecto y `entrypoint.sh` lo reescribe al arrancar cuando existe
`FTP_PASV_ADDRESS`, de forma que la misma imagen sirve para probar en local y para
conectarse desde otra máquina.

## TLS y dominio

El sitio se sirve en `https://aitorres.42.fr`. El certificado TLS es
autofirmado y se genera al construir la imagen de NGINX; el navegador puede
mostrar una advertencia de confianza. Para acceder desde otra máquina, el
dominio debe resolver a la dirección de la VM.

El sitio estático no usa TLS: se sirve por HTTP en `http://127.0.0.1:8080`.

## Verificación

1. Ejecuta `make`.
2. Ejecuta `make ps` y confirma que los siete servicios están en estado `Up`:
   `mariadb`, `wordpress`, `nginx`, `static`, `ftp`, `adminer` y `backup`.
3. Abre `https://aitorres.42.fr` y verifica que WordPress carga.
4. Inicia sesión en `/wp-admin` con una cuenta de WordPress local.
5. Abre `http://127.0.0.1:8080` y verifica que responde el sitio estático.
6. Comprueba el FTP listando el volumen:

        # Lista la raíz del volumen con el usuario del bonus.
        curl --user "$FTP_USER:$FTP_PASSWORD" ftp://127.0.0.1/

7. Para comprobar persistencia, ejecuta `make down` y luego `make`; confirma
   que el sitio sigue instalado y los datos permanecen.

   ## Bonus: Adminer

Adminer es el cliente web de base de datos del bonus. Se construye localmente,
como el resto, y se publica en el puerto `8081` del host hacia el `80` del
contenedor.

### Estructura

- `srcs/requirements/adminer/Dockerfile`: imagen `adminer:1.0` sobre
  `debian:bookworm` con `apache2`, `libapache2-mod-php` y el paquete `adminer`.
- `srcs/docker-compose.yml`: servicio `adminer`, con `restart: always`,
  `depends_on: mariadb`, red `inception_net` y el mapeo `8081:80`.

### Decisiones de construcción

Se usa Apache con `mod_php` y no NGINX porque Adminer es un único archivo PHP:
con `mod_php` Apache lo ejecuta sin pool, sin `fastcgi_pass` y sin un segundo
contenedor. NGINX necesitaría hablar con un PHP-FPM aparte, que es justo la
complejidad que el bonus no aporta.

El paquete Debian coloca el programa en `/usr/share/adminer/adminer.php`. El
Dockerfile lo copia a `/var/www/html/index.php` y borra el `index.html` de
bienvenida de Debian: `DirectoryIndex` resuelve `index.html` antes que
`index.php`, así que sin ese borrado Apache servía su página de presentación y
Adminer quedaba tapado. El síntoma era un `200 OK` con `Content-Length: 10701`,
el tamaño de esa página.

También se fija `ServerName localhost` con `a2enconf` para que Apache no avise
en cada arranque de que no puede resolver su propio nombre.

### Conexión

El servidor que se escribe en el formulario es `mariadb`, el nombre del
servicio en la red de Compose, nunca `localhost`. Las credenciales son
`MYSQL_USER`, `MYSQL_PASSWORD` y `MYSQL_DATABASE` de `srcs/.env`; no se
duplican en el Dockerfile ni en el compose. Adminer no monta volúmenes: es un
cliente y todos los datos siguen en `mariadb_data`.

### Verificación

1. `make ps` y confirmar que `srcs-adminer-1` está `Up` con `8081->80/tcp`.
2. `curl -I http://127.0.0.1:8081` y comprobar `Server: Apache/2.4.72 (Debian)`
   y las cookies `adminer_sid` y `adminer_key`.
3. Abrir `http://127.0.0.1:8081` y entrar con servidor `mariadb`, el usuario y
   la contraseña del `.env` y la base de datos `wordpress`.
4. Confirmar que se listan las tablas `wp_*`.

### Diagnóstico

- `docker compose logs adminer` sale vacío: Apache escribe en
  `/var/log/apache2/` dentro del contenedor y no en la salida estándar. No es un
  fallo.
- `curl: (56) Recv failure` justo después de recrear el contenedor: Apache aún
  estaba arrancando. Se repite la petición unos segundos después.
- Desde otra máquina, el `8081` necesita su propia regla NAT en VirtualBox. La
  regla aplicada en caliente con `controlvm natpf1` no se guarda en la
  configuración de la VM; para que viaje en la OVA hay que añadirla con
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
bucle de espera, así que cumple la regla del subject y el contenedor vive
mientras viva `cron`. Se comprueba con:

    # Debe imprimir cron, no sh ni tail.
    docker compose -f srcs/docker-compose.yml exec backup cat /proc/1/comm

`cron` no hereda el entorno del contenedor, así que un `mysqldump` lanzado desde
el crontab se quedaría sin credenciales. El entrypoint escribe
`/etc/backup.env` con `umask 077` antes de ceder el control, y `backup.sh` lo
carga con `set -a` y `.` al empezar. El fichero queda en `-rw------- root root`,
de modo que solo root lo puede leer dentro del contenedor.

El crontab se copia sin extensión porque `cron` descarta los ficheros de
`/etc/cron.d` cuyo nombre contiene un punto. Con `backup.cron` en su sitio, la
tarea no se ejecutaría nunca y no habría ningún error visible.

La contraseña se pasa a `mysqldump` por `MYSQL_PWD` y no con `--password`, para
que no aparezca en la lista de procesos del contenedor.

`--single-transaction` da un volcado consistente sin bloquear las tablas, así que
la copia no interrumpe el WordPress mientras se hace. `--quick` vuelca fila a
fila en lugar de cargar la tabla entera en memoria. `--databases` incluye el
`CREATE DATABASE` y el `USE`, de modo que la restauración no necesita crear la
base a mano.

### Variables

Se leen de `srcs/.env`, junto al compose:

- `MYSQL_DATABASE`, `MYSQL_USER`, `MYSQL_PASSWORD`: las mismas que usa WordPress.
- `BACKUP_RETENTION_DAYS`: días de copias que se conservan. Opcional; por defecto
  7.

`MYSQL_HOST` se fija en el compose como `mariadb`, el nombre del servicio en la
red. Las credenciales no aparecen en el Dockerfile, ni en el compose, ni en la
imagen.

### Volumen

`backup_data` se monta en `/backups` y es independiente de `mariadb_data` a
propósito: `make reset` elimina solo los volúmenes de MariaDB y WordPress y
conserva `backup_data`, así que las copias siguen disponibles para restaurar.

### Verificación

1. `make ps` y confirmar que `srcs-backup-1` está `Up` con la imagen `backup:1.0`.
2. `docker compose -f srcs/docker-compose.yml exec backup cat /proc/1/comm` debe
   imprimir `cron`.
3. `docker compose -f srcs/docker-compose.yml exec backup ls -l /etc/backup.env`
   debe mostrar `-rw------- 1 root root`.
4. `make backup_now` debe terminar con las tres trazas y un tamaño distinto de
   cero.
5. `make backup_ls` debe listar el `.sql.gz` con su fecha.
6. Para comprobar que la tarea programada escribe en el log, reproducir su línea
   a mano:

        # Misma redirección que usa backup.cron hacia el stdout del PID 1.
        docker compose -f srcs/docker-compose.yml exec backup sh -c '/usr/local/bin/backup.sh >> /proc/1/fd/1 2>&1'

        # Ahora las trazas deben aparecer en el log del servicio.
        docker compose -f srcs/docker-compose.yml logs --tail=20 backup

### Diagnóstico

- `docker compose logs backup` sale vacío tras `make backup_now`: no es un fallo.
  `make backup_now` usa `exec`, y la salida de un `exec` va a la terminal, no al
  stdout del PID 1. La tarea de `cron` sí escribe en el log porque su línea
  redirige a `/proc/1/fd/1`.
- El volcado existe pero está vacío: `backup.sh` comprueba el tamaño con `[ -s ]`
  y aborta con `set -e`, así que un fallo de credenciales deja el error en el log
  en lugar de un fichero válido a medias.
- La restauración borra y recrea las tablas: `mysqldump` incluye
  `--add-drop-table` por defecto. No es una fusión de datos.

### Makefile

`make backup_on` levanta solo el servicio, `make backup_off` lo para,
`make backup_now` lanza un volcado inmediato, `make backup_ls` lista las copias y
`make backup_restore FILE=<copia>` restaura una concreta. Siguen el mismo patrón
que `static_on`, `static_off`, `ftp_on`, `ftp_off`, `adminer_on` y `adminer_off`.
