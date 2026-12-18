# USER_DOC

## Servicios

Servicios obligatorios:

- **NGINX**: único punto de entrada; sirve el sitio por HTTPS en el puerto 443.
- **WordPress (PHP-FPM)**: el sitio web y su panel de administración.
- **MariaDB**: base de datos de WordPress; no es accesible desde fuera.

Servicios del bonus:

- **static**: sitio estático independiente, servido por HTTP en el puerto 8080.
  No usa WordPress ni base de datos: devuelve siempre la misma página.
- **ftp**: servidor FTP que da acceso de lectura y escritura a los archivos de
  WordPress, para subir y bajar archivos sin entrar en la máquina.
- **adminer**: gestión de la base de datos desde el navegador en el puerto 8081.
- **backup**: copias programadas de MariaDB, guardadas en el volumen `backup_data`.
- **redis**: caché de objetos de WordPress en su propio contenedor; no publica
  ningún puerto y solo es alcanzable desde la red interna del proyecto.

## Arrancar y parar

Desde la raíz del repositorio:

- `make`: construye las imágenes y arranca el proyecto.
- `make down`: para y elimina los contenedores; los datos se conservan.
- `make re`: reinicia el proyecto reconstruyendo las imágenes.
- `make reset`: elimina los volúmenes de MariaDB y WordPress, pero conserva
  `backup_data`. Después, arranca de nuevo con `make up`.
- `make help`: muestra la lista de targets disponibles.

**Atención:** `make reset` borra permanentemente los datos persistentes de MariaDB
y WordPress. Las copias del volumen `backup_data` se conservan.

## Acceso

- Sitio: `https://aitorres.42.fr`
- Panel de administración: `https://aitorres.42.fr/wp-admin`
- Sitio estático del bonus: `http://127.0.0.1:8080`

El certificado es autofirmado, así que el navegador mostrará una advertencia
que hay que aceptar. El dominio debe resolver a la máquina donde corre el
proyecto (archivo `hosts`).

El sitio estático no usa certificado ni dominio: se abre por HTTP con la
dirección y el puerto, y no muestra ninguna advertencia.

## Credenciales

Las contraseñas no están en el repositorio. Las variables de MariaDB están en un
archivo local `srcs/.env`, ignorado por Git, que hay que crear antes de arrancar.
Las cuentas de WordPress son:

- Administrador: `nimda_wp`
- Usuario normal (Suscriptor): `aitorres_wd`

Sus contraseñas se guardan fuera del repositorio.

El FTP usa su propio usuario, también definido en `srcs/.env` mediante
`FTP_USER` y `FTP_PASSWORD`. Si falta cualquiera de las dos, el contenedor del
FTP no arranca y lo indica con un mensaje claro.

## FTP: subir y bajar archivos

El FTP sirve para mover archivos a mano: subir una imagen, dejar un documento o
bajar una copia de algo que ya está en el sitio. La raíz del FTP es la raíz de
WordPress, así que lo que subes aparece en el sitio y lo que hay en el sitio lo
puedes descargar. No hay una carpeta aparte que luego haya que copiar a mano.

### Conectarse

Con un cliente gráfico como FileZilla:

- Servidor: `127.0.0.1`
- Puerto: `21`
- Usuario y contraseña: los de `FTP_USER` y `FTP_PASSWORD` de `srcs/.env`
- Modo de transferencia: pasivo

Desde una terminal, con `curl`:

    # Lista la raíz del volumen de WordPress a través del FTP.
    curl --user "$FTP_USER:$FTP_PASSWORD" ftp://127.0.0.1/

### Subir un archivo

    # Sube un archivo local a la raíz del volumen de WordPress.
    curl --user "$FTP_USER:$FTP_PASSWORD" -T archivo.txt ftp://127.0.0.1/archivo.txt

El archivo queda en el volumen y NGINX lo sirve como archivo estático, así que se
puede abrir en el navegador en `https://aitorres.42.fr/archivo.txt`.

### Bajar un archivo

    # Descarga un archivo del volumen al directorio actual.
    curl --user "$FTP_USER:$FTP_PASSWORD" ftp://127.0.0.1/archivo.txt -o archivo.txt

### Borrar un archivo

    # Borra un archivo del volumen por FTP.
    curl --user "$FTP_USER:$FTP_PASSWORD" ftp://127.0.0.1/ -Q 'DELE archivo.txt'

### Qué permisos tienen los archivos subidos

Los archivos que ya estaban en el volumen pertenecen a `www-data` con permisos
`775`. Los que se suben por FTP quedan como `ftpuser` con permisos `644`, porque
el servidor aplica `local_umask=022`. WordPress los puede leer, pero no
reescribirlos. Si un archivo subido tiene que ser modificable por WordPress, hay
que ajustar sus permisos dentro del contenedor.

### Si la conexión se queda colgada

El FTP usa dos conexiones: una de control por el puerto 21 y otra de datos. En
modo pasivo el servidor abre un puerto alto del rango 21000-21010 y le dice al
cliente a cuál conectarse. Si ese rango no es alcanzable, la conexión de control
funciona pero la transferencia se queda esperando. En ese caso hay que revisar
que los puertos estén publicados y que `FTP_PASV_ADDRESS` en `srcs/.env` tenga
una dirección que el cliente pueda alcanzar.

## Comprobar que todo funciona

- `make ps`: los ocho contenedores deben aparecer en estado `Up`: `mariadb`,
  `wordpress`, `nginx`, `static`, `ftp`, `adminer`, `backup` y `redis`.
- `make logs`: muestra los registros de los servicios en tiempo real.
- `https://aitorres.42.fr` debe cargar el sitio sin volver al instalador.
- `http://127.0.0.1:8080` debe mostrar el sitio estático del bonus.
- El FTP debe listar el contenido del volumen con el usuario de `srcs/.env`.



## Adminer (bonus)

Adminer permite administrar la base de datos de WordPress desde el navegador.
Se abre en:

- `http://127.0.0.1:8081`

En el formulario de acceso, selecciona **MySQL** y rellena:

- **Servidor:** `mariadb`
- **Usuario:** el valor de `MYSQL_USER` en `srcs/.env`
- **Contraseña:** el valor de `MYSQL_PASSWORD` en `srcs/.env`
- **Base de datos:** el valor de `MYSQL_DATABASE` en `srcs/.env`

El servidor debe ser `mariadb`, no `localhost`: Adminer y MariaDB están en
contenedores distintos y se comunican por la red interna del proyecto. No
incluyas las contraseñas en este documento ni en Git.

Para iniciar o parar Adminer sin afectar al resto de los servicios:

- `make adminer_on`: inicia Adminer.
- `make adminer_off`: para Adminer.

Al entrar, Adminer muestra la base de datos y sus tablas. Úsalo con cuidado:
desde aquí se pueden modificar o eliminar datos.

Si accedes desde el navegador de otra máquina y la página no abre, puede hacer
falta una regla NAT de VirtualBox para el puerto `8081`. Para acceder desde la
misma máquina virtual, abre `http://127.0.0.1:8081`.


## Copias de seguridad (bonus)

El proyecto hace copias de la base de datos para poder recuperar el sitio si algo
se estropea. Las copias se guardan en un volumen propio, separado del de MariaDB,
así que sobreviven incluso a `make reset`.

### Lanzar una copia ahora

    # Genera una copia inmediata, sin esperar a la copia diaria.
    make backup_now

El proyecto hace además una copia automática cada día a las 03:00. No hay que
hacer nada para que ocurra.

### Ver las copias guardadas

    # Lista las copias con su tamaño y su fecha.
    make backup_ls

Cada copia se llama `<base>_<fecha>.sql.gz`, con la fecha en UTC. Se conservan
las de los últimos 7 días; las más antiguas se borran solas para que el disco no
se llene.

### Restaurar una copia

    # Restaura una copia concreta; el nombre sale de make backup_ls.
    make backup_restore FILE=wordpress_20261216-021841.sql.gz

**Atención:** restaurar sustituye las tablas actuales por las de la copia. Lo que
se haya creado después de esa copia se pierde. Para una restauración limpia,
para el proyecto con `make down` antes y vuelve a arrancarlo con `make up`
después.

### Arrancar y parar el servicio

- `make backup_on`: arranca el servicio de copias si estaba parado.
- `make backup_off`: lo para; las copias ya guardadas siguen ahí.

### Comprobar que funciona

- `make ps`: debe aparecer `srcs-backup-1` en estado `Up`.
- `make backup_now` debe terminar con tres líneas: inicio del volcado, tamaño del
  fichero y retención aplicada.
- `make backup_ls` debe mostrar al menos un `.sql.gz` con tamaño distinto de cero.


## Caché Redis (bonus)

Redis guarda en memoria la caché de objetos de WordPress, así que las consultas y
opciones que el sitio repite se sirven sin volver a preguntar a MariaDB. Corre en
su propio contenedor y no publica ningún puerto: solo lo alcanza WordPress, por
la red interna del proyecto.

No hay que configurar nada a mano. En el primer arranque, `init-wordpress.sh`
escribe `WP_REDIS_HOST` y `WP_REDIS_PORT` en `wp-config.php`, instala y activa el
plugin `redis-cache` y activa la caché.

### Comprobar que funciona

    # Estado del plugin dentro de WordPress: Connected, PhpRedis y Ping: 1.
    make redis_status

    # Vacía la caché, pide el sitio y muestra cómo se rellena.
    make redis_demo

`make redis_demo` imprime el número de claves, vacía la caché, muestra el `0`,
pide `https://aitorres.42.fr` y vuelve a contar. Si el último número es mayor
que cero, WordPress reconstruyó la caché con una sola visita.

### Listar las claves cacheadas

    # Número de claves y una muestra de sus nombres.
    make redis_ls

Las claves llevan el prefijo `wp:` y se reconocen a la vista:
`wp:userlogins:<usuario>`, `wp:post-queries:wp_query-...`, `wp:transient:...`.

### Arrancar y parar el servicio

- `make redis_on`: arranca el contenedor de Redis.
- `make redis_off`: lo para. WordPress sigue sirviendo el sitio, solo sin caché.
- `make redis_clean`: vacía la caché sin parar nada.

La caché es desechable: vaciarla o perderla no cuesta nada, porque WordPress la
reconstruye en la siguiente visita. Los datos de verdad se quedan en MariaDB.
