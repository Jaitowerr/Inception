*This project has been created as part of the 42 curriculum by aitorres.*

# Inception

## Índice

1. [Descripción](#1-descripción)
2. [Instrucciones](#2-instrucciones)
3. [Recursos y uso de IA](#3-recursos-y-uso-de-ia)
4. [Descripción del proyecto y decisiones de diseño](#4-descripción-del-proyecto-y-decisiones-de-diseño)
5. [Apuntes de Docker](#5-apuntes-de-docker)
6. [Estructura del repositorio](#6-estructura-del-repositorio)
7. [MariaDB, archivo por archivo](#7-mariadb-archivo-por-archivo)
8. [WordPress, archivo por archivo](#8-wordpress-archivo-por-archivo)
9. [NGINX, archivo por archivo](#9-nginx-archivo-por-archivo)
10. [Docker Compose: cómo se une todo](#10-docker-compose-cómo-se-une-todo)
11. [Makefile](#11-makefile)
12. [Funcionamiento completo](#12-funcionamiento-completo)
13. [Cómo desarrollamos el proyecto](#13-cómo-desarrollamos-el-proyecto)
14. [Verificaciones](#14-verificaciones)
15. [Problemas que encontramos](#15-problemas-que-encontramos)
16. [Preguntas para la defensa](#16-preguntas-para-la-defensa)
17. [Chuleta de comandos](#17-chuleta-de-comandos)

---

## 1. Descripción

Inception es un proyecto de administración de sistemas. El objetivo es montar, dentro de una máquina virtual, una infraestructura pequeña y segura con Docker Compose, donde cada servicio se ejecuta en su propio contenedor y cada imagen se construye con un Dockerfile propio.

| Servicio | Qué hace | Puerto | ¿Accesible desde fuera? |
|---|---|---|---|
| `nginx` | Servidor web y único punto de entrada, con TLS 1.2/1.3 | 443 | Sí |
| `wordpress` | WordPress ejecutado por PHP-FPM | 9000 | No |
| `mariadb` | Base de datos de WordPress | 3306 | No |

Además hay:

- Una red Docker dedicada (`inception_net`).
- Un volumen nombrado para la base de datos (`mariadb_data`).
- Un volumen nombrado para los archivos de la web (`wordpress_data`).
- Los datos de ambos quedan bajo `/home/aitorres/data` en la máquina virtual.

---

## 2. Instrucciones

### 2.1 Requisitos

- Máquina virtual con Debian (usamos Debian 13 en VirtualBox).
- Docker Engine y el plugin Docker Compose.
- `make` y `git`.
- Un archivo `srcs/.env` creado a mano (no está en Git).

### 2.2 Configurar dónde guarda Docker los datos

El subject pide que los datos de los volúmenes estén en `/home/login/data`. Lo conseguimos cambiando la carpeta de datos de Docker (`data-root`). **Este paso se hace en la máquina, no está en el repositorio**, así que hay que repetirlo en cada VM nueva y antes del primer `make`.

```bash
sudo systemctl stop docker docker.socket
sudo mkdir -p /home/aitorres/data/docker
sudo nano /etc/docker/daemon.json
```

Contenido de `/etc/docker/daemon.json`:

```json
{
  "data-root": "/home/aitorres/data/docker"
}
```

```bash
sudo systemctl start docker
docker info --format '{{.DockerRootDir}}'   # /home/aitorres/data/docker
```

### 2.3 Crear el archivo `.env`

Crea `srcs/.env` con estas variables y tus propios valores:

```env
MYSQL_ROOT_PASSWORD=<contraseña_de_root>
MYSQL_DATABASE=wordpress
MYSQL_USER=<usuario_de_la_base_de_datos>
MYSQL_PASSWORD=<contraseña_de_ese_usuario>
```

Y comprueba que Git lo ignora:

```bash
echo "srcs/.env" >> .gitignore        # solo si no estaba ya
git check-ignore -v srcs/.env         # debe mostrar la regla que lo ignora
```

### 2.4 Configurar el dominio

El dominio es `aitorres.42.fr` y debe apuntar a la máquina donde corre el proyecto.

Dentro de la VM:

```bash
echo "127.0.0.1 aitorres.42.fr" | sudo tee -a /etc/hosts
```

Para entrar desde el navegador de Windows (VirtualBox en modo NAT):

1. En VirtualBox, en el reenvío de puertos, añade una regla: puerto anfitrión 443 → puerto invitado 443.
2. En Windows, como administrador, añade `127.0.0.1 aitorres.42.fr` a `C:\Windows\System32\drivers\etc\hosts`.

### 2.5 Construir, arrancar y parar

Desde la raíz del repositorio:

```bash
make          # construye las imágenes y arranca todo
make ps       # estado de los contenedores
make logs     # registros en tiempo real (Ctrl+C para salir)
make down     # para y elimina contenedores y red; conserva los datos
make reset    # además BORRA los volúmenes y todos los datos
```

### 2.6 Primera instalación de WordPress

Con los volúmenes vacíos, WordPress muestra su instalador en `https://aitorres.42.fr`:

1. Acepta el aviso del certificado autofirmado.
2. Elige idioma (español) y título (`Inception`).
3. Crea el administrador. Su nombre **no puede contener** `admin` ni `administrator`. El nuestro es `nimda_wp`.
4. En *Usuarios → Añadir nuevo*, crea el segundo usuario: `aitorres_wd`, con perfil Suscriptor.

Estos datos quedan guardados en los volúmenes, no en el repositorio.

### 2.7 Acceso

- Sitio web: `https://aitorres.42.fr`
- Panel de administración: `https://aitorres.42.fr/wp-admin`

---

## 3. Recursos y uso de IA

### Documentación

- Enunciado del proyecto Inception de 42.
- [Documentación de Docker](https://docs.docker.com/)
- [Referencia de Dockerfile](https://docs.docker.com/reference/dockerfile/)
- [Documentación de Docker Compose](https://docs.docker.com/compose/)
- [Documentación de Debian](https://www.debian.org/doc/)
- [Documentación de NGINX](https://nginx.org/en/docs/)
- [Base de conocimiento de MariaDB](https://mariadb.com/kb/en/documentation/)
- [Configuración de PHP-FPM](https://www.php.net/manual/es/install.fpm.configuration.php)
- [Documentación para desarrolladores de WordPress](https://developer.wordpress.org/)

### Uso de IA

La IA se usó para:

- **Planificación:** interpretar el enunciado y dividir el trabajo en issues.
- **Aprendizaje:** explicar Docker, Dockerfiles, redes, volúmenes, PID 1 y los scripts de shell.
- **Código y configuración:** ayudar a escribir y comentar los Dockerfiles, los scripts de inicialización, los archivos de configuración de MariaDB, PHP-FPM y NGINX, el `docker-compose.yml` y el `Makefile`.
- **Depuración:** diagnosticar los errores descritos en la sección 15.
- **Documentación:** redactar y organizar este README, `USER_DOC.md` y `DEV_DOC.md`.

Todo el contenido generado debe revisarse, probarse y entenderse antes de incorporarlo al proyecto.

---

## 4. Descripción del proyecto y decisiones de diseño

### 4.1 Uso de Docker

Docker empaqueta cada aplicación con sus dependencias en un contenedor aislado. En este proyecto cada servicio tiene su Dockerfile, que construye su imagen, y `docker-compose.yml` describe cómo se arrancan juntas: red, volúmenes, variables, puertos y reinicio. El `Makefile` es la puerta de entrada a todo.

Las fuentes incluidas son los tres Dockerfiles, sus archivos de configuración (`conf/`), sus scripts de arranque (`tools/`), el archivo de Compose y el Makefile. WordPress no está en el repositorio: el script lo descarga de `wordpress.org` en el primer arranque.

### 4.2 Decisiones principales

| Decisión | Motivo |
|---|---|
| Base `debian:bookworm` | Es la penúltima versión estable de Debian (la estable es Debian 13, trixie), como pide el subject |
| Un servicio por contenedor | Se pueden reconstruir, reiniciar y depurar por separado |
| Etiqueta `1.0`, nunca `latest` | El subject prohíbe `latest` y así sabemos qué versión se ejecuta |
| PHP-FPM por TCP en el 9000 | Un socket Unix no es accesible desde otro contenedor sin compartir carpeta |
| `exec` al final de los scripts | El servidor queda como PID 1 y recibe las señales de parada |
| Esperas con límite de intentos | El subject prohíbe los bucles infinitos |
| `restart: always` | Los contenedores deben recuperarse de una caída |
| `data-root` en `/home/aitorres/data/docker` | Los volúmenes nombrados quedan bajo `/home/aitorres/data` sin usar bind mounts |

### 4.3 Máquina virtual vs Docker

| | Máquina virtual | Contenedor Docker |
|---|---|---|
| Qué virtualiza | El hardware; cada VM lleva su sistema operativo | El sistema operativo; comparte el kernel del host |
| Tamaño | Gigabytes | Decenas o cientos de megabytes |
| Arranque | Decenas de segundos o minutos | Segundos o menos |
| Aislamiento | Más fuerte | Basado en *namespaces* y *cgroups* del kernel |
| Uso típico | Ejecutar otro sistema operativo completo | Empaquetar y desplegar aplicaciones |

Aquí se usan los dos: la VM es el entorno exigido y dentro de ella los contenedores separan los servicios.

### 4.4 Secrets vs variables de entorno

| | Variables de entorno | Docker secrets |
|---|---|---|
| Cómo llegan | Como variables del proceso | Como archivos en `/run/secrets/<nombre>` |
| Visibilidad | Aparecen en `docker inspect` | No aparecen en `docker inspect` |
| Complejidad | Muy sencilla | Los scripts tienen que leer archivos |
| Para qué | Configuración general | Contraseñas, claves y tokens |

**Lo que usa este proyecto:** variables de entorno desde `srcs/.env`, que está fuera de Git. El subject obliga a usar `.env` y *recomienda* secrets. Los secrets serían una mejora de seguridad.

### 4.5 Red Docker vs red del host

| | Red Docker dedicada | `network: host` |
|---|---|---|
| Aislamiento | Cada contenedor tiene su IP y sus puertos | El contenedor usa la red de la máquina |
| Nombres | DNS interno: `mariadb`, `wordpress` | No hay DNS entre servicios |
| Puertos | Solo se publica lo que se indica en `ports:` | Todo lo que escucha queda expuesto |
| En este proyecto | Obligatoria | Prohibida (igual que `links` y `--link`) |

### 4.6 Volúmenes Docker vs bind mounts

| | Volumen nombrado | Bind mount |
|---|---|---|
| Quién gestiona la ruta | Docker | Tú, indicando una ruta del host |
| Sintaxis | `mariadb_data:/var/lib/mysql` | `/ruta/host:/var/lib/mysql` |
| Portabilidad | Alta | Depende de la estructura del host |
| Inicialización | Si está vacío, copia el contenido de la imagen | La carpeta del host tapa la de la imagen |
| En este proyecto | Obligatorio para los dos almacenamientos | Prohibido para ellos |

---

## 5. Apuntes de Docker

### 5.1 Conceptos básicos

| Concepto | Qué es | Analogía |
|---|---|---|
| Dockerfile | Texto con las instrucciones para construir una imagen | La receta |
| Imagen | Plantilla inmutable: sistema base, programas y configuración | El molde |
| Contenedor | Instancia de una imagen, en marcha o parada | La pieza hecha con el molde |
| Volumen | Almacenamiento independiente del contenedor | El almacén aparte |
| Red | Canal por el que se comunican los contenedores | El cableado |
| Caché de build | Capas guardadas de construcciones anteriores | Trabajo que no se repite |

- De una imagen pueden salir muchos contenedores.
- Al borrar un contenedor se pierde lo que no esté en un volumen.
- La caché no es persistencia: solo acelera las construcciones.

### 5.2 Instrucciones de un Dockerfile

| Instrucción | Para qué sirve |
|---|---|
| `FROM` | Imagen base. Normalmente es la primera |
| `RUN` | Ejecuta un comando **al construir** |
| `COPY` | Copia archivos del contexto de build a la imagen |
| `ADD` | Como `COPY`, pero además descomprime tar locales y admite URL |
| `ENV` | Variable de entorno que queda en la imagen (nunca contraseñas) |
| `ARG` | Variable disponible solo al construir (tampoco contraseñas) |
| `WORKDIR` | Carpeta de trabajo |
| `USER` | Usuario con el que se ejecuta lo siguiente |
| `EXPOSE` | Documenta el puerto. **No lo publica** |
| `VOLUME` | Declara un punto de montaje |
| `ENTRYPOINT` | Programa principal al arrancar el contenedor |
| `CMD` | Comando por defecto, o argumentos del `ENTRYPOINT` |

**`RUN` vs `CMD`/`ENTRYPOINT`:** `RUN` ocurre al construir la imagen; los otros dos, al arrancar el contenedor.

**Forma exec y forma shell:**

```dockerfile
CMD ["nginx", "-g", "daemon off;"]   # exec: nginx es PID 1
CMD nginx -g "daemon off;"           # shell: se ejecuta a través de /bin/sh -c
```

La forma exec es la recomendada porque las señales llegan al programa.

**Capas y caché:** `RUN`, `COPY` y `ADD` crean capas. Si cambia algo en un paso, se reconstruye ese paso y todos los siguientes. Por eso se instalan primero los paquetes y se copian después nuestros archivos. Se encadena `apt-get update && apt-get install` para no instalar con una lista de paquetes antigua.

### 5.3 PID 1 y demonios

- El primer proceso de un contenedor es el PID 1. Cuando termina, el contenedor se detiene.
- `docker stop` envía una señal de parada (`SIGTERM` por defecto) al PID 1 y, si no termina a tiempo, `SIGKILL`.
- Un demonio normal se va a segundo plano. En un contenedor eso haría que el proceso principal terminara, así que se ejecuta en primer plano: `daemon off;` (NGINX), `-F` (PHP-FPM), `mysqld` (MariaDB).
- Están prohibidos los trucos como `tail -f`, `sleep infinity`, `while true` o dejar un `bash` abierto.

### 5.4 `docker build`

```bash
docker build -t nombre:etiqueta ruta/
```

La ruta final es el **contexto de build**: `COPY` solo puede copiar archivos que estén dentro.

| Opción | Para qué sirve |
|---|---|
| `-t` | Nombre y etiqueta de la imagen |
| `-f` | Usar un Dockerfile con otro nombre o ubicación |
| `--no-cache` | Reconstruir todo desde cero |
| `--pull` | Volver a descargar la imagen base |
| `--build-arg K=V` | Pasar un `ARG` |
| `--progress=plain` | Ver la salida completa de la construcción |

### 5.5 `docker run`

Crea **y** arranca un contenedor a partir de una imagen.

| Opción | Para qué sirve |
|---|---|
| `-d` | En segundo plano |
| `--name` | Nombre del contenedor |
| `-p 443:443` | Publica un puerto (host:contenedor) |
| `-e CLAVE=valor` | Variable de entorno |
| `--env-file` | Variables desde un archivo |
| `-v volumen:/ruta` | Monta un volumen |
| `--network` | Conecta a una red |
| `--restart` | Política de reinicio |
| `-it` | Terminal interactiva |
| `--rm` | Borra el contenedor al terminar |
| `--entrypoint` | Sustituye el `ENTRYPOINT` |

`docker run` crea un contenedor nuevo; `docker start` arranca uno que ya existe; `docker exec` ejecuta un comando dentro de uno que está en marcha.

### 5.6 Políticas de reinicio

| Política | Comportamiento |
|---|---|
| `no` | Nunca reinicia (por defecto) |
| `on-failure` | Reinicia si sale con error |
| `always` | Reinicia siempre. Si lo paras a mano, vuelve al reiniciarse Docker |
| `unless-stopped` | Como `always`, pero respeta la parada manual |

### 5.7 Docker Compose

Compose describe en un archivo YAML todos los servicios, redes y volúmenes, y los gestiona juntos.

| Comando | Qué hace |
|---|---|
| `up -d --build` | Construye y arranca en segundo plano |
| `build` | Solo construye |
| `down` | Elimina contenedores y red |
| `down -v` | Además elimina los volúmenes |
| `ps` | Estado |
| `logs -f` | Registros en directo |
| `exec servicio cmd` | Ejecuta un comando dentro del servicio |
| `stop` / `start` / `restart` | Parar, arrancar o reiniciar sin recrear |
| `config` | Muestra el archivo ya resuelto (**incluye las contraseñas**) |

| Clave del YAML | Para qué sirve |
|---|---|
| `services` | Lista de contenedores |
| `build` | Carpeta con el Dockerfile |
| `image` | Nombre de la imagen resultante |
| `restart` | Política de reinicio |
| `depends_on` | Orden de arranque (no espera a que el servicio esté listo) |
| `environment` | Variables que recibe el contenedor |
| `env_file` | Archivo de variables para el contenedor |
| `volumes` | Montajes |
| `ports` | Puertos publicados |
| `networks` | Redes |
| `secrets` | Archivos confidenciales |

---

## 6. Estructura del repositorio

```text
.
├── Makefile
├── README.md
├── USER_DOC.md
├── DEV_DOC.md
├── .gitignore
└── srcs/
    ├── .env                      (local, NO está en Git)
    ├── docker-compose.yml
    └── requirements/
        ├── mariadb/
        │   ├── Dockerfile
        │   ├── conf/60-override.cnf
        │   └── tools/init-mariadb.sh
        ├── wordpress/
        │   ├── Dockerfile
        │   ├── conf/www.conf
        │   └── tools/init-wordpress.sh
        └── nginx/
            ├── Dockerfile
            └── conf/inception.conf
```

- `Dockerfile`: construye la imagen.
- `conf/`: configuración del programa.
- `tools/`: scripts que se ejecutan al arrancar.

---

## 7. MariaDB, archivo por archivo

### 7.1 `Dockerfile`

1. `FROM debian:bookworm`: base Debian 12.
2. `RUN`: instala `mariadb-server` sin paquetes recomendados y limpia las listas de apt.
3. `rm -rf /var/lib/mysql && mkdir && chown`: al instalar, Debian ya crea una base de datos en esa carpeta. La vaciamos para que el script pueda detectar un volumen nuevo y para que el volumen no herede esos datos.
4. `COPY`: añade nuestra configuración y el script de arranque.
5. `chmod +x`: da permiso de ejecución al script.
6. `EXPOSE 3306`: documenta el puerto.
7. `ENTRYPOINT`: ejecuta el script al arrancar.

### 7.2 `conf/60-override.cnf`

| Línea | Efecto |
|---|---|
| `[mysqld]` | Sección del servidor |
| `bind-address = 0.0.0.0` | Acepta conexiones de otros contenedores (Debian trae `127.0.0.1`) |
| `port = 3306` | Puerto estándar |
| `skip-name-resolve` | No resuelve nombres de los clientes; los permisos se comprueban por IP |

MariaDB lee los archivos de `mariadb.conf.d/` en orden, y el último que define un valor gana. Por eso empieza por `60-`: se carga después de `50-server.cnf`.

Escuchar en `0.0.0.0` no lo expone a internet, porque Compose no publica el 3306.

### 7.3 `tools/init-mariadb.sh`

1. `#!/bin/sh` y `set -e`: se detiene al primer error.
2. `: "${VARIABLE:?mensaje}"`: si falta una variable, muestra el mensaje y termina.
3. Crea `/run/mysqld` (donde irá el socket) y se lo asigna al usuario `mysql`.
4. `if [ ! -d "$DATA_DIR/mysql" ]`: si no existe la carpeta interna, es el **primer arranque**:
   - `mariadb-install-db` crea las tablas del sistema.
   - Arranca un servidor **temporal** en segundo plano con `--skip-networking` (solo socket local).
   - Espera con `mariadb-admin ping`, máximo 30 intentos de 1 segundo.
   - Con un *heredoc* ejecuta el SQL: contraseña de root, base de datos, usuario y permisos.
   - Apaga el servidor temporal ordenadamente.
5. `exec mysqld --user=mysql`: arranca el servidor definitivo como PID 1.

| Sentencia SQL | Qué hace |
|---|---|
| `ALTER USER 'root'@'localhost' IDENTIFIED BY ...` | Pone contraseña a root |
| `CREATE DATABASE IF NOT EXISTS ...` | Crea la base de datos en `utf8mb4` |
| `CREATE USER ... '@'%'` | Crea el usuario; `%` permite conectar desde otro host |
| `GRANT ALL PRIVILEGES ON base.*` | Permisos solo sobre esa base |
| `FLUSH PRIVILEGES` | Recarga los permisos |

**Importante:** las contraseñas del `.env` solo se aplican en el primer arranque. Cambiarlas después no cambia la base de datos.

---

## 8. WordPress, archivo por archivo

### 8.1 `Dockerfile`

Instala sobre `debian:bookworm`:

| Paquete | Para qué |
|---|---|
| `php-fpm` | Ejecuta el código PHP (PHP 8.2) |
| `php-mysql` | Conexión con MariaDB |
| `php-curl`, `php-gd`, `php-mbstring`, `php-xml`, `php-zip` | Extensiones que usa WordPress |
| `curl`, `ca-certificates` | Descargas por HTTPS |

Después copia `www.conf` y el script, documenta el puerto 9000 y define el `ENTRYPOINT`. No lleva NGINX, como exige el subject.

### 8.2 `conf/www.conf`

| Directiva | Significado |
|---|---|
| `[www]` | Nombre del *pool* de procesos |
| `user` / `group = www-data` | Los *workers* no se ejecutan como root |
| `listen = 0.0.0.0:9000` | Escucha por TCP para que NGINX pueda llegar |
| `pm = dynamic` | El número de *workers* varía con la carga |
| `pm.max_children = 5` | Máximo de peticiones simultáneas |
| `pm.start_servers = 2` | *Workers* al arrancar |
| `pm.min_spare_servers = 1` | Mínimo de *workers* libres |
| `pm.max_spare_servers = 3` | Máximo de *workers* libres |

En los archivos de PHP los comentarios se escriben con `;`.

**¿Qué es PHP-FPM?** *FastCGI Process Manager*. NGINX no ejecuta PHP: le pasa la petición a PHP-FPM mediante el protocolo FastCGI y recibe el resultado.

### 8.3 `tools/init-wordpress.sh`

1. Comprueba `DB_NAME`, `DB_USER`, `DB_PASSWORD` y `DB_HOST`.
2. Si no existe `wp-settings.php`, descarga una versión fija de WordPress y la descomprime en `/var/www/wordpress`.
3. Si no existe `wp-config.php`, descarga las *salts* (claves que protegen sesiones y cookies) y genera el archivo.
4. `chown -R www-data:www-data`: permite que WordPress escriba (subidas, plugins).
5. Espera a MariaDB intentando conectar desde PHP, máximo 30 intentos cada 2 segundos.
6. `exec php-fpm8.2 -F`: PHP-FPM en primer plano como PID 1.

`wp-config.php` contiene la contraseña de la base de datos, pero se genera al arrancar y vive en el volumen: no está en la imagen ni en Git.

---

## 9. NGINX, archivo por archivo

### 9.1 `Dockerfile`

1. Instala `nginx` y `openssl`.
2. Genera un certificado autofirmado:

| Opción de `openssl` | Significado |
|---|---|
| `req -x509` | Certificado autofirmado, sin autoridad certificadora |
| `-nodes` | Clave sin contraseña, para que NGINX arranque solo |
| `-newkey rsa:2048` | Clave RSA nueva de 2048 bits |
| `-days 365` | Válido un año desde que se construye la imagen |
| `-subj "/CN=aitorres.42.fr"` | Nombre del dominio |
| `-keyout` / `-out` | Rutas de la clave y del certificado |

3. Copia `inception.conf` y elimina el sitio por defecto (que escucha en el 80).
4. `CMD ["nginx", "-g", "daemon off;"]`: NGINX en primer plano.

### 9.2 `conf/inception.conf`

| Directiva | Significado |
|---|---|
| `listen 443 ssl` | HTTPS en el 443 |
| `server_name aitorres.42.fr` | Dominio atendido |
| `ssl_certificate` / `ssl_certificate_key` | Certificado y clave |
| `ssl_protocols TLSv1.2 TLSv1.3` | Solo las versiones permitidas |
| `root /var/www/wordpress` | Carpeta de la web (volumen compartido) |
| `index index.php index.html` | Archivo por defecto |
| `try_files $uri $uri/ /index.php?$args` | Busca el archivo o la carpeta; si no, lo gestiona WordPress |
| `location ~ \.php$` | Peticiones que terminan en `.php` |
| `include fastcgi_params` | Parámetros FastCGI estándar |
| `fastcgi_param SCRIPT_FILENAME` | Ruta del PHP que hay que ejecutar |
| `fastcgi_pass wordpress:9000` | Envía la petición al contenedor `wordpress` |

**¿Qué es TLS?** El protocolo que cifra HTTPS. Al ser autofirmado, el navegador avisa de que no conoce a quien firma, pero la conexión va cifrada igual.

---

## 10. Docker Compose: cómo se une todo

Archivo `srcs/docker-compose.yml`.

| Servicio | `build` | `image` | `depends_on` | `volumes` | `ports` |
|---|---|---|---|---|---|
| `mariadb` | `./requirements/mariadb` | `mariadb:1.0` | — | `mariadb_data:/var/lib/mysql` | — |
| `wordpress` | `./requirements/wordpress` | `wordpress:1.0` | `mariadb` | `wordpress_data:/var/www/wordpress` | — |
| `nginx` | `./requirements/nginx` | `nginx:1.0` | `wordpress` | `wordpress_data:/var/www/wordpress:ro` | `443:443` |

Los tres tienen `restart: always` y están en `inception_net`. `:ro` significa solo lectura.

### Recorrido de las variables

```text
srcs/.env
   │  Compose lo lee solo (está junto al docker-compose.yml)
   ▼
${MYSQL_PASSWORD} en docker-compose.yml
   │
   ├──► mariadb:    MYSQL_PASSWORD ──► init-mariadb.sh   (crea el usuario)
   └──► wordpress:  DB_PASSWORD    ──► init-wordpress.sh (escribe wp-config.php)
```

`DB_HOST: mariadb` es el nombre del servicio: el DNS interno de Docker lo traduce a la IP del contenedor.

La sintaxis `${VAR:?mensaje}` hace que Compose se detenga si falta la variable.

### Nombres reales

Compose antepone el nombre del proyecto, que aquí es la carpeta `srcs`:

| En el archivo | En Docker |
|---|---|
| `mariadb_data` | `srcs_mariadb_data` |
| `wordpress_data` | `srcs_wordpress_data` |
| `inception_net` | `srcs_inception_net` |
| servicio `nginx` | contenedor `srcs-nginx-1` |

---

## 11. Makefile

| Target | Ejecuta | Resultado |
|---|---|---|
| `all` (por defecto) | `up` | `make` lo arranca todo |
| `up` | `up -d --build` | Construye y arranca |
| `build` | `build` | Solo construye |
| `down` | `down` | Elimina contenedores y red |
| `re` | `down` + `up -d --build` | Recrea conservando datos |
| `ps` | `ps` | Estado |
| `logs` | `logs -f` | Registros |
| `reset` | `down -v` | **Borra los datos** |
| `help` | — | Ayuda |

- `COMPOSE = docker compose -f srcs/docker-compose.yml` evita repetir el comando.
- `.PHONY` indica que los targets no son archivos.
- `@` delante de una línea evita que Make la imprima.
- `INTRO` es una variable de varias líneas (`define`) con el rótulo de inicio.
- `re` reconstruye usando la caché: no empieza de cero.

---

## 12. Funcionamiento completo

```text
Navegador
    |
    |  HTTPS :443
    v
+---------------- Máquina virtual Debian ----------------+
|                                                        |
|  +-------------- red inception_net -----------------+  |
|  |                                                  |  |
|  |  [nginx] --:9000--> [wordpress] --:3306--> [mariadb] |
|  |     |                    |                    |  |  |
|  +-----|--------------------|--------------------|--+  |
|        |                    |                    |     |
|        +--> wordpress_data <+             mariadb_data |
|            (ro en nginx)                               |
|                                                        |
|  Ruta: /home/aitorres/data/docker/volumes/             |
+--------------------------------------------------------+
```

### Qué pasa al ejecutar `make`

1. Make llama a `docker compose up -d --build`.
2. Compose lee `srcs/.env` y construye las tres imágenes.
3. Crea la red y los volúmenes si no existen.
4. Arranca `mariadb`, que inicializa la base de datos si el volumen está vacío.
5. Arranca `wordpress`, que descarga y configura si hace falta y espera a MariaDB.
6. Arranca `nginx` y publica el 443.

### Qué pasa al visitar la web

1. El navegador resuelve `aitorres.42.fr` y abre una conexión TLS con NGINX.
2. Si pide una imagen, CSS o JavaScript, NGINX lo sirve desde el volumen.
3. Si pide PHP, NGINX lo envía a `wordpress:9000`.
4. PHP-FPM ejecuta WordPress, que consulta `mariadb:3306`.
5. La respuesta vuelve por el mismo camino.

### Persistencia

| Acción | ¿Se conservan los datos? |
|---|---|
| Reiniciar la VM | Sí |
| `make down` + `make` | Sí |
| `make re` | Sí |
| `make reset` | **No** |

---

## 13. Cómo desarrollamos el proyecto

### 13.1 Método de trabajo

Una rama por issue, Pull Request en GitHub y *merge* a `main`.

| Paso | Tarea |
|---|---|
| 1 | Instalar Debian en VirtualBox |
| 2 | Preparar el repositorio y la estructura |
| 3 | Instalar y comprobar Docker y Compose |
| 4 | Diseñar red, servicios y volúmenes |
| 5 | Crear MariaDB y probarlo solo |
| 6 | Crear WordPress y conectarlo con MariaDB |
| 7 | Crear NGINX con TLS |
| 8 | Unirlo todo con Docker Compose |
| 9 | Configurar `.env` y `.gitignore` |
| 10 | Crear el Makefile |
| 11 | Configurar el dominio, instalar WordPress y crear usuarios |
| 12 | Verificar persistencia y documentar |

Primero probamos cada servicio a mano con `docker build` y `docker run`; después pasamos todo a Compose.

### 13.2 Instalación de la máquina virtual

1. Descargar la ISO *netinst* de Debian 13 y comprobar su integridad:

```bash
sha512sum debian-13.8.0-amd64-netinst.iso
```

El resultado debe coincidir con el publicado en el archivo `SHA512SUMS` de [cdimage.debian.org](https://cdimage.debian.org/debian-cd/current/amd64/iso-cd/SHA512SUMS).

2. Crear la VM: Debian 64 bits, 4 GB de RAM, 2 procesadores, 20 GB de disco, EFI desactivado, sin instalación desatendida.
3. Instalar en modo texto: sin dominio ni proxy, mirror `deb.debian.org`, particionado guiado en una sola partición.
4. En la selección de software, solo **SSH server** y **utilidades estándar**.
5. Instalar GRUB en `/dev/sda` y retirar la ISO antes de reiniciar.
6. En VirtualBox, reenviar el puerto 2222 del anfitrión al 22 de la VM y conectar:

```bash
ssh -p 2222 aitorres@127.0.0.1
```

### 13.3 Instalación de Docker

Desde el repositorio oficial de Docker:

```bash
sudo apt update
sudo apt install -y ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
sudo usermod -aG docker aitorres
```

Cerrar la sesión, volver a entrar y comprobar:

```bash
docker --version
docker compose version
docker run hello-world
```

Versiones usadas: Docker Engine 29.10.1 y Docker Compose v5.8.1. `hello-world` solo sirve para probar la instalación; no forma parte del proyecto.

También instalamos las herramientas del proyecto:

```bash
sudo apt install -y make git
```

---

## 14. Verificaciones

En estos comandos, `dc` es un atajo:

```bash
alias dc='docker compose -f srcs/docker-compose.yml'
```

| Qué comprobar | Comando | Resultado esperado |
|---|---|---|
| Contenedores | `make ps` | Los tres en `Up` |
| Imágenes | `docker image ls` | `nginx`, `wordpress` y `mariadb` con `1.0` |
| Red | `docker network ls` | `srcs_inception_net` |
| Volúmenes | `docker volume ls` | `srcs_mariadb_data`, `srcs_wordpress_data` |
| Ruta de los datos | `docker volume inspect srcs_mariadb_data` | Bajo `/home/aitorres/data` |
| Puertos | `dc ps` | Solo `nginx` publica el 443 |
| HTTPS | `curl -kI https://aitorres.42.fr` | Respuesta correcta |
| HTTP cerrado | `curl http://aitorres.42.fr` | Falla la conexión |
| TLS 1.3 | `openssl s_client -connect aitorres.42.fr:443 -tls1_3` | Conecta |
| TLS 1.1 | `openssl s_client -connect aitorres.42.fr:443 -tls1_1` | Falla |
| PID 1 | `dc exec nginx cat /proc/1/cmdline` | El proceso de NGINX |

### Usuarios de WordPress en la base de datos

```bash
dc exec mariadb mariadb -u root -p
```

```sql
SHOW DATABASES;
USE wordpress;
SHOW TABLES;
SELECT ID, user_login FROM wp_users;
```

### Reinicio tras una caída

`docker kill` y `docker stop` cuentan como parada manual y no disparan el reinicio inmediato. Para simular una caída real, mata el proceso desde la VM:

```bash
sudo kill -9 $(docker inspect -f '{{.State.Pid}}' srcs-nginx-1)
make ps      # el contenedor vuelve a estar Up
```

### Persistencia

1. Publica una entrada en WordPress.
2. `sudo reboot`.
3. Vuelve a entrar y comprueba que la entrada sigue ahí.

### Seguridad del repositorio

```bash
git ls-files | grep -E '\.env|clave|token|secret'
git log --all --oneline -- srcs/.env
git log --all -p | grep -nE 'ghp_|PASSWORD=.+'
```

Los dos primeros no deben mostrar nada. En el tercero solo pueden aparecer ejemplos sin valores reales.

---

## 15. Problemas que encontramos

| Síntoma | Causa | Solución |
|---|---|---|
| `tar: /var/www: Cannot open` | La carpeta no existía | `mkdir -p /var/www` antes de extraer |
| `unexpected END_OF_LINE` en `www.conf` | Comentarios con `#` en un archivo de PHP | Usar `;` |
| `Access denied for user` | La contraseña enviada no era la guardada | Revisar el `.env`; recordar que solo se aplica en el primer arranque |
| MariaDB no se inicializaba | Debian ya había creado datos al instalar | Vaciar `/var/lib/mysql` en el Dockerfile |
| Fallaba al arrancar por segunda vez | El script repetía la inicialización | Meterla dentro del `if` |
| `Exited (255)` tras apagar | La VM se apagó con los contenedores en marcha | `restart: always` |
| WordPress se descargaba en cada contenedor nuevo | No había volumen | Volumen `wordpress_data` |
| Un cambio no se aplicaba | La imagen es una foto del momento del build | `git pull` y reconstruir |
| Error 500 en WordPress | Faltaba cargar `wp-settings.php` en `wp-config.php` | Añadir `ABSPATH` y `require_once` |

Para ver el contenido exacto de un archivo dentro de una imagen:

```bash
docker run --rm --entrypoint cat wordpress:1.0 -A /etc/php/8.2/fpm/pool.d/www.conf
```

`$` es un fin de línea normal; `^M$` indica fin de línea de Windows.

---

## 16. Preguntas para la defensa

**¿Diferencia entre imagen y contenedor?** La imagen es la plantilla inmutable; el contenedor es una instancia de ella.

**¿Por qué no usar la imagen oficial de nginx o wordpress?** El subject lo prohíbe: solo se permite descargar la base Debian o Alpine.

**¿Qué hace Docker Compose que no haga `docker run`?** Define todos los servicios en un archivo y los gestiona juntos, con su red y volúmenes.

**¿Cómo encuentra WordPress a MariaDB?** Por el nombre del servicio, mediante el DNS interno de la red Docker.

**¿Para qué sirve `exec`?** Sustituye el script por el servidor, que pasa a ser PID 1.

**¿`depends_on` espera a que MariaDB esté lista?** No, solo ordena el arranque. Por eso el script de WordPress reintenta.

**¿Tus bucles `until` son infinitos?** No. Terminan al conectar o a los 30 intentos.

**¿`EXPOSE` abre el puerto?** No. Lo publica `ports:`.

**¿Qué pasa si borro un contenedor?** Los datos siguen en los volúmenes.

**¿Por qué NGINX monta los archivos de WordPress?** Para servir los estáticos directamente. En solo lectura porque no necesita escribir.

**¿Por qué cambiaste `data-root`?** Para que los volúmenes nombrados queden bajo `/home/aitorres/data` sin usar bind mounts.

---

## 17. Chuleta de comandos

### Contenedores e imágenes

```bash
docker ps                      # en marcha
docker ps -a                   # todos
docker logs <nombre>           # registros
docker exec -it <nombre> bash  # entrar
docker inspect <nombre>        # toda la información
docker stop <nombre>
docker start <nombre>
docker rm <nombre>             # borrar contenedor
docker image ls                # imágenes
docker rmi <imagen>            # borrar imagen
```

### Redes, volúmenes y espacio

```bash
docker network ls
docker network inspect srcs_inception_net
docker volume ls
docker volume inspect srcs_wordpress_data
docker system df               # espacio usado
docker system prune            # limpia lo que no se usa (con cuidado)
```

### Linux: usuarios y grupos

```bash
whoami                  # usuario actual
id aitorres             # uid, gid y grupos
groups aitorres         # grupos de un usuario
getent passwd           # todos los usuarios
getent group            # todos los grupos
getent group sudo       # quién está en sudo
```

`mkdir -p` crea las carpetas intermedias y no da error si ya existen.
