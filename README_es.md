*This project has been created as part of the 42 curriculum by aitorres.*

<div align="center">

```
██╗ ███╗   ██╗  ██████╗ ███████╗ ██████╗  ████████╗ ██╗  ██████╗  ███╗   ██╗
██║ ████╗  ██║ ██╔════╝ ██╔════╝ ██╔══██╗ ╚══██╔══╝ ██║ ██╔═══██╗ ████╗  ██║
██║ ██╔██╗ ██║ ██║      █████╗   ██████╔╝    ██║    ██║ ██║   ██║ ██╔██╗ ██║
██║ ██║╚██╗██║ ██║      ██╔══╝   ██╔═══╝     ██║    ██║ ██║   ██║ ██║╚██╗██║
██║ ██║ ╚████║ ╚██████╗ ███████╗ ██║         ██║    ██║ ╚██████╔╝ ██║ ╚████║
╚═╝ ╚═╝  ╚═══╝  ╚═════╝ ╚══════╝ ╚═╝         ╚═╝    ╚═╝  ╚═════╝  ╚═╝  ╚═══╝
   Un sueño dentro de un contenedor, dentro de una VM · aitorres
```

![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white)
![Debian](https://img.shields.io/badge/Debian-bookworm-A81D33?logo=debian&logoColor=white)
![NGINX](https://img.shields.io/badge/NGINX-TLS%201.2%2F1.3-009639?logo=nginx&logoColor=white)
![WordPress](https://img.shields.io/badge/WordPress-PHP--FPM-21759B?logo=wordpress&logoColor=white)
![MariaDB](https://img.shields.io/badge/MariaDB-003545?logo=mariadb&logoColor=white)
![School](https://img.shields.io/badge/school-42-black?logo=42&logoColor=white)

</div>

# Inception

## Índice

1. [Descripción](#1-descripción)
2. [Arquitectura](#2-arquitectura)
3. [Decisiones de diseño](#3-decisiones-de-diseño)
4. [Instrucciones](#4-instrucciones)
5. [Los servicios por dentro](#5-los-servicios-por-dentro)
6. [Docker Compose y Makefile](#6-docker-compose-y-makefile)
7. [Bonus](#7-bonus)
8. [Pruebas de transferencia FTP](#8-pruebas-de-transferencia-ftp)
9. [Problemas que me encontré](#9-problemas-que-me-encontré)
10. [Recursos y uso de IA](#10-recursos-y-uso-de-ia)

Documentación adicional en la raíz del repositorio: [`USER_DOC.md`](USER_DOC.md) y [`DEV_DOC.md`](DEV_DOC.md), con sus versiones en español en [`USER_DOC_es.md`](USER_DOC_es.md) y [`DEV_DOC_es.md`](DEV_DOC_es.md).

---

## 1. Descripción

Inception monta una infraestructura web pequeña con **Docker Compose** dentro de una **máquina virtual Debian**. Cada servicio va en su propio contenedor y cada imagen se construye con un Dockerfile escrito por mí: no se descarga ninguna imagen ya hecha de NGINX, WordPress o MariaDB, solo la base `debian:bookworm`.

El resultado es un WordPress funcionando en `https://aitorres.42.fr`, con su base de datos, su panel de administración y sus datos intactos aunque se borren los contenedores.

### Qué hay montado

**Parte obligatoria:**

| Servicio | Imagen | Qué hace | Puerto en el host |
|---|---|---|---|
| `nginx` | `nginx:1.0` | Único punto de entrada. HTTPS con TLS 1.2 y 1.3 | **443** |
| `wordpress` | `wordpress:1.0` | WordPress ejecutado por PHP-FPM (sin NGINX dentro) | ninguno |
| `mariadb` | `mariadb:1.0` | Base de datos de WordPress | ninguno |

A ellos se suman cuatro servicios de **bonus** (`static`, `ftp`, `adminer` y `backup`), descritos en la [sección 7](#7-bonus).

Y alrededor:

- Una red Docker propia, `inception_net`.
- Tres volúmenes nombrados: `mariadb_data` (la base de datos), `wordpress_data` (los archivos del sitio) y `backup_data` (las copias del bonus). Sus datos quedan en `/home/aitorres/data`.
- Dos usuarios en WordPress: el administrador `nimda_wp` (el nombre del administrador no puede contener "admin") y un usuario normal, `aitorres_wd`.
- Todos los contenedores se reinician solos si caen.

### Qué hay en el repositorio

Todo es de elaboración propia salvo la imagen base:

- Un Dockerfile por servicio, su configuración (`conf/`) y su script de arranque (`tools/`).
- `srcs/docker-compose.yml`, que lo une todo.
- Un `Makefile` en la raíz que envuelve a Compose.
- Esta documentación.

```
.
├── Makefile
├── README.md
├── README_es.md
├── USER_DOC.md
├── USER_DOC_es.md
├── DEV_DOC.md
├── DEV_DOC_es.md
└── srcs/
    ├── .env                    (local, no está en Git)
    ├── docker-compose.yml
    └── requirements/
        ├── adminer/    Dockerfile
        ├── backup/     Dockerfile · conf/ · tools/
        ├── ftp/        Dockerfile · conf/
        ├── mariadb/    Dockerfile · conf/ · tools/
        ├── nginx/      Dockerfile · conf/
        ├── redis/      Dockerfile · conf/
        ├── static/     Dockerfile · conf/
        └── wordpress/  Dockerfile · conf/ · tools/
```

---

## 2. Arquitectura

```
                        Navegador
                            │  HTTPS :443
                            ▼
┌─ VM Debian ─────────────────────────────────────────────┐
│                                                         │
│  red Docker: inception_net                              │
│                                                         │
│    nginx ──── FastCGI :9000 ────► wordpress             │
│      │                              │   │               │
│      │ lee (solo lectura)           │   │ :3306         │
│      │                              │   ▼               │
│      ▼                              │  mariadb          │
│  wordpress_data ◄───────────────────┘   │               │
│       (wordpress lee y escribe)         ▼               │
│                                    mariadb_data         │
│                                                         │
│  data-root de Docker: /home/aitorres/data/docker        │
└─────────────────────────────────────────────────────────┘
```

El esquema muestra solo la parte obligatoria; los servicios del bonus están en la [sección 7](#7-bonus).

Cómo viaja una petición:

1. El navegador llega al 443, que solo publica NGINX. NGINX termina el TLS.
2. Si piden un archivo estático (imagen, CSS, JS), NGINX lo lee directamente del volumen de WordPress.
3. Si piden un `.php`, NGINX se lo pasa por FastCGI a `wordpress:9000`.
4. PHP-FPM ejecuta WordPress, que consulta a `mariadb:3306`.
5. La respuesta vuelve por el mismo camino.

Los contenedores se encuentran por **nombre de servicio** gracias al DNS interno de la red Docker; no hay ninguna IP escrita en ningún archivo. MariaDB y PHP-FPM no publican puertos: solo se alcanzan desde dentro de la red.

---

## 3. Decisiones de diseño

### Máquina virtual vs Docker

| | Máquina virtual | Contenedor Docker |
|---|---|---|
| Qué aísla | Un sistema operativo completo, con su kernel | Un proceso, compartiendo el kernel del host |
| Peso | Gigas | Decenas o cientos de MB |
| Arranque | Minutos | Segundos |
| Aislamiento | Más fuerte | Más ligero (namespaces y cgroups) |

Aquí se usan las dos cosas: la VM es el entorno que exige el proyecto y donde corre Docker; dentro, cada servicio es un contenedor. La VM es el edificio y los contenedores son las salas.

### Variables de entorno vs secrets

| | Variables de entorno | Docker secrets |
|---|---|---|
| Cómo llegan al servicio | Como variables del proceso | Como archivos en `/run/secrets/` |
| ¿Salen en `docker inspect`? | Sí | No |
| Complejidad | Mínima | El script tiene que leer archivos |

Uso variables de entorno cargadas desde `srcs/.env`, que está fuera de Git. Nunca hay contraseñas en un Dockerfile (lo escrito ahí queda grabado en la imagen), ni en los scripts, ni en el compose. Los secrets serían el siguiente paso en seguridad; aquí he preferido mantenerlo simple y legible.

### Red Docker vs red del host

Con `network: host` el contenedor usa directamente la red de la máquina: no hay aislamiento, se pisan los puertos y no hay nombres de servicio. Con una red Docker dedicada cada contenedor tiene su propia IP, se resuelven por nombre y solo sale al exterior lo que declaro en `ports:`. Por eso uso `inception_net`. `network: host` y `links` están prohibidos.

### Volúmenes vs bind mounts

| | Volumen nombrado | Bind mount |
|---|---|---|
| Quién gestiona la ruta | Docker | Yo, con una ruta del host |
| Portabilidad | Alta | Depende de la estructura del host |
| En este proyecto | Se usa para BD y WordPress | Prohibido para ellos |

Para que los datos queden en `/home/aitorres/data` sin usar bind mounts, cambio el `data-root` de Docker a `/home/aitorres/data/docker`. Así los volúmenes nombrados acaban físicamente en `/home/aitorres/data/docker/volumes/`.

### Otras decisiones

- **`debian:bookworm` como base:** es la penúltima versión estable de Debian (la estable actual es la 13, trixie), como pide el proyecto.
- **Etiqueta `1.0`, nunca `latest`**, y cada imagen se llama igual que su servicio.
- **PHP-FPM escucha por TCP en el 9000**, no por socket Unix: un socket no se puede alcanzar desde otro contenedor.
- **Scripts de arranque con `exec` al final:** el servicio real queda como PID 1, recibe las señales de parada y el contenedor vive mientras él viva. Nada de `tail -f`, `sleep infinity` ni bucles infinitos.
- **Esperas con límite:** cuando un script espera a MariaDB lo hace con un máximo de 30 intentos y luego falla con un error claro.

---

## 4. Instrucciones

### Requisitos

- Una máquina virtual Debian (yo uso Debian 13 en VirtualBox, sin entorno gráfico).
- Docker Engine y el plugin de Compose.
- `make` y `git`.

### Instalar Docker en Debian

Desde el repositorio oficial de Docker (los paquetes de Debian van por detrás):

```bash
sudo apt update
sudo apt install -y ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin make git
sudo usermod -aG docker $USER
```

Cierra sesión y vuelve a entrar para que el grupo `docker` se aplique, y comprueba con `docker run hello-world`.

### Guardar los datos en `/home/aitorres/data`

Esto se hace en la máquina (no está en el repo) y **antes** del primer `make`:

```bash
sudo systemctl stop docker docker.socket
sudo mkdir -p /home/aitorres/data/docker
echo '{ "data-root": "/home/aitorres/data/docker" }' | sudo tee /etc/docker/daemon.json
sudo systemctl start docker
docker info --format '{{.DockerRootDir}}'
```

La última línea debe imprimir `/home/aitorres/data/docker`.

### Crear el archivo `.env`

El archivo `srcs/.env` no está en Git. Créalo con tus propios valores. Todas las variables son obligatorias salvo `FTP_PASV_ADDRESS` y `BACKUP_RETENTION_DAYS`, que son opcionales, y Compose aborta con un mensaje claro si falta alguna de las obligatorias:

```env
MYSQL_ROOT_PASSWORD=<contraseña_de_root>
MYSQL_DATABASE=wordpress
MYSQL_USER=wpuser
MYSQL_PASSWORD=<contraseña_del_usuario>

WP_URL=https://aitorres.42.fr
WP_TITLE=Inception
WP_ADMIN_USER=nimda_wp
WP_ADMIN_PASSWORD=<contraseña_del_admin>
WP_ADMIN_EMAIL=<correo_del_admin>
WP_USER=aitorres_wd
WP_USER_PASSWORD=<contraseña_del_suscriptor>
WP_USER_EMAIL=<correo_del_suscriptor>

FTP_USER=ftpuser
FTP_PASSWORD=<contraseña_ftp>
FTP_PASV_ADDRESS=127.0.0.1
BACKUP_RETENTION_DAYS=7
```

`FTP_PASV_ADDRESS` y `BACKUP_RETENTION_DAYS` son opcionales (esos son sus valores por defecto). Compose lee el archivo solo porque está junto al `docker-compose.yml`.

### Configurar el dominio

El dominio `aitorres.42.fr` tiene que apuntar a la máquina que sirve el sitio:

```bash
echo "127.0.0.1 aitorres.42.fr" | sudo tee -a /etc/hosts
```

### Construir y arrancar

Desde la raíz del repositorio:

```bash
make
```

Construye las ocho imágenes, crea la red y los volúmenes, y arranca los ocho servicios (los tres obligatorios y los cinco del bonus). Compruébalos con:

```bash
make ps
```

### WordPress ya instalado

No hay instalador que rellenar. En el primer arranque, `init-wordpress.sh` descarga WordPress, genera `wp-config.php`, espera a MariaDB e instala el sitio con `wp-cli`: crea el administrador `nimda_wp` y el suscriptor `aitorres_wd` con los valores de `srcs/.env`. Abre `https://aitorres.42.fr` y el sitio aparece ya montado; el panel está en `https://aitorres.42.fr/wp-admin`.

La instalación está protegida con `wp core is-installed`, así que reiniciar la máquina o recrear los contenedores no la repite. Solo se ejecuta otra vez si el volumen `wordpress_data` está vacío, por ejemplo tras `make reset`.

En cada arranque, el script sincroniza `wp-config.php` con las variables de entorno (`DB_NAME`, `DB_USER`, `DB_PASSWORD`, `DB_HOST`). Así un cambio en el `.env` o en el `docker-compose.yml` llega al archivo de configuración con un `make re`, sin editarlo a mano.

### Comandos del Makefile

| Comando | Qué hace |
|---|---|
| `make` / `make up` | Construye y arranca todo |
| `make build` | Solo construye las imágenes |
| `make down` | Para y elimina contenedores y red. **Conserva los datos** |
| `make re` | `down` + reconstruir y arrancar. Conserva los datos |
| `make ps` | Estado de los contenedores |
| `make logs` | Logs en directo |
| `make reset` | Borra los volúmenes de MariaDB y WordPress, pero conserva `backup_data` |
| `make help` | Lista de comandos |

Los targets del bonus están en la [sección 7](#7-bonus).

---

## 5. Los servicios por dentro

### MariaDB

**Dockerfile.** Parte de `debian:bookworm`, instala `mariadb-server` sin paquetes recomendados y limpia la caché de apt. Después **vacía `/var/lib/mysql`**: Debian lo preinicializa al instalar y, si se dejara, el script creería que ya hay datos y se saltaría la inicialización.

**`60-override.cnf`.** Debian trae `bind-address = 127.0.0.1`, que solo aceptaría conexiones desde dentro del propio contenedor. Este archivo pone `0.0.0.0` para que WordPress pueda conectar desde la red Docker, y `skip-name-resolve` para no hacer DNS en cada conexión. Se llama `60-` porque MariaDB lee los archivos en orden alfabético y gana el último: así se carga después del `50-server.cnf` de Debian y lo sobrescribe. Escuchar en `0.0.0.0` no lo expone al exterior porque Compose no publica el 3306.

**`init-mariadb.sh`** (es el `ENTRYPOINT`):

1. Comprueba que están las cuatro variables `MYSQL_*`; si falta alguna, el contenedor se para diciendo cuál.
2. Si el volumen está vacío (primer arranque): inicializa la base de datos, arranca un servidor temporal sin red, crea la base de datos y el usuario con sus permisos, y apaga el temporal.
3. Termina con `exec mysqld`, que queda como PID 1.

La inicialización solo ocurre la primera vez. Por eso cambiar las contraseñas del `.env` después no afecta a una base de datos ya creada: hay que hacer `make reset`.

### WordPress + PHP-FPM

**Dockerfile.** Instala PHP-FPM y las extensiones que WordPress necesita (`php-mysql`, `php-curl`, `php-gd`, `php-mbstring`, `php-xml`, `php-zip`), más `curl` para descargar WordPress. No lleva NGINX.

**`www.conf`.** Configura el pool de PHP-FPM: los workers corren como `www-data`, escuchan por TCP en `0.0.0.0:9000` y usan `pm = dynamic` con sus cuatro límites (con ese modo son obligatorios). Ojo con los comentarios: en los archivos de PHP solo comenta `;`; un `#` rompe el arranque.

**`init-wordpress.sh`** (es el `ENTRYPOINT`):

1. Comprueba las variables `MYSQL_*` y `WP_*`.
2. Si no hay WordPress en el volumen, lo descarga y lo extrae.
3. Si no existe `wp-config.php`, lo genera con las credenciales de las variables; si existe, sincroniza las cuatro `DB_*` con `sed`.
4. Espera a MariaDB con un máximo de 30 intentos.
5. Instala el sitio con `wp-cli` si no está instalado, y crea el suscriptor si no existe.
6. Ajusta permisos para `www-data`.
7. Termina con `exec php-fpm8.2 -F`, que queda como PID 1.

### NGINX

**Dockerfile.** Instala NGINX y OpenSSL, y genera durante el build un certificado autofirmado para `aitorres.42.fr` (clave sin contraseña, para que NGINX arranque solo, válido un año). Borra el sitio por defecto de Debian para que nada escuche en el puerto 80, y arranca con `daemon off;` para quedarse en primer plano.

**`inception.conf`.** Escucha solo en el 443 con TLS 1.2 y 1.3. Sirve los archivos del sitio desde el volumen de WordPress (montado en solo lectura) y manda los `.php` a `wordpress:9000`. El `try_files` hace que cualquier ruta que no sea un archivo real se la pase a `index.php`, que es lo que hace funcionar los enlaces permanentes de WordPress.

El certificado es autofirmado, así que el navegador avisará de que no se fía. Es lo esperado en un entorno de pruebas: la conexión va cifrada igualmente.

---

## 6. Docker Compose y Makefile

### `docker-compose.yml`

Cada servicio se define con:

- `build:` la carpeta de su Dockerfile e `image:` su nombre y etiqueta.
- `restart: always`.
- `environment:` con variables sacadas del `.env` (con `${VAR:?mensaje}`, que aborta si falta alguna).
- `volumes:` y `networks:`.
- `depends_on:` para el orden de arranque: MariaDB, luego WordPress, luego NGINX. Ojo, solo ordena el arranque, no espera a que el servicio esté listo; de esperar se encargan los scripts.

Entre los servicios obligatorios, solo NGINX publica un puerto (`443:443`). Los servicios del bonus también publican los puertos documentados. Compose añade el nombre del proyecto (`srcs`) como prefijo, así que los recursos aparecen en Docker como `srcs_inception_net`, `srcs_mariadb_data`, `srcs_wordpress_data`, etc.

Las credenciales viajan así: Compose lee `srcs/.env`, sustituye cada `${VARIABLE}` y se la pasa al contenedor como variable de entorno; el script la lee y la usa. Los Dockerfiles nunca ven el `.env`, por eso no hay contraseñas dentro de las imágenes.

### `Makefile`

Todo se ejecuta desde la raíz y envuelve a `docker compose -p srcs -f srcs/docker-compose.yml`. No hay `clean`/`fclean`: el destructivo se llama `reset` para que quede claro que borra datos.

---

## 7. Bonus

Cinco servicios extra, cada uno con su Dockerfile y su contenedor. No tocan ninguna imagen del obligatorio y publican los puertos extra que el proyecto permite en el bonus.

| Servicio | Imagen | Para qué | Puerto en el host |
|---|---|---|---|
| `static` | `static:1.0` | Web estática en HTML | 8080 |
| `ftp` | `ftp:1.0` | Servidor FTP sobre el volumen de WordPress | 21 y 21000-21010 |
| `adminer` | `adminer:1.0` | Cliente web de MariaDB | 8081 |
| `backup` | `backup:1.0` | Copias automáticas de la base de datos | ninguno |
| `redis` | `redis:1.0` | Caché de objetos de WordPress | ninguno |

### Targets del bonus

| Comando | Qué hace |
|---|---|
| `make static_on` / `make static_off` | Arranca o para el sitio estático |
| `make ftp_on` / `make ftp_off` | Arranca o para el FTP |
| `make ftp_env FILE=<ruta>` | Sube un archivo al volumen de WordPress |
| `make ftp_down FILE=<nombre>` | Baja un archivo del volumen a la máquina |
| `make ftp_ls` | Lista la raíz del volumen por FTP |
| `make ftp_dele FILE=<nombre>` | Borra un archivo del volumen |
| `make adminer_on` / `make adminer_off` | Arranca o para Adminer |
| `make backup_on` / `make backup_off` | Arranca o para el servicio de copias |
| `make backup_now` | Lanza una copia inmediata |
| `make backup_ls` | Lista las copias guardadas |
| `make backup_restore FILE=<nombre>.sql.gz` | Restaura una copia |
| `make backup_clean` | Borra todas las copias sin quitar el volumen |

### Sitio estático

Una web estática (un `index.html`) servida por NGINX en un contenedor aparte. No lleva PHP, ni WordPress, ni base de datos, ni TLS, ni volúmenes: NGINX devuelve siempre el mismo archivo. Escucha en el 80 del contenedor y Compose lo publica en el 8080.

```bash
curl -I http://127.0.0.1:8080
```

Para cambiar el puerto (por ejemplo al 4444), edita el `ports:` del servicio `static` a `"4444:80"` y haz `make re`.

### FTP

Un servidor `vsftpd` cuya raíz **es** la raíz de WordPress: lo que subes por FTP aparece en el sitio, y lo que hay en el sitio lo puedes bajar. Monta `wordpress_data` en lectura y escritura.

- Sin acceso anónimo; usuario enjaulado en su carpeta.
- El FTP usa dos conexiones: control por el 21 y datos por otro puerto. En modo pasivo el servidor abre un puerto alto y se lo dice al cliente, por eso se publica el rango 21000-21010. La dirección que anuncia es `pasv_address` (por defecto `127.0.0.1`, se cambia con `FTP_PASV_ADDRESS` sin reconstruir la imagen).
- Los archivos subidos quedan como `ftpuser` con permisos `644`: WordPress puede leerlos pero no reescribirlos. Los archivos de WordPress (`www-data`) no los puede borrar: el `DELE` responde `550`, que es lo correcto.
- `docker compose logs ftp` sale vacío aunque funcione (vsftpd usa syslog); la prueba real es conectarse.

El detalle completo y las pruebas están en la [sección 8](#8-pruebas-de-transferencia-ftp).

### Adminer

Cliente de base de datos en el navegador (alternativa ligera a phpMyAdmin): Apache + PHP + el paquete Debian `adminer`, en `http://127.0.0.1:8081`. No guarda nada ni monta volúmenes; es solo un cliente de MariaDB, así que si borras el contenedor no se pierde nada.

Para entrar:

| Campo | Valor |
|---|---|
| Sistema | MySQL |
| Servidor | `mariadb` (no `localhost`: sería el propio contenedor de Adminer) |
| Usuario / contraseña / base de datos | Los `MYSQL_*` del `.env` |

El Dockerfile borra el `index.html` de bienvenida de Debian, porque Apache lo sirve antes que `index.php` y tapaba a Adminer.

### Backup

Un contenedor con `cron` y `mariadb-client` que hace un volcado de la base de datos cada día a las 03:00 y lo guarda comprimido (`.sql.gz`) en su **propio volumen**, `backup_data`.

¿Por qué un volumen aparte? Mantiene las copias independientes de los datos de la base de datos. `make reset` elimina los volúmenes de MariaDB y WordPress, pero conserva deliberadamente `backup_data`, así que las copias se pueden usar para restaurar el sitio. Las copias más antiguas que `BACKUP_RETENTION_DAYS` días (7 por defecto) se borran automáticamente.

Detalle técnico: `cron` no hereda las variables de entorno del contenedor, así que el `entrypoint.sh` escribe las credenciales en `/etc/backup.env` (permisos `0600`) y lo carga la tarea programada.

Restaurar borra y recrea las tablas del volcado, no fusiona datos.

### Redis

Caché de objetos de WordPress en su propio contenedor. WordPress guarda en Redis las consultas y las opciones que repite, y las sirve desde memoria en vez de volver a preguntar a MariaDB.

#### Cómo está construido

| Archivo | Qué hace |
|---|---|
| `srcs/requirements/redis/Dockerfile` | Imagen `redis:1.0` sobre `debian:bookworm` con `redis-server`. No publica puertos ni monta volúmenes |
| `srcs/requirements/redis/conf/redis.conf` | Límite de memoria y política de expulsión `allkeys-lru`: cuando se llena, Redis descarta lo que lleva más tiempo sin usarse |
| Servicio `redis` en `docker-compose.yml` | `restart: always`, red `inception_net`, sin `ports`, sin volumen y sin `depends_on` |
| `php-redis` en el Dockerfile de `wordpress` | Extensión de PHP que habla con Redis (el cliente PhpRedis) |
| `init-wordpress.sh` | Escribe `WP_REDIS_HOST` y `WP_REDIS_PORT` en `wp-config.php`, instala y activa el plugin `redis-cache` y ejecuta `wp redis enable` |

#### Por qué no publica el 6379

Solo lo usa WordPress, y WordPress está en la misma red Docker. Publicarlo lo expondría al host sin necesidad. Se alcanza por nombre de servicio: `redis:6379`.

#### Por qué no tiene volumen

La caché es desechable: si se pierde, WordPress la reconstruye con la siguiente visita. Los datos de verdad siguen en `mariadb_data`.

#### El contenedor y el plugin son dos piezas

El bonus pide un servicio adicional en su propio contenedor, y eso es el servicio `redis`. El plugin `redis-cache` es el cliente que lo usa desde dentro de WordPress: sin el contenedor no habría a quién conectarse, y sin el plugin WordPress no cachearía nada. Las dos piezas están.

#### Comprobar que funciona

```bash
make redis_status
```

Debe responder `Status: Connected`, `Client: PhpRedis` y `Ping: 1`.

La prueba de que cachea de verdad es vaciar y ver que se repuebla sola:

```bash
make redis_demo
```

Imprime las claves que hay, vacía la caché, enseña el `0`, pide la web y vuelve a contar. Un `40 → 0 → 40` significa que WordPress ha regenerado la caché con una sola visita.

#### Comandos `make`

| Comando | Qué hace |
|---|---|
| `make redis_on` | Arranca el contenedor de Redis |
| `make redis_off` | Lo para. WordPress sigue sirviendo la web, solo sin caché |
| `make redis_ls` | Cuántas claves hay y una lista de ellas (llevan prefijo `wp:`) |
| `make redis_clean` | Vacía la caché con `flushall` |
| `make redis_status` | Estado del plugin dentro de WordPress |
| `make redis_demo` | Vacía, pide la web y muestra la caché repoblada |

`REDIS_URL` (por defecto `https://aitorres.42.fr`) es la URL que pide `redis_demo` y se puede cambiar sin tocar el Makefile: `make redis_demo REDIS_URL=https://otro.dominio`.

---

## 8. Pruebas de transferencia FTP

El bonus añade un servidor FTP en su propio contenedor para subir y bajar archivos del volumen de WordPress sin entrar en el contenedor. Es el único servicio del bonus que escribe en `wordpress_data` desde fuera de WordPress.

### Qué hace y por qué

La raíz del FTP **es** la raíz de WordPress: lo que subes aparece en el sitio y lo que hay en el sitio lo puedes bajar. No hay una carpeta aparte que luego haya que copiar a mano.

### Cómo está construido

| Archivo | Qué hace |
|---|---|
| `srcs/requirements/ftp/Dockerfile` | Imagen `ftp:1.0` sobre Debian bookworm con `vsftpd`. Crea `/var/run/vsftpd/empty` (directorio vacío que vsftpd exige para el chroot) y copia la configuración y el script de arranque. No contiene contraseñas |
| `srcs/requirements/ftp/conf/vsftpd.conf` | Sin acceso anónimo, usuarios locales, escritura activada, usuario enjaulado en su home y modo pasivo en el rango 21000-21010 |
| `srcs/requirements/ftp/conf/entrypoint.sh` | Comprueba las credenciales, crea el usuario si no existe, le pone la contraseña, lo mete en el grupo `www-data`, ajusta permisos del volumen, aplica la dirección pasiva y lanza `vsftpd` como proceso principal |
| Servicio `ftp` en `docker-compose.yml` | Construye la imagen, publica los puertos, monta `wordpress_data` en lectura y escritura, depende de `wordpress` y usa `restart: always` |

### Puertos y modo pasivo

El FTP usa dos conexiones: una de control y otra de datos. En modo pasivo el servidor abre un puerto alto y le dice al cliente a cuál conectarse, así que ese rango también se publica:

| Puerto | Para qué |
|---|---|
| `21` | Canal de control |
| `21000-21010` | Canal de datos en modo pasivo |

El servidor anuncia una IP en esa respuesta. Si el cliente no la alcanza, la conexión de control funciona pero la transferencia se queda colgada. Por eso `vsftpd.conf` lleva `pasv_address=127.0.0.1` por defecto, y `entrypoint.sh` lo reescribe al arrancar si existe `FTP_PASV_ADDRESS`. Así la misma imagen sirve en local y desde otra máquina sin reconstruir nada.

### Credenciales

Viven en `srcs/.env`, junto al compose:

| Variable | Descripción |
|---|---|
| `FTP_USER` | Nombre del usuario FTP. Obligatoria |
| `FTP_PASSWORD` | Su contraseña. Obligatoria |
| `FTP_PASV_ADDRESS` | Dirección que el servidor anuncia para el canal de datos. Opcional (por defecto `127.0.0.1`) |

Si faltan las dos obligatorias, el contenedor no arranca y el entrypoint lo dice con un mensaje claro. Las contraseñas no aparecen en el Dockerfile, ni en el compose, ni en la imagen.

### Dónde llegan los archivos y con qué permisos

El contenedor monta `wordpress_data` en `/var/www/wordpress`, que es también el home y la jaula del usuario FTP. Un archivo subido acaba en la raíz del volumen, justo donde NGINX busca los archivos del sitio. Por eso un `granjero.txt` subido por FTP se abre en `https://aitorres.42.fr/granjero.txt`: NGINX lo sirve como estático gracias al `try_files $uri` de `inception.conf`.

| Archivos | Dueño | Permisos |
|---|---|---|
| Los que ya estaban en el volumen (WordPress) | `www-data:www-data` (uid 33) | `775` |
| Los que sube el FTP | `ftpuser:ftpuser` (uid 1000) | `644` (por `local_umask=022`) |

WordPress puede leer los archivos subidos por FTP, pero no reescribirlos. Y el usuario FTP **no** puede borrar los archivos de WordPress: el `DELE` responde `550 Delete operation failed`, que es el comportamiento correcto.

### Arranque y comprobación

Desde la raíz del repositorio:

```bash
docker compose -f srcs/docker-compose.yml up -d ftp
docker compose -f srcs/docker-compose.yml ps
```

El contenedor `srcs-ftp-1` debe aparecer en `Up` con el 21 y el rango 21000-21010 publicados.

`docker compose logs ftp` sale vacío aunque todo funcione: vsftpd registra por syslog y el contenedor no lleva demonio syslog. La prueba real es conectarse, no mirar los logs.

### El puerto en los comandos

Los targets del Makefile llevan `FTP_PORT ?= 21`, así que por defecto hablan con el 21 y no hay que tocar nada. Para probar otro puerto se pasa en la misma línea y ese valor manda solo en esa ejecución:

```bash
make ftp_ls FTP_PORT=2121
```

Sin la variable, el target vuelve al 21. Eso permite demostrar un cambio de puerto sin editar el Makefile.

### Comandos `make` del FTP

Todos se lanzan desde la raíz del repositorio, dentro de la VM.

| Comando | Qué hace |
|---|---|
| `make ftp_env FILE=<ruta>` | **Sube** un archivo de la VM al volumen de WordPress |
| `make ftp_down FILE=<nombre>` | **Baja** un archivo del volumen de WordPress a la VM |
| `make ftp_ls` | Lista la raíz del volumen |
| `make ftp_dele FILE=<nombre>` | Borra un archivo del volumen (solo los de `ftpuser`) |

En `ftp_env`, `FILE` lleva la ruta local del archivo y el nombre en el volumen sale solo (la receta se queda con `notdir`). En `ftp_down`, `FILE` es el nombre del archivo en el volumen, y se guarda en el directorio desde el que lanzas `make`.

### Prueba 1: subir un archivo de la VM a WordPress

**1. Crea el archivo en la VM:**

```bash
printf 'granjero busca esposa\n' > ~/granjero.txt
ls -l ~/granjero.txt && cat ~/granjero.txt
```

Debe mostrar 22 bytes y el texto `granjero busca esposa`.

**2. Súbelo al volumen:**

```bash
cd ~/Inception
make ftp_env FILE=~/granjero.txt
```

Termina con `226 Transfer complete`.

**3. Comprueba que está dentro:**

```bash
make ftp_ls
docker compose -f srcs/docker-compose.yml exec ftp ls -l /var/www/wordpress/granjero.txt
docker compose -f srcs/docker-compose.yml exec wordpress ls -l /var/www/wordpress/granjero.txt
curl -ks https://aitorres.42.fr/granjero.txt
```

| Comando | Qué demuestra |
|---|---|
| `make ftp_ls` | `granjero.txt` aparece en la raíz del volumen, con uid 1000 |
| `exec ftp ls ...` | Lo ve el contenedor FTP, con su dueño y permisos |
| `exec wordpress ls ...` | Lo ve el contenedor de WordPress: es el mismo volumen |
| `curl -ks ...` | NGINX lo sirve por HTTPS (`-k` acepta el certificado autofirmado) |

También puedes abrir `https://aitorres.42.fr/granjero.txt` en el navegador de la VM. Que aparezca en la web prueba que el archivo está en el volumen y no en una carpeta suelta del contenedor.

### Prueba 2: bajar un archivo de WordPress a la VM

**1. Bájalo del volumen:**

```bash
cd ~/Inception
make ftp_down FILE=wp-cron.php
```

Termina con `226 Transfer complete` y 5617 bytes al 100 %. El archivo cae en el directorio actual, es decir, en `~/Inception`, dentro del repo.

**2. Compruébalo:**

```bash
ls -l wp-cron.php
```

**3. Certifica que no se corrompió.** Un hash es una huella del contenido: si dos copias dan el mismo valor, son idénticas byte a byte.

```bash
sha256sum wp-cron.php
docker compose -f srcs/docker-compose.yml exec ftp sha256sum /var/www/wordpress/wp-cron.php
```

Las dos líneas deben mostrar el **mismo hash**.

### Limpiar al terminar

```bash
make ftp_dele FILE=granjero.txt
rm -f ~/Inception/wp-cron.php ~/granjero.txt
docker compose -f srcs/docker-compose.yml exec ftp ls -l /var/www/wordpress/granjero.txt
```

El último comando debe responder `No such file or directory`. Borrar `wp-cron.php` del repo evita ensuciar `git status`.

### Alternativa sin `make`: con `curl`

Es lo que ejecutan los targets de `make` por debajo. Sustituye `<FTP_PASSWORD>` por el valor de `FTP_PASSWORD` de `srcs/.env`.

| Acción | Comando |
|---|---|
| Subir | `curl -v --user ftpuser:<FTP_PASSWORD> -T ~/granjero.txt ftp://127.0.0.1/granjero.txt` |
| Bajar | `curl -v --user ftpuser:<FTP_PASSWORD> ftp://127.0.0.1/wp-login.php -o ~/wp-login.php` |
| Listar | `curl -s --user ftpuser:<FTP_PASSWORD> ftp://127.0.0.1/` |
| Borrar | `curl -v --user ftpuser:<FTP_PASSWORD> ftp://127.0.0.1/ -Q 'DELE granjero.txt'` |

Si prefieres un cliente gráfico, FileZilla (u otro) sirve igual: host `127.0.0.1`, puerto `21`, usuario y contraseña del `.env`, y modo pasivo.

### Conectar desde otra máquina

Para llegar al FTP desde fuera de la VM hay que definir `FTP_PASV_ADDRESS` con la IP de la VM en `srcs/.env` y recrear el contenedor (`make re`). Con eso el servidor anuncia una dirección que el cliente sí alcanza. Si hay NAT de por medio, además hay que reenviar el puerto 21 y el rango 21000-21010.

---

## 9. Problemas que me encontré

| Síntoma | Causa | Solución |
|---|---|---|
| `tar: /var/www: Cannot open` | Ningún paquete crea ese directorio | `mkdir -p /var/www` antes de extraer |
| `unexpected END_OF_LINE` en `www.conf` | Comentarios con `#` en un archivo de PHP | Usar `;` (en MariaDB sí vale `#`) |
| `Access denied for user 'wpuser'` | La contraseña enviada no es la guardada: el `.env` solo se aplica en el primer arranque | Revisar el `.env` o hacer `make reset` |
| MariaDB se saltaba la inicialización | Debian preinicializa `/var/lib/mysql` al instalar | Vaciarlo en el Dockerfile |
| Fallaba al arrancar por segunda vez | La inicialización se repetía | Meterla dentro del `if` del volumen vacío |
| Error 500 en WordPress | Faltaba cargar `wp-settings.php` al final de `wp-config.php` | Añadir `ABSPATH` y el `require_once` |
| Contenedores en `Exited (255)` tras apagar | La VM se apagó con ellos en marcha | `restart: always` |
| Un cambio no se aplica | La imagen es una foto del momento del build | Editar y `make re` |
| Adminer muestra la página de Debian | `index.html` se sirve antes que `index.php` | Borrarlo en el Dockerfile |
| FTP conecta pero se cuelga al transferir | El cliente no alcanza la IP pasiva anunciada | Ajustar `FTP_PASV_ADDRESS` |
| `Unable to locate placement anchor` al arrancar WordPress | `wp config set` busca el comentario estándar de WordPress y el `wp-config.php` generado por el script no lo tiene | Indicar el ancla a mano: `--anchor="require_once ABSPATH" --placement=before` |

---

## 10. Recursos y uso de IA

### Documentación

- [Docker](https://docs.docker.com/) y [referencia del Dockerfile](https://docs.docker.com/reference/dockerfile/)
- [Buenas prácticas de Dockerfile](https://docs.docker.com/build/building/best-practices/)
- [Docker Compose](https://docs.docker.com/compose/)
- [Debian](https://www.debian.org/doc/)
- [NGINX](https://nginx.org/en/docs/)
- [MariaDB](https://mariadb.com/kb/en/documentation/)
- [PHP-FPM](https://www.php.net/manual/es/install.fpm.configuration.php)
- [WordPress](https://developer.wordpress.org/)
- [OpenSSL](https://docs.openssl.org/)
- [vsftpd](https://security.appspot.com/vsftpd.html)
- [Redis](https://redis.io/docs/latest/)

### Uso de IA

Usé un asistente de IA para entender conceptos de Docker, revisar los Dockerfiles y scripts contra el enunciado, depurar errores (comentarios en PHP-FPM, modo pasivo del FTP, reinicio de contenedores) y ordenar esta documentación. Todo el código lo escribí, lo probé y lo entendí yo en la VM antes de incluirlo.
