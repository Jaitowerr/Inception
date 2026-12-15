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
  WordPress por FTP, con canal de control en el 21 y canal de datos pasivo en el
  rango 21000-21010.

Los cinco servicios comparten la red Docker dedicada `inception_net`. Se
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
- `make reset`: elimina también los volúmenes y sus datos. Después, hay que
  arrancar de nuevo con `make up`.
- `make help`: muestra la lista de targets disponibles.

**Atención:** `make reset` borra los datos persistentes de MariaDB y WordPress.

Para trabajar solo con un servicio del bonus, sin tocar el resto:

    # Levanta únicamente el FTP, sin recrear los demás contenedores.
    docker compose -f srcs/docker-compose.yml up -d ftp

    # Levanta únicamente el sitio estático.
    docker compose -f srcs/docker-compose.yml up -d static

## Persistencia y red

Los volúmenes nombrados `mariadb_data` y `wordpress_data` conservan,
respectivamente, la base de datos y los archivos de WordPress cuando se
eliminan los contenedores. El proyecto usa el almacenamiento Docker de la VM;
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
- `21`: canal de control del FTP.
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
2. Ejecuta `make ps` y confirma que los cinco servicios están en estado `Up`:
   `mariadb`, `wordpress`, `nginx`, `static` y `ftp`.
3. Abre `https://aitorres.42.fr` y verifica que WordPress carga.
4. Inicia sesión en `/wp-admin` con una cuenta de WordPress local.
5. Abre `http://127.0.0.1:8080` y verifica que responde el sitio estático.
6. Comprueba el FTP listando el volumen:

        # Lista la raíz del volumen con el usuario del bonus.
        curl --user "$FTP_USER:$FTP_PASSWORD" ftp://127.0.0.1/

7. Para comprobar persistencia, ejecuta `make down` y luego `make`; confirma
   que el sitio sigue instalado y los datos permanecen.