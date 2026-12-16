*This project has been created as part of the 42 curriculum by aitorres.*

<div align="center">

```
██╗███╗   ██╗ ██████╗███████╗██████╗ ████████╗██╗ ██████╗ ███╗   ██╗
██║████╗  ██║██╔════╝██╔════╝██╔══██╗╚══██╔══╝██║██╔═══██╗████╗  ██║
██║██╔██╗ ██║██║     █████╗  ██████╔╝   ██║   ██║██║   ██║██╔██╗ ██║
██║██║╚██╗██║██║     ██╔══╝  ██╔═══╝    ██║   ██║██║   ██║██║╚██╗██║
██║██║ ╚████║╚██████╗███████╗██║        ██║   ██║╚██████╔╝██║ ╚████║
╚═╝╚═╝  ╚═══╝ ╚═════╝╚══════╝╚═╝        ╚═╝   ╚═╝ ╚═════╝ ╚═╝  ╚═══╝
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
8. [Problemas que nos encontramos](#8-problemas-que-nos-encontramos)
9. [Recursos y uso de IA](#9-recursos-y-uso-de-ia)

Documentación adicional: [`USER_DOC.md`](USER_DOC.md) (para quien usa el sitio) y [`DEV_DOC.md`](DEV_DOC.md) (para quien lo mantiene).

---

## 1. Descripción

Inception monta una infraestructura web pequeña con **Docker Compose** dentro de una **máquina virtual Debian**. Cada servicio va en su propio contenedor y cada imagen se construye con un Dockerfile escrito por mí: no se descarga ninguna imagen ya hecha de NGINX, WordPress o MariaDB, solo la base `debian:bookworm`.

El resultado es un WordPress funcionando en `https://aitorres.42.fr`, con su base de datos, su panel de administración y sus datos intactos aunque se borren los contenedores.

### Qué hay montado

| Servicio | Imagen | Qué hace | Puerto en el host |
|---|---|---|---|
| `nginx` | `nginx:1.0` | Único punto de entrada. HTTPS con TLS 1.2 y 1.3 | **443** |
| `wordpress` | `wordpress:1.0` | WordPress ejecutado por PHP-FPM (sin NGINX dentro) | ninguno |
| `mariadb` | `mariadb:1.0` | Base de datos de WordPress | ninguno |

Y alrededor:

- Una red Docker propia, `inception_net`.
- Dos volúmenes nombrados: `mariadb_data` (la base de datos) y `wordpress_data` (los archivos del sitio). Sus datos quedan en `/home/aitorres/data`.
- Dos usuarios en WordPress: administrador `nimda_wp` (el nombre no puede contener "admin") y un usuario normal `aitorres_wd`.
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
├── USER_DOC.md
├── DEV_DOC.md
└── srcs/
    ├── .env                      (local, no está en Git)
    ├── docker-compose.yml
    └── requirements/
        ├── mariadb/    Dockerfile · conf/60-override.cnf · tools/init-mariadb.sh
        ├── wordpress/  Dockerfile · conf/www.conf · tools/init-wordpress.sh
        ├── nginx/      Dockerfile · conf/inception.conf
        └── bonus/      static · ftp · adminer · backup
```

---

## 2. Arquitectura

```
                    Navegador
                        │  HTTPS :443
                        ▼
┌─────────────────── VM Debian ────────────────────────────┐
│  ┌────────────── red inception_net ──────────────────┐   │
│  │                                                   │   │
│  │   nginx ──── FastCGI :9000 ────► wordpress        │   │
│  │     │                               │             │   │
│  │     │ (solo lectura)                │ :3306       │   │
│  │     ▼                               ▼             │   │
│  │  wordpress_data ◄──────────────  mariadb          │   │
│  │                                     │             │   │
│  │                                mariadb_data       │   │
│  └───────────────────────────────────────────────────┘   │
│  data-root de Docker: /home/aitorres/data/docker         │
└──────────────────────────────────────────────────────────┘
```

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

El archivo `srcs/.env` no está en Git. Créalo con tus propios valores:

```env
MYSQL_ROOT_PASSWORD=<contraseña_de_root>
MYSQL_DATABASE=wordpress
MYSQL_USER=wpuser
MYSQL_PASSWORD=<contraseña_del_usuario>
```

Compose lo lee solo porque está junto al `docker-compose.yml`. Si falta una variable, se para con un mensaje claro.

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

Construye las tres imágenes, crea la red y los volúmenes y arranca todo. Comprueba que los tres contenedores están en `Up`:

```bash
make ps
```

### Instalar WordPress (solo la primera vez)

Abre `https://aitorres.42.fr` (acepta el aviso del certificado autofirmado) y sigue el instalador:

1. Idioma y título del sitio.
2. Crea el administrador `nimda_wp`.
3. En *Usuarios → Añadir nuevo*, crea `aitorres_wd` con perfil Suscriptor.

El panel de administración está en `https://aitorres.42.fr/wp-admin`.

### Comandos del Makefile

| Comando | Qué hace |
|---|---|
| `make` / `make up` | Construye y arranca todo |
| `make build` | Solo construye las imágenes |
| `make down` | Para y elimina contenedores y red. **Conserva los datos** |
| `make re` | `down` + reconstruir y arrancar. Conserva los datos |
| `make ps` | Estado de los contenedores |
| `make logs` | Logs en directo |
| `make reset` | Como `down` pero **borra también los volúmenes**: se pierde la BD y los archivos de WordPress |
| `make help` | Lista de comandos |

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

1. Comprueba las variables `DB_*`.
2. Si no hay WordPress en el volumen, lo descarga y lo extrae.
3. Si no existe `wp-config.php`, lo genera con las credenciales de las variables.
4. Ajusta permisos para `www-data`.
5. Espera a MariaDB con un máximo de 30 intentos.
6. Termina con `exec php-fpm8.2 -F`, que queda como PID 1.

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

Solo NGINX tiene `ports: "443:443"`. Compose añade el nombre de proyecto (`srcs`) como prefijo, así que los recursos aparecen en Docker como `srcs_inception_net`, `srcs_mariadb_data`, `srcs_wordpress_data`, etc.

Las credenciales viajan así: Compose lee `srcs/.env`, sustituye cada `${VARIABLE}` y se la pasa al contenedor como variable de entorno; el script la lee y la usa. Los Dockerfiles nunca ven el `.env`, por eso no hay contraseñas dentro de las imágenes.

### `Makefile`

Todo se ejecuta desde la raíz y envuelve a `docker compose -f srcs/docker-compose.yml`. No hay `clean`/`fclean`: el destructivo se llama `reset` para que quede claro que borra datos.

---

## 7. Bonus

Cuatro servicios extra, cada uno con su Dockerfile y su contenedor. No tocan ninguna imagen del obligatorio y publican los puertos extra que el proyecto permite en el bonus.

| Servicio | Imagen | Para qué | Puerto en el host |
|---|---|---|---|
| `static` | `static:1.0` | Web estática en HTML | 8080 |
| `ftp` | `ftp:1.0` | Servidor FTP sobre el volumen de WordPress | 21 y 21000-21010 |
| `adminer` | `adminer:1.0` | Cliente web de MariaDB | 8081 |
| `backup` | `backup:1.0` | Copias automáticas de la base de datos | ninguno |

### Variables extra del `.env`

```env
FTP_USER=ftpuser
FTP_PASSWORD=<contraseña_ftp>
FTP_PASV_ADDRESS=127.0.0.1
BACKUP_RETENTION_DAYS=7
```

`FTP_PASV_ADDRESS` y `BACKUP_RETENTION_DAYS` son opcionales (esos son sus valores por defecto).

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

**Subir y bajar archivos** (desde la raíz del repo, en la máquina donde corre Docker):

| | Con `make` | Sin `make` |
|---|---|---|
| Subir | `make ftp_env FILE=~/granjero.txt` | `curl -v --user ftpuser:<FTP_PASSWORD> -T ~/granjero.txt ftp://127.0.0.1/granjero.txt` |
| Bajar | `make ftp_down FILE=wp-cron.php` | `curl -v --user ftpuser:<FTP_PASSWORD> ftp://127.0.0.1/wp-cron.php -o ~/wp-cron.php` |
| Listar | `make ftp_ls` | `curl -s --user ftpuser:<FTP_PASSWORD> ftp://127.0.0.1/` |
| Borrar | `make ftp_dele FILE=granjero.txt` | `curl -v --user ftpuser:<FTP_PASSWORD> ftp://127.0.0.1/ -Q 'DELE granjero.txt'` |

`ftp_down` guarda el archivo en el directorio desde el que lanzas `make`.

**Comprobar que un archivo subido está en el sitio:**

```bash
docker compose -f srcs/docker-compose.yml exec ftp ls -l /var/www/wordpress/granjero.txt
curl -ks https://aitorres.42.fr/granjero.txt
```

Si aparece por HTTPS es que está en el volumen y NGINX lo sirve como estático.

### Adminer

Cliente de base de datos en el navegador (alternativa ligera a phpMyAdmin): Apache + PHP + el paquete Debian `adminer`, en `http://127.0.0.1:8081`. No guarda nada ni monta volúmenes; es solo un cliente de MariaDB, así que si borras el contenedor no se pierde nada.

Para entrar:

| Campo | Valor |
|---|---|
| Sistema | MySQL |
| Servidor | `mariadb` (no `localhost`: sería el propio contenedor de Adminer) |
| Usuario / contraseña / base de datos | Los `MYSQL_*` del `.env` |

El Dockerfile borra el `index.html` de bienvenida de Debian, porque Apache lo sirve antes que `index.php` y tapaba a Adminer.

```bash
make adminer_on
make adminer_off
```

### Backup

Un contenedor con `cron` y `mariadb-client` que hace un volcado de la base de datos cada día a las 03:00 y lo guarda comprimido (`.sql.gz`) en su **propio volumen**, `backup_data`.

¿Por qué un volumen aparte? Porque `make reset` borra los volúmenes del proyecto: si las copias estuvieran dentro del volumen de MariaDB, desaparecerían con él. Así sobreviven y sirven para restaurar. Las copias más antiguas de `BACKUP_RETENTION_DAYS` días (7 por defecto) se borran solas.

Detalle técnico: `cron` no hereda las variables de entorno del contenedor, así que el `entrypoint.sh` escribe las credenciales en `/etc/backup.env` (permisos `0600`) y lo carga la tarea programada.

```bash
make backup_on
make backup_now
make backup_ls
make backup_restore FILE=<nombre>.sql.gz
make backup_off
```

Restaurar borra y recrea las tablas del volcado, no fusiona datos.

---

## 8. Problemas que nos encontramos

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

---

## 9. Recursos y uso de IA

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

### Uso de IA

Usé un asistente de IA para entender conceptos de Docker, revisar los Dockerfiles y scripts contra el enunciado, depurar errores (comentarios en PHP-FPM, modo pasivo del FTP, reinicio de contenedores) y ordenar esta documentación. Todo el código lo escribí, lo probé y lo entendí yo en la VM antes de incluirlo.


<br><br><br><br><br><br><br><br><br><br><br>



# FTP (bonus)

El bonus añade un servidor FTP en su propio contenedor para poder subir y bajar
archivos del volumen de WordPress sin entrar en la máquina. Es el quinto
servicio del proyecto y el único que escribe en `wordpress_data` desde fuera de
WordPress.

#### Qué hace y por qué

El FTP es la vía cómoda para mover archivos a mano: subir una imagen, dejar un
`.txt`, bajar una copia de un archivo del sitio. La clave está en que la raíz del
FTP **es** la raíz de WordPress, así que lo que subes aparece en el sitio y lo
que hay en el sitio lo puedes bajar. No hay una carpeta aparte que luego haya que
copiar a mano.

#### Cómo está construido

- `srcs/requirements/ftp/Dockerfile`: imagen `ftp:1.0` sobre Debian Bookworm con
  `vsftpd` instalado. Crea `/var/run/vsftpd/empty`, el directorio vacío que
  vsftpd exige para el chroot, y copia la configuración y el script de arranque.
  No contiene contraseñas.
- `srcs/requirements/ftp/conf/vsftpd.conf`: configuración del servidor. Sin
  acceso anónimo, con usuarios locales, escritura activada, usuario enjaulado en
  su home y modo pasivo en el rango 21000–21010.
- `srcs/requirements/ftp/conf/entrypoint.sh`: se ejecuta al arrancar. Comprueba
  las credenciales, crea el usuario si no existe, le pone la contraseña, lo mete
  en el grupo `www-data`, ajusta permisos del volumen, aplica la dirección pasiva
  y lanza `vsftpd` como proceso principal.
- Servicio `ftp` en `srcs/docker-compose.yml`: construye la imagen, publica los
  puertos, monta `wordpress_data` en lectura y escritura, depende de `wordpress`
  y usa `restart: always`.

#### Puertos y modo pasivo

El FTP usa dos conexiones: una de control por el puerto 21 y otra de datos. En
modo pasivo el servidor abre un puerto alto y le dice al cliente a cuál
conectarse, así que ese rango también tiene que estar publicado:

- `21`: canal de control.
- `21000-21010`: canal de datos en modo pasivo.

El servidor anuncia una dirección IP en esa respuesta. Si anuncia una que el
cliente no alcanza, la conexión de control funciona pero la transferencia se
queda colgada. Por eso `vsftpd.conf` lleva `pasv_address=127.0.0.1` como valor
por defecto y `entrypoint.sh` lo reescribe al arrancar si existe
`FTP_PASV_ADDRESS`. Con eso la misma imagen sirve para probar en local y para
conectarse desde fuera sin reconstruir nada.

#### Credenciales

Las credenciales viven en `srcs/.env`, junto al compose:

- `FTP_USER`: nombre del usuario FTP. Obligatoria.
- `FTP_PASSWORD`: su contraseña. Obligatoria.
- `FTP_PASV_ADDRESS`: dirección que el servidor anuncia para el canal de datos.
  Opcional; si falta, se usa `127.0.0.1`.

Si faltan las dos obligatorias, el contenedor no arranca y el entrypoint lo dice
con un mensaje claro. Las contraseñas no aparecen en el Dockerfile, ni en el
compose, ni en la imagen.

#### Dónde llegan los archivos

El contenedor monta el volumen `wordpress_data` en `/var/www/wordpress`, que es
también el home del usuario FTP y su jaula. Un archivo subido por FTP acaba en la
raíz del volumen, exactamente donde NGINX busca los archivos del sitio. Por eso
un `granjero.txt` subido por FTP se puede abrir en el navegador en
`https://aitorres.42.fr/granjero.txt`: NGINX lo sirve como archivo estático
gracias a `try_files $uri` en `inception.conf`.

Los archivos que ya estaban en el volumen pertenecen a `www-data:www-data` con
permisos `775`. Los que sube el FTP quedan como `ftpuser:ftpuser` con permisos
`644`, porque `local_umask=022`. WordPress los puede leer, pero no reescribirlos.

#### Arranque y comprobación

Desde la raíz del repositorio:

    docker compose -f srcs/docker-compose.yml up -d ftp
    docker compose -f srcs/docker-compose.yml ps

El contenedor `srcs-ftp-1` debe aparecer en estado `Up` con el 21 y el rango
21000-21010 publicados. `docker compose logs ftp` sale vacío aunque todo
funcione: vsftpd registra por syslog y el contenedor no lleva demonio syslog, así
que la prueba real es conectarse, no mirar los logs.

### PRUEBA

Esta prueba mueve un archivo real desde el escritorio de la máquina anfitriona
hasta el volumen de WordPress, comprueba que está dentro y lo vuelve a bajar.

#### 0. Por qué son dos tramos y no uno

Aquí está el punto que más cuesta ver al principio. El FTP escucha en la VM,
pero la VM está detrás de la NAT de VirtualBox, que solo reenvía dos puertos al
anfitrión: el 2222 para SSH y el 443 para HTTPS. El 21 y el rango 21000-21010 no
están reenviados, así que desde el escritorio del anfitrión no se llega al FTP.

De ahí que el transporte se parta en dos tramos con dos herramientas distintas:

- **`scp` sobre el puerto 2222**: mueve el archivo entre el escritorio del
  anfitrión y el home de la VM. Es el único puerto que la NAT deja pasar.
- **`make` sobre el puerto 21**: mueve el archivo entre el home de la VM y el
  volumen de WordPress. Aquí ya estamos dentro de la VM, donde el FTP sí es
  alcanzable en `127.0.0.1`.

Ninguna de las dos sustituye a la otra: `make` no puede hablar con el escritorio
del anfitrión porque no lo alcanza, y `scp` no puede escribir en el volumen
porque no conoce el FTP. Juntas cubren el trayecto completo.

#### 1. Preparar el archivo

En el escritorio de la máquina anfitriona. En el host de 42, que es Ubuntu:

    # Crea el archivo de prueba con el contenido pedido.
    printf 'granjero busca esposa\n' > ~/Desktop/granjero.txt

    # Comprueba el contenido antes de enviarlo.
    ls -l ~/Desktop/granjero.txt && cat ~/Desktop/granjero.txt

En Windows, desde PowerShell:

    # Set-Content es el equivalente a printf en PowerShell.
    Set-Content -Path "$env:USERPROFILE\Desktop\granjero.txt" -Value "granjero busca esposa"

    # Comprueba que existe y enseña su contenido.
    Get-Content "$env:USERPROFILE\Desktop\granjero.txt"

Si el escritorio se llama `Escritorio`, cambia la ruta por `~/Escritorio/granjero.txt`.

#### 2. Subir: del escritorio a la VM con scp

En el anfitrión. `-P` en mayúscula es el puerto; `-p` minúscula conserva fechas y
no es lo que queremos aquí.

    # Copia el archivo al home de la VM por el puerto 2222.
    scp -P 2222 ~/Desktop/granjero.txt aitorres@127.0.0.1:~/

En Windows, la ruta local no admite `~`, porque PowerShell no la expande:

    # $env:USERPROFILE se resuelve a C:\Users\aitor; el destino sí lleva ~ porque lo expande la VM.
    scp -P 2222 "$env:USERPROFILE\Desktop\granjero.txt" aitorres@127.0.0.1:~/

Pide la contraseña del usuario `aitorres` de la VM y termina con
`granjero.txt  100%`.

#### 3. Subir: de la VM al volumen con make

En la VM, desde la raíz del repositorio. `FILE` lleva la ruta local del archivo;
el nombre remoto sale solo, porque la receta se queda con `notdir`.

    # Entra en la raíz del repo, que es donde vive el Makefile.
    cd ~/Inception

    # Sube al volumen el archivo que acaba de llegar al home.
    make ftp_env FILE=~/granjero.txt

Termina con `226 Transfer complete` y los 48 bytes al `100%`.

#### 4. Comprobar que está dentro

    # Lo ve el contenedor FTP dentro del volumen, con dueño y permisos.
    docker compose -f srcs/docker-compose.yml exec ftp ls -l /var/www/wordpress/granjero.txt

    # Lo ve el contenedor de WordPress, que monta el mismo volumen.
    docker compose -f srcs/docker-compose.yml exec wordpress ls -l /var/www/wordpress/granjero.txt

    # Lo sirve NGINX en el navegador, porque está en la raíz del sitio.
    curl -ks https://aitorres.42.fr/granjero.txt

El `-k` de curl acepta el certificado autofirmado. En el navegador hay que pasar
la advertencia de seguridad y se verá el texto `granjero busca esposa`. Que
aparezca en la web es la prueba de que el archivo está en el volumen y no en una
carpeta suelta del contenedor.

Si el archivo se creó desde PowerShell, está en UTF-16 y hay que convertirlo para
leerlo en la terminal:

    # Convierte de UTF-16LE a UTF-8 solo si el archivo viene de Windows.
    curl -ks https://aitorres.42.fr/granjero.txt | iconv -f UTF-16LE -t UTF-8

El listado por FTP sirve para ver el volumen entero de un vistazo:

    # Lista la raíz del volumen; granjero.txt debe salir con uid 1000 y 48 bytes.
    make ftp_ls

#### 5. Bajar: del volumen a la VM con make

    # Baja wp-cron.php del volumen al directorio actual, que es la raíz del repo.
    make ftp_down FILE=wp-cron.php

Termina con `226 Transfer complete` y los 5617 bytes al `100%`. Ojo: `ftp_down`
guarda en el directorio desde el que lanzas make, así que el archivo cae en
`~/Inception`, dentro del repo. Conviene borrarlo al terminar para no ensuciar
`git status`.

#### 6. Bajar: de la VM al escritorio con scp

En el anfitrión. El origen es `~/Inception`, no el home, por lo del paso
anterior; el punto final es el directorio actual, que es el escritorio.

    # Trae el archivo de la VM al escritorio del anfitrión.
    scp -P 2222 aitorres@127.0.0.1:~/Inception/wp-cron.php .

En Windows, además, se comprueba el tamaño:

    # El Length debe marcar 5617, el mismo que dio el SIZE del FTP.
    Get-Item .\wp-cron.php | Select-Object Name, Length

#### 7. Certificar que el archivo no se corrompió

Un hash es una huella del contenido: si dos copias dan el mismo valor, son
idénticas byte a byte. Se compara el original del volumen con la copia que
acabó en el escritorio.

En la VM:

    # Huella del archivo dentro del contenedor.
    docker compose -f srcs/docker-compose.yml exec ftp sha256sum /var/www/wordpress/wp-cron.php

En el anfitrión Linux:

    # Huella de la copia local; debe coincidir con la anterior.
    sha256sum ~/Desktop/wp-cron.php

En Windows:

    # Get-FileHash usa SHA256 por defecto.
    Get-FileHash .\wp-cron.php -Algorithm SHA256

Las dos líneas tienen que mostrar el mismo hash.

#### 8. Limpiar

    # Borra el archivo de prueba del volumen por FTP.
    make ftp_dele FILE=granjero.txt

    # Borra la copia que quedó dentro del repo.
    rm -f ~/Inception/wp-cron.php

    # Confirma que el volumen queda limpio: debe responder No such file or directory.
    docker compose -f srcs/docker-compose.yml exec ftp ls -l /var/www/wordpress/granjero.txt

`ftp_dele` solo puede borrar archivos de `ftpuser` (uid 1000), como
`granjero.txt`. Los de WordPress son del uid 33 y el `DELE` sobre ellos responde
`550 Delete operation failed`, que es el comportamiento correcto y demuestra que
el usuario FTP no tiene permiso sobre el núcleo del sitio.

#### Alternativa: todo desde la VM con curl

Si ya estás dentro de la VM, el tramo de `scp` sobra y se puede hacer todo con
`curl`, que es lo que los targets de make ejecutan por debajo:

    # Sube un archivo del home al volumen.
    curl -v --user 'ftpuser:CONTRASEÑA_FTP' -T ~/granjero.txt ftp://127.0.0.1/granjero.txt

    # Baja un archivo del volumen al home.
    curl -v --user 'ftpuser:CONTRASEÑA_FTP' ftp://127.0.0.1/wp-login.php -o ~/wp-login.php

    # Lista la raíz del volumen.
    curl -s --user 'ftpuser:CONTRASEÑA_FTP' ftp://127.0.0.1/

    # Borra un archivo del volumen con el comando DELE.
    curl -v --user 'ftpuser:CONTRASEÑA_FTP' ftp://127.0.0.1/ -Q 'DELE granjero.txt'

Sustituye `CONTRASEÑA_FTP` por el valor de `FTP_PASSWORD` de `srcs/.env`. Si
prefieres interfaz gráfica, FileZilla sirve igual: host `127.0.0.1`, puerto `21`,
usuario y contraseña del `.env`, y modo pasivo.

#### Si algún día se abre el FTP al anfitrión

El contenedor publica los puertos en la VM, pero desde el anfitrión hay que
atravesar la NAT de VirtualBox. En la configuración de la VM, en Red, Avanzado,
Reenvío de puertos, se añaden reglas TCP del host al invitado: host `21` hacia
invitado `21`, y host `21000` hacia invitado `21000`, y así hasta `21010`. Si la
versión de VirtualBox acepta rangos en el campo del puerto invitado, basta una
regla para `21000-21010`. Con esas reglas y conectando a `127.0.0.1`,
`pasv_address=127.0.0.1` es justo el valor correcto, porque el cliente abre el
canal de datos contra `127.0.0.1:2100x` del anfitrión y la NAT lo lleva al
invitado.

Si en lugar de NAT se usa adaptador puente y se conecta desde otra máquina, hay
que definir `FTP_PASV_ADDRESS` con la IP de la VM en `srcs/.env` y recrear el
contenedor.



PRUEBA PROPIA

ENVIAR UN ARCHIVO:
  Paso 1 — Crear el archivo en el escritorio de Ubuntu (host de 42)
  <!-- SHELL42%: -->
    printf 'granjero busca esposa\n' > ~/Desktop/granjero.txt
    ls -l ~/Desktop/granjero.txt && cat ~/Desktop/granjero.txt

  Paso 2 — Copiar el archivo <!-- SHELL42%: -->
    scp -P 2222 ~/Desktop/granjero.txt aitorres@127.0.0.1:~/
    Windows: scp -P 2222 C:\Users\aitor\Desktop\granjero.txt aitorres@127.0.0.1:~/
    <!-- metes contraseña user aitorres -->

  Paso 3 - Subir el archivo al volumen por FTP (VM)
  <!-- En la VM -->
    curl -v --user ftpuser:test-ftp-123 -T ~/granjero.txt ftp://127.0.0.1/granjero.txt

  Paso 4 — Comprobar que está dentro del volumen <!-- En la VM -->
    docker compose -f srcs/docker-compose.yml exec ftp ls -l /var/www/wordpress/granjero.txt
    curl -ks https://aitorres.42.fr/granjero.txt | iconv -f UTF-16LE -t UTF-8

RECIBIR/DESCARGAR UN ARCHIVO

  Paso 1 - DESCARGAR UN ARCHIVO <!-- En la VM -->
    curl -v --user ftpuser:test-ftp-123 ftp://127.0.0.1/wp-login.php -o ~/wp-login.php

  Paso 2 — Traerlo de la VM a PC <!-- SHELL42%: -->
    scp -P 2222 aitorres@127.0.0.1:~/wp-login.php .

  Paso 3 - Si quieres certificarlo
    sha256sum ~/wp-login.php
    docker compose -f srcs/docker-compose.yml exec ftp sha256sum /var/www/wordpress/wp-login.php


PRUEBA PROPIA con make:
Enviar:
  <!-- EN PC -->
  scp -P 2222 ~/Desktop/granjero.txt aitorres@127.0.0.1:~/
  <!-- EN VM -->
   make ftp_env FILE=~/granjero.txt

Recibir:
  <!-- EN VM -->
  make ftp_down FILE=wp-cron.php
  <!-- EN PC -->
  scp -P 2222 ~/Desktop/granjero.txt aitorres@127.0.0.1:~/

Lo que ahcemos es con make descargar de wordpress o cargar y con scp de la VM a nuestro equipo

