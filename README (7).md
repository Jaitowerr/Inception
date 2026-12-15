*This project has been created as part of the 42 curriculum by aitorres.*

## Índice

1. [Descripción](#descripción)
2. [Descripción del proyecto](#descripción-del-proyecto)
3. [Arquitectura](#arquitectura)
4. [Estructura del repositorio](#estructura-del-repositorio)
5. [Instrucciones](#instrucciones)
6. [Cómo se construyó el proyecto](#cómo-se-construyó-el-proyecto)
7. [Los archivos de configuración, uno a uno](#los-archivos-de-configuración-uno-a-uno)
8. [Cómo se vinculan los tres servicios](#cómo-se-vinculan-los-tres-servicios)
9. [Makefile](#makefile)
10. [Persistencia y datos](#persistencia-y-datos)
11. [TLS y dominio](#tls-y-dominio)
12. [Verificación](#verificación)
13. [Problemas encontrados y cómo se resolvieron](#problemas-encontrados-y-cómo-se-resolvieron)
14. [Apuntes de Docker](#apuntes-de-docker)
15. [Bonus (pendiente)](#bonus-pendiente)
16. [Recursos](#recursos)
17. [Uso de IA](#uso-de-ia)

## Descripción

Inception es un proyecto de administración de sistemas. El objetivo es montar una
infraestructura pequeña, reproducible y segura usando Docker y Docker Compose, con
cada servicio ejecutándose en su propio contenedor y con todas las imágenes
construidas localmente a partir de Dockerfiles propios.

La pila obligatoria se compone de:

- NGINX, único punto de entrada, que sirve el sitio por HTTPS en el puerto 443 con
  TLS 1.2 y TLS 1.3.
- WordPress con PHP-FPM, sin NGINX dentro de su contenedor.
- MariaDB, sin NGINX dentro de su contenedor, usada por WordPress.
- Una red Docker dedicada que conecta los tres contenedores.
- Dos volúmenes nombrados de Docker: uno para la base de datos y otro para los
  archivos del sitio, con sus datos dentro de `/home/aitorres/data` en la máquina
  anfitriona.

Todo el proyecto se ejecuta dentro de una máquina virtual Debian en VirtualBox, tal
como exige el enunciado. El resultado es un sitio WordPress accesible en
`https://aitorres.42.fr`, con su panel de administración, su base de datos y sus
datos sobreviviendo a paradas y reinicios de los contenedores.

Resumen de lo que hay en el repositorio: tres contenedores, una red, dos volúmenes,
un `Makefile` en la raíz, tres Dockerfiles, tres archivos de configuración, dos
scripts de arranque y tres documentos (`README.md`, `USER_DOC.md`, `DEV_DOC.md`).

## Descripción del proyecto

### Uso de Docker en este proyecto

Docker empaqueta una aplicación junto con sus dependencias en una imagen, y de esa
imagen arranca uno o varios contenedores. En Inception cada servicio tiene su propio
Dockerfile y su propio contenedor, y Docker Compose define cómo funcionan juntos: la
red, el almacenamiento persistente, las variables de entorno, la política de reinicio
y el orden de arranque.

La razón de usar Docker aquí no es solo cumplir el enunciado. Con contenedores, cada
servicio queda aislado con sus propias dependencias y su propia versión de sistema:
MariaDB no comparte bibliotecas con PHP, y actualizar uno no rompe el otro. Además,
el entorno es reproducible: el mismo repositorio produce la misma infraestructura en
otra máquina, sin instalar nada a mano en el sistema anfitrión. El host Debian no
lleva ningún paquete de servidor web ni de base de datos; solo Docker.

### Fuentes incluidas en el proyecto

Todo lo que hay en el repositorio es de elaboración propia, salvo las imágenes base:

- Tres Dockerfiles escritos para este proyecto, uno por servicio, sobre
  `debian:bookworm` (la versión estable penúltima de Debian, como pide el enunciado).
- Tres archivos de configuración propios: `60-override.cnf` para MariaDB,
  `www.conf` para el pool de PHP-FPM e `inception.conf` para el servidor virtual de
  NGINX.
- Dos scripts de arranque propios: `init-mariadb.sh` e `init-wordpress.sh`.
- `srcs/docker-compose.yml`, que orquesta los tres servicios.
- El `Makefile` de la raíz, que envuelve a Compose.
- La documentación: este `README.md`, `USER_DOC.md` y `DEV_DOC.md`.

No se descarga ninguna imagen ya hecha de NGINX, WordPress ni MariaDB. Las únicas
imágenes que vienen de fuera son las bases `debian:bookworm`, que el enunciado
permite explícitamente. El código de WordPress sí se descarga en el primer arranque
desde `downloads.wordpress.org`, pero eso es la aplicación, no la imagen: la imagen
la construimos nosotros.

### Decisiones de diseño principales

#### Máquina virtual frente a Docker

Una máquina virtual ejecuta un sistema operativo invitado completo, con su propio
kernel, sus propios servicios y su propio ciclo de arranque; es pesada y lenta de
crear. Un contenedor Docker comparte el kernel del anfitrión y aísla solo el proceso
y su sistema de archivos; arranca en segundos y ocupa mucho menos.

En este proyecto se usan las dos cosas, y no compiten: la máquina virtual Debian es
el entorno que exige el enunciado y el lugar donde vive Docker; los contenedores son
los servicios de la aplicación. La VM es el edificio; los contenedores, las salas.

#### Secretos frente a variables de entorno

Las variables de entorno son cómodas para configuración no sensible: nombres de
servicio, rutas, el dominio. Pero quedan visibles en `docker inspect`, en los logs y
en cualquier `ps` mal hecho, así que no son un buen sitio para contraseñas.

En este proyecto las credenciales llegan como variables de entorno inyectadas en
tiempo de ejecución desde un archivo local `srcs/.env` que Git ignora. Nunca se
escriben en un Dockerfile, ni en un script, ni en la documentación, porque lo escrito
en un Dockerfile queda grabado en la imagen y lo escrito en el repositorio es público
para el evaluador. Docker secrets sería el siguiente escalón (montar el secreto como
archivo en `/run/secrets` en vez de como variable), y es la vía recomendada por el
enunciado; aquí se ha optado por `.env` porque el propio subject lo exige y porque
mantiene el arranque simple y legible.

#### Red Docker frente a red del host

Con `network: host` el contenedor usaría la pila de red del anfitrión: sin
aislamiento, con colisiones de puertos y sin nombres de servicio. Con una red Docker
dedicada, cada contenedor tiene su propia interfaz, se resuelven los nombres entre
ellos por DNS interno y solo se publica al exterior lo que se decide publicar.

Aquí los tres servicios comparten la red `inception_net` y se encuentran por nombre
de servicio: WordPress llama a `mariadb`, y NGINX llama a `wordpress:9000`. Nadie usa
IPs fijas, y no se usa `network: host` ni `links`, ambos prohibidos.

#### Volúmenes Docker frente a bind mounts

Un bind mount mapea una ruta concreta del anfitrión dentro del contenedor: es directo,
pero acopla el proyecto a la estructura de directorios de esa máquina y salta por
encima de la gestión de Docker. Un volumen nombrado lo gestiona Docker: tiene nombre,
vive en su área de almacenamiento y sobrevive a que se borre el contenedor.

El enunciado prohíbe bind mounts para los dos almacenamientos persistentes, así que
se usan volúmenes nombrados: `mariadb_data` y `wordpress_data`. Como el `data-root` de
Docker en la VM está en `/home/aitorres/data/docker`, los datos de esos volúmenes
acaban físicamente dentro de `/home/aitorres/data`, que es lo que pide el subject,
sin dejar de ser volúmenes nombrados.

## Arquitectura

```
                        Internet / navegador
                                |
                                | HTTPS 443 (TLS 1.2 / 1.3)
                                v
+--------------------------------------------------------------+
|  HOST: VM Debian 13 "Inception" (VirtualBox)                 |
|                                                              |
|   +------------------------------------------------------+   |
|   |  Red Docker: srcs_inception_net (bridge)             |   |
|   |                                                      |   |
|   |   +-------------+   fastcgi 9000   +-------------+   |   |
|   |   |  nginx:1.0  | ---------------> | wordpress:  |   |   |
|   |   |  puerto 443 |                  | 1.0 (FPM)   |   |   |
|   |   +-------------+                  +-------------+   |   |
|   |         |                                |           |   |
|   |         | :ro                            | 3306      |   |
|   |         v                                v           |   |
|   |   +----------------+            +----------------+   |   |
|   |   | wordpress_data |            |  mariadb:1.0   |   |   |
|   |   |   (volumen)    |            +----------------+   |   |
|   |   +----------------+                    |           |   |
|   |                                         v           |   |
|   |                                 +----------------+   |   |
|   |                                 | mariadb_data   |   |   |
|   |                                 |   (volumen)    |   |   |
|   |                                 +----------------+   |   |
|   +------------------------------------------------------+   |
|                                                              |
|   data-root de Docker: /home/aitorres/data/docker            |
+--------------------------------------------------------------+
```

Solo NGINX publica un puerto en el anfitrión, el 443. MariaDB y PHP-FPM no tienen
puerto publicado: son alcanzables únicamente desde dentro de la red del proyecto.

| Servicio | Imagen | Puerto en el host | Puerto interno | Volumen | Función |
|:--- |:--- |:--- |:--- |:--- |:--- |
| `nginx` | `nginx:1.0` | 443 | 443 | `wordpress_data` (solo lectura) | Entrada HTTPS, sirve estáticos, reenvía PHP |
| `wordpress` | `wordpress:1.0` | ninguno | 9000 | `wordpress_data` (lectura y escritura) | WordPress sobre PHP-FPM |
| `mariadb` | `mariadb:1.0` | ninguno | 3306 | `mariadb_data` | Base de datos de WordPress |

## Estructura del repositorio

```
Inception/
├── Makefile                                  # targets que envuelven docker compose
├── README.md                                 # este documento
├── USER_DOC.md                               # documentación de usuario
├── DEV_DOC.md                                # documentación de desarrollador
├── .gitignore                                # excluye .env, tokens e ISOs
└── srcs/
    ├── docker-compose.yml                    # servicios, red y volúmenes
    ├── .env                                  # local, NO versionado: credenciales
    └── requirements/
        ├── mariadb/
        │   ├── Dockerfile                    # imagen mariadb:1.0
        │   ├── conf/
        │   │   └── 60-override.cnf           # bind-address, puerto, skip-name-resolve
        │   └── tools/
        │       └── init-mariadb.sh           # inicializa solo la primera vez
        ├── wordpress/
        │   ├── Dockerfile                    # imagen wordpress:1.0
        │   ├── conf/
        │   │   └── www.conf                  # pool [www] escuchando en 0.0.0.0:9000
        │   └── tools/
        │       └── init-wordpress.sh         # descarga WP, genera wp-config, espera a la BD
        └── nginx/
            ├── Dockerfile                    # imagen nginx:1.0 + certificado autofirmado
            └── conf/
                └── inception.conf            # server block TLS en 443
```

## Instrucciones

### Requisitos previos

- VirtualBox en el equipo anfitrión.
- Una máquina virtual Debian (aquí Debian 13.8, sin entorno gráfico).
- Docker Engine y el plugin de Docker Compose instalados desde el repositorio
  oficial de Docker.
- `make` y `git`.
- El archivo local `srcs/.env` con las credenciales, que no está en el repositorio.

### 1. La máquina virtual

Se descargó la ISO `debian-13.8.0-amd64-netinst.iso` y se verificó su integridad
antes de usarla, comparando el SHA-512 con el publicado en `SHA512SUMS`:

```
sha512sum debian-13.8.0-amd64-netinst.iso | grep -q 825d85a068532854f81c2d99a1890d8dfa969beeafd2ace976d86fb22ca5a3b0e4012f8b681682e668db3b883bd5f4e3dcdbdb2685f945a27aef0230558eaadb && echo "COINCIDE - ISO verificado" || echo "NO COINCIDE - algo va mal"
```

En VirtualBox se creó la VM `Inception`, tipo Debian 64 bits, instalación manual (sin
instalación desatendida), 4 GB de RAM, 2 procesadores, disco virtual de 20 GB y EFI
desactivado. En el instalador se eligió particionado guiado con todo el disco en una
partición, se dejaron marcados el servidor SSH y las utilidades estándar, y se
desmarcaron el escritorio y el servidor web. GRUB se instaló en el disco virtual.

En la configuración de red de VirtualBox se añadió un reenvío de puerto desde el
anfitrión al 22 de la VM (2222 hacia 22), lo que permite administrarla por SSH desde
Windows sin salir del terminal:

```
ssh -p 2222 aitorres@127.0.0.1
```

### 2. Docker Engine y Docker Compose

Docker se instaló desde el repositorio oficial de Docker para Debian, no desde los
paquetes de Debian, que van por detrás. En esta VM el nombre de versión de Debian es
`trixie`.

```
sudo apt update
sudo apt install -y ca-certificates curl

sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc

echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
```

Comprobación:

```
docker --version
docker compose version
sudo docker run hello-world
```

En esta instalación se obtuvo Docker Engine 29.10.1 y Docker Compose v5.8.1, y la
prueba terminó con `Hello from Docker!`. Después se añadió el usuario al grupo
`docker` para no tener que escribir `sudo` en cada comando:

```
sudo usermod -aG docker aitorres
```

El cambio no afecta a la sesión ya abierta: hay que salir y volver a entrar para que
el grupo nuevo esté activo.

Nota: `hello-world` es solo una imagen de prueba para verificar que Docker funciona.
No es una imagen de los servicios de Inception; las imágenes del proyecto se
construyen localmente a partir de nuestros Dockerfiles.

### 3. El repositorio

```
git clone https://github.com/Jaitowerr/Inception.git
cd Inception
```

El repositorio es privado, así que hay que autenticarse con una cuenta con acceso o
con un token personal. El `Makefile` vive en la raíz y todo lo demás bajo `srcs/`.

### 4. El archivo de credenciales local

Antes de arrancar nada hace falta `srcs/.env`, que no está en Git. Compose lo lee
solo, sin que ninguna línea lo mencione, porque busca un archivo llamado `.env` en la
misma carpeta que el `docker-compose.yml`. Su contenido tiene esta forma:

```
MYSQL_ROOT_PASSWORD=<contraseña de root de MariaDB>
MYSQL_DATABASE=wordpress
MYSQL_USER=wpuser
MYSQL_PASSWORD=<contraseña del usuario de WordPress>
```

Los valores reales se guardan fuera del repositorio. Si el archivo falta o le falta
una variable, Compose se detiene con un mensaje claro gracias a la sintaxis
`${VARIABLE:?mensaje}` del `docker-compose.yml`.

### 5. El dominio local

El dominio del proyecto es `aitorres.42.fr` y debe resolver a la máquina donde corre
la infraestructura. En la VM se añadió al archivo `/etc/hosts`:

```
127.0.0.1 aitorres.42.fr
```

En el Windows anfitrión se añadió la misma línea al archivo `hosts` para poder abrir
el sitio desde el navegador del equipo real. Con eso, `curl https://aitorres.42.fr`
responde sin necesidad de `--resolve`.

### 6. Construir y arrancar

Desde la raíz del repositorio:

```
make
```

Ese target construye las tres imágenes y levanta los servicios en segundo plano. Para
ver el estado:

```
make ps
```

Los tres contenedores deben aparecer en estado `Up`.

### 7. Acceso

- Sitio web: `https://aitorres.42.fr`
- Panel de administración: `https://aitorres.42.fr/wp-admin`

El certificado es autofirmado, así que el navegador mostrará una advertencia de
confianza que hay que aceptar para continuar.

### 8. Parar el proyecto

```
make down
```

Para y elimina los contenedores y la red, pero conserva los volúmenes y con ellos los
datos. Para volver a arrancar sin reconstruir, `make up`; para reiniciar
reconstruyendo, `make re`. El target `make reset` borra también los volúmenes: úsalo
solo cuando quieras empezar de cero.

## Cómo se construyó el proyecto

El trabajo se organizó en issues, una rama por issue y una pull request por rama,
mergeada a `main` cuando estaba probada. Este es el recorrido real, en orden.

### Fase 1: entorno

Se instaló Debian en VirtualBox y se guardó una instantánea de la VM limpia antes de
tocar nada, para poder volver atrás. Se instalaron Docker Engine y el plugin de
Compose desde el repositorio oficial, se añadió el usuario al grupo `docker` y se
verificó con `hello-world`. Se creó el repositorio en GitHub con el `Makefile` en la
raíz y la carpeta `srcs/`.

### Fase 2: diseño antes de escribir

Antes de escribir configuración se decidió el esquema: tres servicios, una red, dos
volúmenes, solo NGINX publicando el 443, imágenes con el mismo nombre que su servicio
y sin `latest`. Esa decisión previa es la que hace que el `docker-compose.yml` se
escriba casi solo después.

### Fase 3: MariaDB

Se creó `srcs/requirements/mariadb/` con su Dockerfile, su `conf/60-override.cnf` y su
`tools/init-mariadb.sh`. Se construyó la imagen y se arrancó un contenedor de prueba
`mariadb-test` con las cuatro variables `MYSQL_*` para comprobar que la inicialización
funcionaba y que un `stop`/`start` no volvía a inicializar nada.

### Fase 4: WordPress con PHP-FPM

Se creó `srcs/requirements/wordpress/` con su Dockerfile, su `conf/www.conf` y su
`tools/init-wordpress.sh`. Se construyó la imagen y se arrancó `wordpress-test` en una
red de prueba `inception-net` junto a `mariadb-test`, para verificar que WordPress
encontraba la base de datos por nombre y que el puerto 9000 era alcanzable desde otro
contenedor.

### Fase 5: NGINX con TLS

Se creó `srcs/requirements/nginx/` con su Dockerfile, que genera el certificado
autofirmado durante la construcción, y su `conf/inception.conf`. Se eliminó el sitio
`default` de Debian para que nada escuchara en el puerto 80. La integración se
verificó con una petición HTTPS desde la red Docker: WordPress respondió con un 302 a
`/wp-admin/install.php`, que es lo correcto antes de instalar el sitio.

### Fase 6: Compose

Con los tres servicios probados por separado, se escribió `srcs/docker-compose.yml`:
`build:` apuntando a cada carpeta, `image:` con la etiqueta `1.0`, `restart: always`,
la red `inception_net`, los dos volúmenes nombrados y `depends_on` para el orden de
arranque. A partir de aquí ya no se construye a mano: lo hace Compose.

### Fase 7: Makefile

Se añadió el `Makefile` de la raíz con los targets `all`, `up`, `build`, `down`, `re`,
`ps`, `logs`, `reset` y `help`, todos envolviendo `docker compose -f
srcs/docker-compose.yml`. Se descartaron `clean` y `fclean` para no confundir su
significado con el de otros proyectos de 42: el target destructivo se llama `reset` y
se documenta como tal.

### Fase 8: instalación de WordPress y usuarios

WordPress se instaló desde el instalador web por HTTPS, en español, con el título
`Inception` y con la opción de disuadir a los motores de búsqueda de indexar el sitio.
Se crearon dos cuentas: `nimda_wp` como administrador y `aitorres_wd` como suscriptor.
El nombre del administrador evita a propósito las palabras prohibidas por el enunciado
(`admin`, `administrator` y sus variantes).

### Fase 9: persistencia y verificación

Se comprobó que `make down` seguido de `make up` conservaba los datos: el número de
filas de `wp_users` y `wp_posts` era idéntico antes y después, los dos usuarios podían
iniciar sesión y el sitio seguía instalado. También se comprobó que
`/home/aitorres/data/docker/volumes` contiene los dos volúmenes.

### Fase 10: documentación

Se escribieron `USER_DOC.md` y `DEV_DOC.md` en español y sin contraseñas, y este
`README.md`.

## Los archivos de configuración, uno a uno

### `srcs/docker-compose.yml`

Es el centro del proyecto: describe los tres servicios, la red y los volúmenes. Cada
servicio tiene `build:` (la carpeta con su Dockerfile), `image:` (el nombre y la
etiqueta de la imagen resultante), `restart: always`, su bloque `environment:`, sus
`volumes:` y su `networks:`.

Detalles que importan:

- `image: mariadb:1.0`, `wordpress:1.0` y `nginx:1.0`: el nombre coincide con el del
  servicio, como exige el enunciado, y la etiqueta es fija. Nunca `latest`.
- `restart: always` en los tres: si un contenedor muere, Docker lo relanza; si se
  reinicia la VM, los contenedores vuelven solos.
- `depends_on` encadena el arranque: MariaDB antes que WordPress, WordPress antes que
  NGINX. Es orden de arranque, no espera a que estén listos; de esperar se encargan
  los scripts con sus reintentos.
- `ports: "443:443"` solo en NGINX. MariaDB y PHP-FPM no publican nada.
- `wordpress_data:/var/www/wordpress:ro` en NGINX: el mismo volumen que usa
  WordPress, montado en solo lectura, porque NGINX solo necesita leer los archivos.
- Las variables usan `${VARIABLE:?mensaje}`: si falta una, Compose aborta con ese
  mensaje en vez de arrancar con valores vacíos.

### `srcs/requirements/mariadb/Dockerfile`

```
FROM debian:bookworm

RUN apt-get update && \
    apt-get install -y --no-install-recommends mariadb-server && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/* && \
    rm -rf /var/lib/mysql && \
    mkdir /var/lib/mysql && \
    chown mysql:mysql /var/lib/mysql

COPY conf/60-override.cnf /etc/mysql/mariadb.conf.d/60-override.cnf
COPY tools/init-mariadb.sh /usr/local/bin/init-mariadb.sh
RUN chmod +x /usr/local/bin/init-mariadb.sh

EXPOSE 3306

ENTRYPOINT ["/usr/local/bin/init-mariadb.sh"]
```

El detalle importante es el borrado de `/var/lib/mysql` después de instalar el
paquete. Debian preinicializa ese directorio al instalar `mariadb-server`, y si se
dejara así, el script de arranque vería datos donde no los hay y se saltaría la
inicialización. Borrarlo y recrearlo vacío hace que la comprobación de "volumen
vacío" del script funcione de verdad. `--no-install-recommends` evita arrastrar
paquetes que no se usan, y limpiar `/var/lib/apt/lists/*` deja la imagen más pequeña.

### `srcs/requirements/mariadb/conf/60-override.cnf`

```
[mysqld]
bind-address = 0.0.0.0
port = 3306
skip-name-resolve
```

MariaDB en Debian lee los archivos de `/etc/mysql/mariadb.conf.d/` en orden
alfabético y el último manda. El de Debian, `50-server.cnf`, trae
`bind-address = 127.0.0.1`, que solo aceptaría conexiones desde dentro del propio
contenedor. El nuestro se llama `60-override.cnf` a propósito: se carga después y
sobrescribe esa línea. `bind-address = 0.0.0.0` acepta conexiones desde la red Docker,
que es como llega WordPress; el puerto sigue sin publicarse al exterior, porque eso se
decide en Compose. `skip-name-resolve` evita resolver nombres DNS en cada conexión y
hace que los permisos se comprueben por IP. Aquí no hay ninguna contraseña: son
ajustes de red.

### `srcs/requirements/mariadb/tools/init-mariadb.sh`

Es el `ENTRYPOINT` del contenedor. Empieza con `#!/bin/sh` y `set -e`, que aborta al
primer error en vez de seguir con la instalación a medias. Después comprueba las
cuatro variables con la sintaxis `: "${VARIABLE:?mensaje}"`: si falta alguna, el
contenedor se para con un mensaje claro, y las contraseñas nunca están escritas en el
archivo, solo se usan.

La inicialización va dentro de un `if [ ! -d "$DATA_DIR/mysql" ]`, es decir, solo
cuando el volumen está vacío. Ahí dentro se ejecuta `mariadb-install-db` para crear la
estructura interna, se arranca un servidor temporal con `--skip-networking` (nadie
puede conectarse desde fuera durante la preparación), se espera a que responda con un
`until` limitado a 30 intentos, se crean la base de datos y el usuario con sus
permisos, y se apaga el servidor temporal de forma ordenada.

Al salir del `if`, tanto en el primer arranque como en los siguientes, el script
termina con `exec mysqld --user=mysql`. `exec` reemplaza el script por el servidor
real, que queda como proceso principal del contenedor. El contenedor vive mientras
viva el servidor, y si muere, Docker lo reinicia por la política de Compose. Nada de
`tail -f` ni bucles infinitos, que el enunciado prohíbe y que además rompen el
comportamiento correcto de PID 1.

### `srcs/requirements/wordpress/Dockerfile`

```
FROM debian:bookworm

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        php-fpm \
        php-mysql \
        php-curl \
        php-gd \
        php-mbstring \
        php-xml \
        php-zip && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

COPY conf/www.conf /etc/php/8.2/fpm/pool.d/www.conf
COPY tools/init-wordpress.sh /usr/local/bin/init-wordpress.sh
RUN chmod +x /usr/local/bin/init-wordpress.sh

EXPOSE 9000

ENTRYPOINT ["/usr/local/bin/init-wordpress.sh"]
```

Instala PHP-FPM y las extensiones que WordPress necesita de verdad: `php-mysql` para
hablar con MariaDB, `php-curl` para las peticiones salientes, `php-gd` para las
imágenes, `php-mbstring` para texto multibyte, `php-xml` para los feeds y `php-zip`
para instalar plugins y temas desde un archivo comprimido. `curl` y `ca-certificates`
hacen falta para descargar WordPress y las sales en el primer arranque. No se instala
NGINX aquí: el enunciado lo prohíbe expresamente en este contenedor.

### `srcs/requirements/wordpress/conf/www.conf`

```
[www]
user = www-data
group = www-data
listen = 0.0.0.0:9000
pm = dynamic
pm.max_children = 5
pm.start_servers = 2
pm.min_spare_servers = 1
pm.max_spare_servers = 3
```

La línea clave es `listen = 0.0.0.0:9000`. La configuración original de Debian usa un
socket Unix, que solo es alcanzable desde dentro del mismo contenedor; con
`0.0.0.0:9000` PHP-FPM escucha por TCP en todas las interfaces y NGINX puede llegarle
por la red Docker. `pm = dynamic` hace que PHP-FPM cree y destruya workers según la
carga, y con ese modo las cuatro directivas `pm.*` son obligatorias o el servicio no
arranca: cinco workers como máximo sobran para una VM de 4 GB.

Ojo con los comentarios: en los archivos INI de PHP solo comenta el punto y coma. Una
línea con `#` provoca un error de sintaxis y PHP-FPM no arranca. En MariaDB es al
revés: allí `#` sí comenta. La regla es `;` en PHP y `#` en MariaDB.

### `srcs/requirements/wordpress/tools/init-wordpress.sh`

Es el `ENTRYPOINT` del contenedor de WordPress y hace cuatro cosas, en este orden.

Primero comprueba las cuatro variables `DB_*` con la misma sintaxis que el script de
MariaDB. Después descarga WordPress si no está: la condición es que no exista
`wp-settings.php`, que es el archivo que arranca la aplicación. Antes de extraer hace
`mkdir -p /var/www`, porque ningún paquete crea ese directorio y sin él `tar` falla.
La descarga usa `curl -fsSL`, donde `-f` hace que falle si el servidor responde con
error y `-sS` silencia la barra de progreso pero sigue mostrando los errores.

Luego genera `wp-config.php` si no existe, con las credenciales que llegan por
entorno, el prefijo de tablas `wp_` y las sales oficiales que pide a la API de
WordPress. Las dos últimas líneas del archivo, las que definen `ABSPATH` y cargan
`wp-settings.php`, son imprescindibles: sin ellas WordPress devuelve un error 500.

A continuación ajusta los permisos con `chown -R www-data:www-data`, porque los
workers corren como `www-data` y necesitan leer el código y escribir en el directorio
para las subidas. Después espera a MariaDB con un `until` limitado a 30 intentos de 2
segundos: si no hay base de datos, el script termina con `exit 1` en vez de quedarse
girando para siempre. Por último, `exec php-fpm8.2 -F` deja PHP-FPM como proceso
principal en primer plano, de modo que el contenedor vive mientras viva el servicio y
recibe correctamente el `docker stop`.

### `srcs/requirements/nginx/Dockerfile`

```
FROM debian:bookworm

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends nginx openssl && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /etc/nginx/ssl && \
    openssl req -x509 -nodes -newkey rsa:2048 -days 365 \
      -keyout /etc/nginx/ssl/aitorres.42.fr.key \
      -out /etc/nginx/ssl/aitorres.42.fr.crt \
      -subj "/CN=aitorres.42.fr"

COPY conf/inception.conf /etc/nginx/conf.d/inception.conf

RUN rm -f /etc/nginx/sites-enabled/default

CMD ["nginx", "-g", "daemon off;"]
```

El certificado se genera durante la construcción con `openssl req`. Cada opción tiene
su motivo: `-x509` genera directamente un certificado autofirmado sin autoridad
externa; `-nodes` guarda la clave sin contraseña, porque si la tuviera NGINX no podría
arrancar solo; `-newkey rsa:2048` crea una clave RSA de 2048 bits junto al
certificado; `-days 365` da un año de validez, suficiente para las pruebas; y
`-subj "/CN=aitorres.42.fr"` fija el nombre común, que debe coincidir con el dominio
del proyecto. Se borra `/etc/nginx/sites-enabled/default` para que el sitio de Debian
no escuche en el puerto 80, y `CMD` arranca NGINX en primer plano para que Docker
supervise el proceso.

### `srcs/requirements/nginx/conf/inception.conf`

```
server {
    listen 443 ssl;
    server_name aitorres.42.fr;

    ssl_certificate /etc/nginx/ssl/aitorres.42.fr.crt;
    ssl_certificate_key /etc/nginx/ssl/aitorres.42.fr.key;
    ssl_protocols TLSv1.2 TLSv1.3;

    root /var/www/wordpress;
    index index.php index.html;

    location / {
        try_files $uri $uri/ /index.php?$args;
    }

    location ~ \.php$ {
        include fastcgi_params;
        fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
        fastcgi_pass wordpress:9000;
    }
}
```

`listen 443 ssl` es el único puerto de entrada de toda la infraestructura.
`ssl_protocols TLSv1.2 TLSv1.3` deja fuera TLS 1.0 y 1.1, como pide el enunciado.
`root /var/www/wordpress` apunta al volumen compartido con WordPress, así que NGINX
sirve los archivos estáticos directamente sin pasar por PHP. `try_files` intenta el
archivo pedido, luego el directorio, y si no existe entrega la petición a
`index.php`, que es lo que hace funcionar los enlaces permanentes de WordPress. El
bloque `location ~ \.php$` envía los scripts a `fastcgi_pass wordpress:9000`: el
nombre del servicio, resuelto por el DNS interno de la red Docker, y el puerto donde
escucha PHP-FPM.

### `Makefile`

Envuelve a Compose con `COMPOSE = docker compose -f srcs/docker-compose.yml`, de modo
que todos los comandos se ejecutan desde la raíz del repositorio y no hay que
recordar la ruta del archivo. El banner `INCEPTION` se guarda en una variable
multilínea con `define ... endef`, porque una variable normal no puede contener varias
líneas de receta, y se imprime con `printf '%s\n'` en vez de `echo`, porque `echo`
interpretaría las barras invertidas del dibujo.

### `.gitignore`

Excluye `.env`, los archivos de token, las imágenes ISO de Debian y los archivos
`*:Zone.Identifier` que Windows deja al descargar. Lo importante es `.env`: es lo que
impide que las credenciales acaben en el repositorio.

### `srcs/.env`

No está en el repositorio. Contiene las cuatro variables `MYSQL_*` que Compose inyecta
en los contenedores. Es el único sitio donde viven las contraseñas de la base de datos.

## Cómo se vinculan los tres servicios

El recorrido de una petición explica toda la arquitectura de una vez.

El navegador pide `https://aitorres.42.fr`. El dominio resuelve a la IP de la VM por
el archivo `hosts`, y el puerto 443 del anfitrión está publicado por el contenedor de
NGINX, que es el único que publica algo. NGINX termina el TLS con su certificado
autofirmado y mira la ruta pedida.

Si la petición es un archivo estático, como una imagen o una hoja de estilo, NGINX lo
lee directamente de `/var/www/wordpress`, que es el volumen `wordpress_data` montado
en solo lectura. No molesta a nadie más.

Si la petición es un script PHP, NGINX la reenvía por FastCGI a `wordpress:9000`. El
nombre `wordpress` lo resuelve el DNS interno de la red `inception_net`, así que no
hay ninguna IP escrita en ningún archivo. PHP-FPM recibe la petición, ejecuta
WordPress con un worker que corre como `www-data`, y WordPress abre una conexión a
MariaDB usando `DB_HOST=mariadb`, el nombre del servicio, en el puerto 3306. MariaDB
acepta esa conexión porque su `bind-address` es `0.0.0.0` y porque el usuario tiene
permisos sobre la base de datos `wordpress`. La respuesta vuelve por el mismo camino.

Los datos que se escriben por el camino se quedan en los volúmenes: la base de datos
en `mariadb_data`, montado en `/var/lib/mysql`, y los archivos del sitio en
`wordpress_data`, montado en `/var/www/wordpress`. Los contenedores pueden borrarse y
recrearse sin perder nada, porque los volúmenes viven fuera de ellos.

Y las credenciales no viajan por ningún archivo del repositorio: Compose lee
`srcs/.env`, sustituye cada `${MYSQL_...}` del `docker-compose.yml` por su valor y lo
pasa al contenedor como variable de entorno; los scripts las leen como variables
normales. Los Dockerfiles nunca ven el `.env`, y por eso no hay contraseñas dentro de
las imágenes.

## Makefile

Todos los comandos se ejecutan desde la raíz del repositorio.

| Target | Qué hace |
|:--- |:--- |
| `make` | Equivale a `make up`: construye y arranca el proyecto. |
| `make up` | Construye las imágenes y levanta los servicios en segundo plano. |
| `make build` | Construye las imágenes sin arrancar contenedores. |
| `make down` | Para y elimina contenedores y red; conserva los volúmenes. |
| `make re` | `down` + `up --build`: reinicia reconstruyendo. |
| `make ps` | Muestra el estado de los contenedores. |
| `make logs` | Sigue los logs de todos los servicios en tiempo real. |
| `make reset` | `down -v`: elimina también los volúmenes y sus datos. Después, `make up`. |
| `make help` | Muestra la lista de targets. |

`make reset` borra la base de datos y los archivos de WordPress: úsalo solo cuando
quieras empezar de cero. Para reiniciar conservando los datos, usa `make re`.

## Persistencia y datos

Los volúmenes nombrados `mariadb_data` y `wordpress_data` conservan la base de datos y
los archivos del sitio cuando se eliminan los contenedores. El `data-root` de Docker
en la VM está en `/home/aitorres/data/docker`, así que los datos acaban físicamente
dentro de `/home/aitorres/data`, que es lo que pide el enunciado, sin dejar de ser
volúmenes nombrados y no bind mounts.

La persistencia se comprobó así: se contaron las filas de `wp_users` y `wp_posts`, se
ejecutó `make down` y luego `make up`, y se volvieron a contar. Los números eran
idénticos, los dos usuarios podían iniciar sesión y el sitio seguía instalado sin
volver al instalador. También se comprobó que
`/home/aitorres/data/docker/volumes` contiene los dos volúmenes.

Conviene distinguir tres cosas que se confunden con facilidad: parar un contenedor no
lo borra, y `docker start` lo revive con sus datos; borrar un contenedor tampoco borra
el volumen, que es independiente; y solo `docker compose down -v` o `make reset`
eliminan los volúmenes y con ellos los datos.

## TLS y dominio

El sitio se sirve en `https://aitorres.42.fr` con un certificado autofirmado generado
al construir la imagen de NGINX, con `CN=aitorres.42.fr`. Al no estar firmado por una
autoridad de certificación, el navegador muestra una advertencia de confianza que hay
que aceptar; es lo esperado en un entorno local de pruebas. Solo se permiten TLS 1.2 y
TLS 1.3.

Para acceder desde otra máquina, el dominio debe resolver a la dirección de la VM. En
la VM se añadió `127.0.0.1 aitorres.42.fr` a `/etc/hosts`, y en el Windows anfitrión
la misma línea, de modo que el navegador del equipo real llega al sitio.

## Verificación

Checklist de lo que se comprobó y con qué resultado:

1. `make` construye las tres imágenes y levanta los servicios sin errores.
2. `make ps` muestra los tres contenedores en estado `Up`.
3. `curl https://aitorres.42.fr` responde 200 sin necesidad de `--resolve`.
4. La página devuelve `<title>Inception</title>`.
5. `https://aitorres.42.fr/wp-login.php` responde 200.
6. `https://aitorres.42.fr/wp-admin` permite iniciar sesión con las dos cuentas.
7. La versión de PHP es 8.2.36.
8. `SHOW DATABASES` dentro de MariaDB lista `wordpress`.
9. Los logs de los tres servicios no muestran errores.
10. `make re` reconstruye sin borrar los volúmenes.
11. Tras `make down` y `make up`, `wp_users` sigue con 2 filas y `wp_posts` con 5.
12. Los logins de `nimda_wp` y `aitorres_wd` siguen funcionando tras el ciclo.
13. `/home/aitorres/data/docker/volumes` contiene los dos volúmenes.
14. Solo el 443 está publicado: `docker compose ps` no muestra puertos para MariaDB ni
    para WordPress.

## Problemas encontrados y cómo se resolvieron

Estos son los fallos reales del desarrollo, con su causa y su arreglo, para
reconocerlos si vuelven a aparecer al reconstruir el proyecto.

`tar: /var/www: Cannot open`. Ningún paquete crea `/var/www`, así que `tar` no tenía
dónde extraer. Se arregló añadiendo `mkdir -p /var/www` antes de la extracción.

`syntax error, unexpected END_OF_LINE` y `Unable to include ... www.conf at line N`.
La causa eran líneas de comentario con `#` en un archivo de configuración de PHP.
Desde PHP 7.0 el `#` no comenta en los INI de PHP: solo vale `;`. En MariaDB es al
revés. La regla quedó fijada: `;` en PHP, `#` en MariaDB. Para depurar se inspecciona
el archivo dentro de la imagen con
`docker run --rm --entrypoint cat <imagen> -An <ruta>`, donde `$` marca fin de línea
LF y `^M$` marca CRLF de Windows.

`Access denied for user 'wpuser'` con 30 intentos de espera y salida 1. La contraseña
que enviaba WordPress no era la que MariaDB tenía guardada. WordPress solo envía
credenciales; la real se recupera del contenedor de MariaDB con
`docker inspect mariadb-test --format '{{range .Config.Env}}{{println .}}{{end}}' | grep MYSQL`.
El bucle de espera no distingue "base de datos caída" de "contraseña incorrecta"; los
logs de MariaDB sí lo aclaran.

`Exited (255)` sin explicación tras apagar el PC. Fue una muerte externa: la VM se
apagó con los contenedores dentro. La firma es que los logs no muestran ningún
mensaje de apagado, porque un `mysqld` que se apaga limpio siempre se despide. El
arreglo fue `restart: always`. Y conviene recordar que parado no es borrado:
`docker start` revive el contenedor con sus datos, y las comprobaciones `-d` y `-f` de
los scripts de inicialización evitan reinicializar.

`docker rm` no es idempotente. Una segunda llamada devuelve `No such container`, lo
que en realidad significa que la primera funcionó. `-f` fuerza el borrado de un
contenedor en ejecución.

WordPress se volvía a descargar en cada contenedor nuevo. Sin volumen, el código vive
en la capa del contenedor y muere con el `docker rm`. Es exactamente el argumento de
los volúmenes nombrados, que se añadieron con Compose.

Un build fallido no deja imagen, solo capas cacheadas. Y la imagen es una foto de
`srcs/` en el momento del build: cualquier arreglo exige editar, subir, hacer
`git pull` en la VM y reconstruir. El caché funciona por capas, así que cambiar un
archivo invalida desde su `COPY` hacia abajo, mientras que el `apt-get` sale como
`CACHED`.

El `git pull` de la VM sigue pidiendo credenciales de GitHub. Es una molestia
conocida, no un fallo del proyecto: se resuelve con un token o con una clave SSH
configurada en la VM.

## Apuntes de Docker

Estos apuntes no los exige el enunciado, pero explican el vocabulario que se usa en
todo el proyecto y que hace falta para defenderlo.

### Imagen, contenedor, volumen y caché

Una imagen es una plantilla inmutable construida con un Dockerfile: sistema base,
programas instalados y configuración. Un contenedor es una instancia viva o parada de
esa imagen; de una imagen pueden nacer muchos contenedores. Un volumen es
almacenamiento gestionado por Docker que vive fuera del contenedor y sobrevive a que
este se borre. La caché de build son las capas que Docker conserva de construcciones
anteriores para no repetir trabajo.

La analogía que mejor funciona: la imagen es el molde, el contenedor es la pieza de
hormigón ya vertida, el volumen es el almacén aparte donde guardas lo que no quieres
perder si rompes la pieza, y la caché son las piezas ya preparadas que Docker
reaprovecha.

### El Dockerfile, instrucción a instrucción

`FROM` es el punto de partida y siempre va primero. `RUN` ejecuta un comando durante
la construcción, para instalar paquetes o preparar archivos. `COPY` mete un archivo
de tu carpeta dentro de la imagen. `WORKDIR` cambia el directorio de trabajo de las
instrucciones siguientes. `ENV` define una variable disponible en construcción y en
ejecución, y por eso no es sitio para contraseñas: lo escrito ahí queda en la imagen.
`EXPOSE` documenta el puerto que usará el contenedor, sin abrir nada por sí solo.
`ENTRYPOINT` y `CMD` definen el proceso principal: el contenedor vive mientras viva
ese proceso.

Cada instrucción crea una capa que Docker guarda en caché. Si cambias una línea, solo
se vuelven a ejecutar esa y las siguientes.

### El ciclo de vida y los comandos

`docker build -t nombre ruta/` lee el Dockerfile y fabrica la imagen. `-t` es la
etiqueta con la que la guardas; sin ella, Docker la llama por su ID. La ruta final es
el contexto de build: la carpeta que Docker le pasa al constructor, y por eso los
`COPY` solo pueden copiar cosas de ahí dentro. `--no-cache` rehace todas las capas,
`--pull` vuelve a bajar la imagen base y `--build-arg` pasa una variable al build.

`docker run` crea y arranca un contenedor desde una imagen. `docker ps` lista los que
están corriendo y `docker ps -a` incluye los parados. `docker logs` muestra lo que el
contenedor escribe por terminal. `docker exec -it nombre bash` entra dentro de un
contenedor vivo. `docker stop` y `docker start` paran y arrancan uno existente.
`docker rm` borra el contenedor y `docker rmi` borra la imagen. `docker images` y
`docker image ls` listan las imágenes guardadas, y `docker system df` muestra cuánto
ocupan imágenes, contenedores, volúmenes y caché.

### Redes y nombres

Una red bridge definida por el usuario, como `inception_net`, da DNS interno: los
contenedores se encuentran por nombre de servicio y no por IP. Eso es lo que permite
escribir `fastcgi_pass wordpress:9000` y `DB_HOST=mariadb` sin fijar direcciones. La
red por defecto de Docker no ofrece ese DNS por nombre, y `network: host` ni siquiera
aísla.

### PID 1 y por qué no vale `tail -f`

El proceso principal de un contenedor es su PID 1 y tiene responsabilidades propias:
recibir señales y recoger a los procesos hijos. Un `tail -f` o un `while true` como
entrypoint mantiene el contenedor "vivo" sin que el servicio real esté corriendo, y
además ignora las señales de parada. Por eso los scripts de este proyecto terminan con
`exec` sobre el demonio real: el contenedor vive porque vive el servicio, no porque
haya un bucle dando vueltas.

## Bonus (pendiente)

La parte obligatoria está terminada y verificada; el bonus solo se evalúa si lo
obligatorio funciona sin fallos, así que se aborda después. La lista del enunciado es
Redis como caché de WordPress, un servidor FTP apuntando al volumen de WordPress, un
sitio estático en un lenguaje que no sea PHP, Adminer y un servicio propio que haya
que justificar en la defensa. Cada servicio adicional necesita su propio Dockerfile y
su propio contenedor, y puede abrir los puertos que necesite.

## Recursos

- Enunciado del proyecto Inception de 42, versión 5.4.
- Documentación oficial de Docker: https://docs.docker.com/
- Documentación oficial de Docker Compose: https://docs.docker.com/compose/
- Referencia del Dockerfile: https://docs.docker.com/reference/dockerfile/
- Buenas prácticas para escribir Dockerfiles: https://docs.docker.com/build/building/best-practices/
- Documentación oficial de Debian: https://www.debian.org/doc/
- Documentación de NGINX: https://nginx.org/en/docs/
- Documentación de PHP-FPM: https://www.php.net/manual/en/install.fpm.php
- Documentación de MariaDB: https://mariadb.com/kb/en/documentation/
- Documentación de WordPress: https://wordpress.org/documentation/
- Documentación de OpenSSL: https://docs.openssl.org/

## Uso de IA

La IA se usó como ayuda de estudio y de planificación, no como sustituto del trabajo.
En concreto, se empleó para interpretar el enunciado y descomponerlo en issues, para
contrastar conceptos de Docker (imágenes frente a contenedores, volúmenes frente a
bind mounts, redes definidas por el usuario, PID 1), para revisar la redacción de la
documentación y para depurar errores concretos a partir de los mensajes de los logs.

Todo lo que la IA propuso se revisó, se probó en la máquina virtual y se entendió antes
de incorporarlo al repositorio. Las pruebas de este documento son las que se
ejecutaron de verdad en la VM, y los resultados que se citan son los que devolvieron.
Cualquier explicación o sugerencia generada que no se haya podido verificar se ha
dejado fuera o se ha marcado como pendiente.
