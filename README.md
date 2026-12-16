*This project has been created as part of the 42 curriculum by aitorres.*

## Descripción

Inception es un proyecto de administración de sistemas centrado en Docker y servicios
contenerizados. El objetivo es montar una infraestructura pequeña y segura usando
Docker Compose, con cada servicio requerido ejecutándose en su propio contenedor.

La pila obligatoria se compone de:
- NGINX, que actúa como único punto de entrada y sirve el sitio por TLS en el puerto 443.
- WordPress con PHP-FPM.
- MariaDB, usada por WordPress.
- Una red Docker dedicada para la comunicación entre servicios.
- Dos named volumes de Docker: uno para la base de datos y otro para los archivos de WordPress,
  con sus datos disponibles en `/home/aitorres/data` de la máquina anfitriona.

El proyecto se ejecuta dentro de una máquina virtual Debian en VirtualBox.

## Descripción del proyecto

Docker empaqueta una aplicación y sus dependencias en contenedores. En este proyecto,
cada servicio tiene su propio Dockerfile y su propio contenedor. Docker Compose define
cómo funcionan juntos los servicios, la red, el almacenamiento persistente y la configuración.

Toda la configuración del proyecto se guarda en `srcs/`, y el `Makefile` de la raíz
construye y arranca la pila.

### Decisiones de diseño principales

- **Máquina virtual vs Docker:** una máquina virtual ejecuta un sistema operativo
  invitado completo. Los contenedores Docker comparten el kernel del host y aíslan
  servicios individuales. Este proyecto usa una máquina virtual Debian como entorno
  exigido y contenedores Docker para los servicios de la aplicación.
- **Secrets vs environment variables:** las variables de entorno son útiles para
  configuración no sensible. Las contraseñas y otros valores sensibles no deben
  subirse a Git: se guardan en archivos locales excluidos del control de versiones.
- **Docker network vs host network:** una red Docker dedicada permite que los
  contenedores se comuniquen por nombre de servicio manteniendo su red aislada.
  No se usa `network: host`.
- **Docker volumes vs bind mounts:** los named volumes ofrecen almacenamiento
  persistente gestionado por Docker. Los bind mounts mapean una ruta del host
  directamente dentro del contenedor. La base de datos y los archivos de WordPress
  usan named volumes, no bind mounts.

## Instrucciones

### Requisitos previos

- Máquina virtual Debian en VirtualBox.
- Docker Engine y soporte de Docker Compose.
- `make` y Git.
- Archivos locales de configuración y secretos, excluidos del control de versiones.

### Configuración

1. Clona el repositorio.
2. Crea los archivos locales de entorno y secretos siguiendo los ejemplos documentados.
3. El dominio del proyecto es `aitorres.42.fr`.
4. Configura la máquina para que ese dominio resuelva a la dirección IP de la máquina virtual.
5. Nunca subas contraseñas reales, archivos de secretos ni archivos `.env` con credenciales.

### Construir y arrancar

Desde la raíz del repositorio:

    make

Los targets exactos del Makefile y los pasos de configuración se documentarán
una vez implementados y probados.

### Parar el proyecto

    make down


### Acceso

- Sitio web: `https://aitorres.42.fr`
- Administración de WordPress: `https://aitorres.42.fr/wp-admin`

## Recursos

- Enunciado del proyecto Inception proporcionado por 42.
- Documentación oficial de Docker: https://docs.docker.com/
- Documentación oficial de Docker Compose: https://docs.docker.com/compose/
- Documentación oficial de Debian: https://www.debian.org/doc/

### Uso de IA

La IA se usó como ayuda de estudio y planificación para interpretar el enunciado del
proyecto, organizar el trabajo en issues y explicar conceptos. Cualquier explicación o
sugerencia de configuración generada debe ser revisada, probada y entendida por el
autor del proyecto antes de incluirse en el repositorio final.



Instalado VirtualBox
Descargado Debian --> https://cdimage.debian.org/debian-cd/current/amd64/iso-cd/debian-13.8.0-amd64-netinst.iso

Realizado sha512sum debian-13.
    -> 825d85a068532854f81c2d99a1890d8dfa969beeafd2ace976d86fb22ca5a3b0e4012f8b681682e668db3b883bd5f4e3dcdbdb2685f945a27aef0230558eaadb  debian-13.8.0-amd64-netinst.iso
Clave Sha512sum web debian https://cdimage.debian.org/debian-cd/current/amd64/iso-cd/SHA512SUMS
    -> 825d85a068532854f81c2d99a1890d8dfa969beeafd2ace976d86fb22ca5a3b0e4012f8b681682e668db3b883bd5f4e3dcdbdb2685f945a27aef0230558eaadb  debian-13.8.0-amd64-netinst.iso

A parte de visualmente, hacemos en consola 
    sha512sum debian-13.8.0-amd64-netinst.iso | grep -q 825d85a068532854f81c2d99a1890d8dfa969beeafd2ace976d86fb22ca5a3b0e4012f8b681682e668db3b883bd5f4e3dcdbdb2685f945a27aef0230558eaadb && echo "COINCIDE - ISO verificado" || echo "NO COINCIDE - algo va mal"
        -> COINCIDE - ISO verificado    


Instalación de Debian en VirtualBox
Descarga la ISO netinst de Debian y verifica su integridad calculando el SHA-512 y comparándolo con el valor publicado en SHA512SUMS.
Crea una máquina virtual en VirtualBox:
Nombre: Inception
Tipo y versión: Debian de 64 bits
Desmarca instalación desatendida para hacer la instalación manual.
Memoria: 4 GB
Procesadores: 2
Disco virtual: 20 GB (el disco aparece como unos 21,5 GB en el instalador).
EFI desactivado.
Inicia la VM desde la ISO y selecciona Install para instalar en modo texto.
Configura idioma, ubicación y teclado según corresponda.
Configura la red:
Nombre de dominio: dejar vacío.
Mirror: país España y servidor sugerido deb.debian.org.
Proxy HTTP: dejar vacío.
Crea las credenciales locales. Cada persona debe elegir sus propias contraseñas; no las incluyas en el README ni en Git.
Particiona el disco virtual:
Guiado — utilizar todo el disco.
Selecciona el disco virtual de la VM.
Todos los ficheros en una partición.
En este caso se creó una partición ext4 para / y una partición de intercambio.
Confirma escribir los cambios en el disco.
Cuando pregunte por medios de instalación adicionales, selecciona No.
En selección de software, deja SSH server y utilidades estándar del sistema; deja desmarcados el escritorio, los entornos de escritorio, servidor web, servidor de impresión y Debian Blend.
Acepta instalar GRUB en el disco virtual principal, normalmente /dev/sda.
Al finalizar, selecciona Continuar para reiniciar. Comprueba que la unidad óptica de VirtualBox esté vacía para arrancar desde el disco virtual.




getent group              # todos los grupos del sistema (/etc/group)
getent passwd             # todos los usuarios (/etc/passwd)
getent group sudo         # qué usuarios pertenecen al grupo sudo
groups                    # grupos de TU usuario actual
groups aitorres           # grupos de un usuario concreto
id aitorres               # uid, gid y todos los grupos de un usuario
whoami                    # con qué usuario estás en la sesión

instalamso sudo


Instalar Docker Engine y Docker Compose en Debian
Docker se instaló desde el repositorio oficial de Docker para Debian. En esta VM, Debian usa el nombre de versión trixie.

1. Instalar los paquetes necesarios
bash
Copiar
sudo apt update
sudo apt install -y ca-certificates curl
Pruebe:
|
2. Añadir la clave oficial de Docker
bash
Copiar
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
Pruebe:
|
La clave se guarda en /etc/apt/keyrings/docker.asc y permite que APT verifique los paquetes del repositorio.

3. Añadir el repositorio de Docker
El siguiente comando detecta automáticamente la arquitectura del sistema y el nombre de la versión Debian:

bash
Copiar
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
Pruebe:
|
Actualizar la lista de paquetes:

bash
Copiar
sudo apt update
Pruebe:
|
4. Instalar Docker Engine, Docker CLI, Buildx y Compose
bash
Copiar
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
Pruebe:
|
5. Comprobar las versiones instaladas y el funcionamiento
bash
Copiar
docker --version
docker compose version
sudo docker run hello-world
Pruebe:
|
La prueba debe mostrar Hello from Docker!. En esta instalación se obtuvo Docker Engine 29.10.1 y Docker Compose v5.8.1.

6. Permitir que el usuario ejecute Docker sin sudo
Añadir el usuario al grupo docker:

bash
Copiar
sudo usermod -aG docker aitorres
Pruebe:
|
El cambio no se aplica a la sesión abierta. Cerrar la sesión SSH:

bash
Copiar
exit
Pruebe:
|
Volver a conectarse desde PowerShell en Windows, usando el reenvío de puertos SSH configurado en VirtualBox:

powershell
Copiar
ssh -p 2222 aitorres@127.0.0.1
Pruebe:
|
Ya dentro de Debian, comprobar Docker sin sudo:

bash
Copiar
docker run hello-world
Pruebe:
|
La prueba debe terminar con Hello from Docker!.

Nota: hello-world descarga y ejecuta una imagen de prueba para verificar Docker. No es una imagen de los servicios de Inception; las imágenes del proyecto se construirán localmente a partir de nuestros Dockerfiles.




## Diseño de la infraestructura (servicios, red y volúmenes)

Tres servicios, cada uno en su propio contenedor, construidos con Dockerfiles
propios a partir de imágenes base Alpine o Debian (sin `latest`). Cada imagen
tendrá el mismo nombre que su servicio:

- `nginx`: único punto de entrada, TLS en el puerto 443.
- `wordpress`: WordPress con PHP-FPM, sin nginx.
- `mariadb`: base de datos utilizada por WordPress.

Los tres se comunican por una red Docker dedicada (sin `network: host` ni
`links`). Los contenedores se reinician en caso de fallo.

Dos volúmenes nombrados de Docker (sin bind mounts), con sus datos en
`/home/aitorres/data` del host:

- `mariadb_data`: datos de la base de datos.
- `wordpress_data`: archivos del sitio WordPress.

Estructura prevista:

srcs/
├── docker-compose.yml
└── requirements/
    ├── mariadb/
    │   └── Dockerfile
    ├── wordpress/
    │   └── Dockerfile
    └── nginx/
        └── Dockerfile



mkdir -p: ¿qué significa la -p?
mkdir crea carpetas. La opción -p hace que también cree las carpetas intermedias que falten y que no dé error si la carpeta ya existe.


¿Qué es un Dockerfile?
Un Dockerfile es un archivo de texto con instrucciones para construir una imagen Docker propia. Es una especie de receta: indica qué sistema base usar, qué paquetes instalar y qué configuración copiar o preparar. Docker lee esas instrucciones y crea una imagen; luego se puede arrancar un contenedor a partir de esa imagen.

En este proyecto, el enunciado pide construir las imágenes de los servicios nosotros mismos. Por eso MariaDB no se instala directamente en Debian anfitrión: se instala dentro de la imagen que construiremos para el contenedor MariaDB. La VM solo necesita Docker, ya instalado.

El lenguaje no es un lenguaje de programación general: es la sintaxis de instrucciones de Dockerfile, como FROM, RUN y COPY. Cada instrucción describe un paso de construcción.

Qué haremos en la issue 6-crear-mariadb
Esta issue implementa el servicio MariaDB, no toda la infraestructura de una vez:

Crear la carpeta del servicio.
Escribir su Dockerfile propio.
Preparar la configuración de MariaDB y el script que inicializa la base de datos.
Más adelante, conectar el servicio con Compose y añadir persistencia.


Qué es un Dockerfile y por qué existe
Docker ejecuta contenedores, y un contenedor se crea a partir de una imagen (una "plantilla" congelada: sistema base + paquetes + configuración). Un Dockerfile es el archivo de texto donde describes cómo construir esa imagen paso a paso.

La idea clave: el Dockerfile es la receta, la imagen es el plato cocinado, el contenedor es el plato en marcha. Se escribe porque es reproducible y auditable: cualquiera puede leer el texto y reconstruir la misma imagen; para Inception, además, el subject exige escribir tus propios Dockerfiles en vez de descargar imágenes ajenas.

Cómo se escribe
Es un archivo de texto plano, sin extensión, llamado exactamente Dockerfile. Cada línea es una instrucción:

dockerfile
Copiar
INSTRUCCIÓN argumento
Pruebe:
|
Las instrucciones se escriben en mayúsculas por convención, y se ejecutan de arriba abajo: cada una crea una capa que Docker guarda en caché (si cambias una línea, solo se re-ejecutan esa y las siguientes).

Las instrucciones clave
dockerfile
Copiar
FROM debian:bookworm
Pruebe:
|
Punto de partida: la imagen base sobre la que construyes. Siempre es la primera. Aquí se elige la base (Alpine o Debian) y su versión, nunca latest.

dockerfile
Copiar
RUN apt-get update
Pruebe:
|
Ejecuta un comando durante la construcción (dentro de la imagen que se está creando). Se usa para instalar paquetes, crear usuarios, dar permisos...

dockerfile
Copiar
COPY conf/override.cnf /etc/mysql/mariadb.conf.d/
Pruebe:
|
Copia un archivo de tu carpeta al interior de la imagen. Es como "meter" tu configuración dentro del futuro contenedor.

dockerfile
Copiar
WORKDIR /app
Pruebe:
|
Cambia el directorio de trabajo: los siguientes COPY, RUN... ocurren ahí dentro.

dockerfile
Copiar
ENV MYSQL_ROOT_PASSWORD=xxx
Pruebe:
|
Define una variable de entorno disponible en construcción y ejecución. Ojo: lo escrito aquí queda a la vista en la imagen, por eso el subject prohíbe contraseñas en el Dockerfile; las credenciales van por otro camino (variables inyectadas en tiempo de ejecución / secrets).

dockerfile
Copiar
EXPOSE 3306
Pruebe:
|
Documenta qué puerto usará el contenedor. No abre nada por sí solo; es informativo y sirve para que los contenedores de la misma red sepan con quién hablan.

dockerfile
Copiar
ENTRYPOINT ["/usr/local/bin/init-mariadb.sh"]
Pruebe:
|
El proceso principal que corre cuando arranca un contenedor de esta imagen. Docker mantiene ese proceso vivo mientras exista: si muere, el contenedor se para (y con la política de reinicio, se relanza).

Tu Dockerfile de MariaDB, línea a línea
dockerfile
Copiar
FROM debian:bookworm
Pruebe:
|
Parte de Debian 12 como base.

dockerfile
Copiar
RUN apt-get update && \
    apt-get install -y --no-install-recommends mariadb-server && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*
Pruebe:
|
Instala MariaDB dentro de la imagen (esto responde a tu duda: no se instala en Debian anfitrión, se instala al construir). El \ encadena líneas; limpiar las listas de apt deja la imagen más pequeña.

dockerfile
Copiar
COPY conf/override.cnf /etc/mysql/mariadb.conf.d/60-override.cnf
COPY tools/init-mariadb.sh /usr/local/bin/init-mariadb.sh
Pruebe:
|
Mete tu configuración y tu script de arranque dentro de la imagen. Estos dos archivos aún no existen: es lo siguiente que creamos.

dockerfile
Copiar
RUN chmod +x /usr/local/bin/init-mariadb.sh
Pruebe:
|
Le da permiso de ejecución al script.

dockerfile
Copiar
EXPOSE 3306
Pruebe:
|
MariaDB habla por el 3306.

dockerfile
Copiar
ENTRYPOINT ["/usr/local/bin/init-mariadb.sh"]
Pruebe:
|
Al arrancar el contenedor se ejecuta tu script, que preparará la base de datos y dejará mysqld como proceso principal (nunca tail -f ni bucles: está prohibido y además es lo correcto con PID 1).






srcs/requirements/mariadb/conf/override.cnf
  [mysqld]
bind-address = 0.0.0.0
port = 3306
skip-name-resolve

Qué es esto y por qué hace falta
Es un archivo de configuración de MariaDB, formato tipo INI: secciones entre corchetes y pares clave = valor. La sección [mysqld] configura el demonio servidor (el proceso que arranca el contenedor).
MariaDB en Debian lee sus archivos de /etc/mysql/mariadb.conf.d/ en orden alfabético y el último manda. El de Debian (50-server.cnf) trae bind-address = 127.0.0.1: solo aceptaría conexiones desde dentro del propio contenedor. El nuestro se llama 60-override.cnf a propósito: se carga después y sobrescribe esa línea.
bind-address = 0.0.0.0: acepta conexiones desde la red Docker (así llegará WordPress). Solo es accesible dentro de la red interna; no publica el puerto a internet, eso se decide en Compose.
skip-name-resolve: no pierde tiempo resolviendo nombres DNS para cada conexión; los permisos se comprueban por IP. Detalle de rendimiento típico en contenedores.
Fíjate que aquí tampoco hay contraseñas: son ajustes de red, no secretos.



srcs/requirements/mariadb/tools/init-mariadb.sh:
  Qué hace y por qué así
#!/bin/sh + set -e: es un script de shell; con set -e se aborta al primer error en vez de continuar roto.
Las 4 variables con :?: si Compose no las inyecta, el contenedor se para con un mensaje claro. Las contraseñas nunca están escritas aquí: llegan en tiempo de ejecución desde el .env de Compose (así se cumple "no passwords in Dockerfiles"; este script tampoco las guarda, solo las usa).
Inicialización solo la primera vez: mariadb-install-db prepara la estructura interna de la base de datos. Se comprueba si $DATA_DIR/mysql ya existe porque ese directorio vive en el volumen nombrado: el segundo arranque lo encuentra lleno y no toca nada, ahí está la persistencia.
Servidor temporal en segundo plano: para crear la base de datos y el usuario de WordPress hace falta un MariaDB funcionando; se arranca con --skip-networking (nadie más puede conectar durante el setup) y se apaga limpio al acabar.
Espera con límite (30 intentos): hay que esperar a que acepte conexiones, pero con contador y exit 1; así queda claro que no es un bucle infinito de los prohibidos por el subject.
exec mysqld --user=mysql: exec reemplaza el script por el servidor real, que queda como proceso principal (PID 1) del contenedor. El contenedor vive mientras viva el servidor, y si muere, Docker lo reinicia por la política que pondremos en Compose. Nada de tail -f ni trucos.


Cambiamos el nombre de override a 60-override.cnf  Por qué¿?¿
Porque mariadb peude leer varios archivos a la vez y el 60 cuando vaya a leer varios, los ordena de menor a mayor, asi este config de mariadb lo leerá en su momento y antes otros archivos.





























































Tres piezas: docker build es el comando — lee el Dockerfile y ejecuta sus instrucciones para fabricar una imagen (una plantilla congelada, con Debian + MariaDB + tus archivos dentro). -t mariadb es la etiqueta: el nombre con el que guardas esa imagen (de tag); sin él, Docker la llama por el ID. srcs/requirements/mariadb es el contexto de build: la carpeta que Docker te "manda" al constructor; por eso los COPY solo pueden copiar cosas de ahí dentro, y por eso el Dockerfile vive junto a sus archivos.

Qué más puede acompañar a build
-f ruta/Dockerfile
Usa un Dockerfile con otro nombre/ubicación
No lo llames Dockerfile
--no-cache
Rehace todas las capas desde cero
Cambies algo y dudes si usó lo viejo
--pull
Vuelve a bajar la base antes de construir
Quieras la versión más nueva de Debian
--build-arg K=V
Pasa una variable al build
Necesites algo solo al construir (ojo: no es sitio para contraseñas, quedan grabadas en la imagen)
En nuestro flujo casi siempre será el simple: docker build -t nombre ruta/.

El ciclo completo — build no va solo
docker build -t X ruta/
Crea la imagen desde el Dockerfile
Fabricar el molde
docker run X
Crea y arranca un contenedor desde la imagen
Vaciar hormigón en el molde
docker ps
Ver contenedores corriendo (-a incluye parados)
Qué casas están habitadas
docker logs nombre
Ver lo que el contenedor escupe por terminal
Escuchar lo que pasa dentro
docker exec -it nombre bash
Entrar dentro de un contenedor vivo
Entrar en la casa y mirar
docker stop / start
Parar / arrancar un contenedor existente
Apagar y encender
docker rm nombre
Borrar contenedor (la imagen queda)
Demoler la casa
docker rmi X
Borrar la imagen
Romper el molde
docker images
Listar imágenes que tienes
Inventario de moldes
La distinción clave que separa a quien entiende Docker de quien no: imagen = plantilla inmutable; contenedor = instancia viva (o parada) de esa plantilla. De una imagen nacen muchos contenedores; borras el contenedor y los datos que no estén en un volumen se pierden — exactamente por eso el proyecto monta MariaDB sobre un volumen.



Modificamos init-mariadb.sh porque antes intentaba crear la base de datos y cambiar las contraseñas en cada arranque. Tras el primer arranque, MariaDB ya conserva esos datos y el script podía fallar al volver a arrancar.

El cambio fue mover la inicialización —servidor temporal, creación de base de datos y usuarios, y apagado del servidor temporal— dentro del if que detecta un directorio de datos vacío. En cada arranque, después de eso, el script ejecuta mysqld como proceso principal.



En un script .sh, la estructura básica es:

sh
Copiar
if [ condición ]; then
    # Se ejecuta si la condición es verdadera
else
    # Se ejecuta si la condición es falsa
fi
Pruebe:
|
if inicia la condición.
[ condición ] la comprueba; los espacios dentro de los corchetes son necesarios.
then marca el comienzo de las órdenes que se ejecutan si se cumple.
else es opcional: sirve para el caso contrario.
fi cierra el bloque if (if escrito al revés).

En nuestro script, la condición es:
sh
Copiar
if [ ! -d "$DATA_DIR/mysql" ]; then

|
-d comprueba si existe un directorio; ! niega la condición. Por tanto, lo que va entre then y fi se ejecuta si no existe ese directorio, es decir, en la inicialización del volumen vacío.


El recorrido, de arriba abajo
El script empieza y le dice a la shell que lo interprete. Después activa una regla: si una orden falla, el script se detiene. Así no sigue como si todo hubiera salido bien.
Comprueba las cuatro variables que necesita MariaDB: las contraseñas, el nombre de la base de datos y el usuario. Si alguna falta, muestra el mensaje correspondiente y se detiene.
Define dos rutas para usarlas más adelante: dónde guarda MariaDB sus datos y dónde colocará el socket, que es un mecanismo de comunicación local.
Prepara la carpeta del socket. mkdir -p crea la carpeta y cualquier carpeta intermedia que falte. Si ya existe, no da error por eso y la deja como está. Después, chown asigna esa carpeta al usuario mysql.
Llega al if que mira los datos de MariaDB. La condición pregunta: “¿No existe el directorio interno de datos?”.
Si no existe, el if entra en el bloque: es el primer arranque con el volumen vacío, así que prepara allí los datos iniciales.
Si ya existe, no entra en ese bloque: interpreta que los datos ya estaban guardados.
En la versión corregida que estamos planteando, solo en el primer caso se iniciaría temporalmente MariaDB. El until preguntaría repetidamente si ese servidor ya responde. Mientras no responda, ejecuta lo que hay entre do y done: cuenta un intento y espera un segundo. Si llega al límite de intentos, muestra un error y termina; si MariaDB responde, sale del bucle.
Cuando el servidor temporal responde, el script crea la base de datos y el usuario, aplica sus permisos y luego apaga ese servidor temporal ordenadamente.
Al salir del if, el script sigue con lo que queda debajo, tanto si era el primer arranque como si los datos ya existían. Arranca MariaDB de forma normal y la deja como proceso principal del contenedor.
No hay un else explícito: en el segundo arranque, cuando la carpeta ya existe, el script simplemente salta la inicialización y continúa con el arranque normal.

Importante: el archivo que revisé antes todavía tiene la inicialización de d



COMPROBACIONES DOCKFILE:
Para ver todos los contenedores, incluidos los detenidos:
bash
docker ps -a

Para ver solo los que están ejecutándose:
bash
docker ps

para ver cuánto ocupan las imágenes, contenedores, volúmenes y caché:
bash
docker system df

Para ver las imágenes guardadas
docker image ls

Para eliminar imagenes vistas con ls:
docker rmi hello-world:latest
docker rmi mariadb:latest

Para borrar contenedores
docker rm $nombre/NAME:
docker rm hello-world

Conceptos Docker para el README
Imagen: plantilla construida con un Dockerfile. Incluye un sistema base, los programas instalados y la configuración. En nuestro caso, mariadb:1.0 es la imagen de prueba con Debian y MariaDB.
Contenedor: instancia creada a partir de una imagen; es donde el programa se ejecuta. mariadb-test es el contenedor que está ejecutando el servidor MariaDB. Una imagen puede servir para crear varios contenedores.
Volumen local: almacenamiento que Docker mantiene separado del contenedor. Sirve para conservar datos aunque se elimine y se vuelva a crear el contenedor. Por ahora docker system df indica que no tenemos volúmenes; los añadiremos con Compose.
Caché de build: capas que Docker conserva de construcciones anteriores. Si una parte no ha cambiado, Docker puede reutilizarla y construir más rápido. No es el almacenamiento persistente de la base de datos: para eso usaremos un volumen.
Como analogía: la imagen es el plano y los materiales preparados; el contenedor es la casa construida y en uso; el volumen es el almacén separado donde guardas lo que no quieres perder si reconstruyes la casa; y la caché son piezas de construcción que Docker guarda para no repetir trabajo.




docker run -d --name mariadb-test \
  -e MYSQL_ROOT_PASSWORD= \
  -e MYSQL_DATABASE=wordpress \
  -e MYSQL_USER=wpuser \
  -e MYSQL_PASSWORD= \
  mariadb:1.0
docker logs mariadb-test





docker build -t wordpress:1.0 srcs/requirements/wordpress/

docker network create inception-net && docker network ls



docker run -d --name wordpress-test \
  --network inception-net \
  -e DB_NAME=wordpress \
  -e DB_USER=wpuser \
  -e DB_PASSWORD=LA_MISMA_PASSWORD_DE_LA_PRUEBA_MARIADB \
  -e DB_HOST=mariadb-test \
  wordpress:1.0 && sleep 10 && docker logs wordpress-test




docker run -d --name wordpress-test \
  --network inception-net \
  -e DB_NAME=wordpress \
  -e DB_USER=wpuser \
  -e DB_PASSWORD= \
  -e DB_HOST=mariadb-test \
  wordpress:1.0

verificar que la conexión con MariaDB funciona de verdad: los logs y el estado.:
  sleep 20 && docker logs wordpress-test && docker ps --filter name=wordpress-test

Para borrar un contenedor:
borrar el contenedor muerto (libera el nombre)
  docker rm wordpress-test
borrar la imagen que lleva el archivo sucio horneado
  docker rmi wordpress:1.0

Para reconstruir un contenedor:
reconstruir (el apt-get saldrá CACHED; se rehace desde el COPY)  
  docker build -t wordpress:1.0 srcs/requirements/wordpress/
verificar el FINAL del archivo dentro de la imagen nueva
  docker run --rm --entrypoint cat wordpress:1.0 -An /etc/php/8.2/fpm/pool.d/www.conf | tail -n 15



Acción: activar always en los dos contenedores:
mariaDB:

docker update --restart always mariadb-test && docker inspect --format '{{.Name}} → restart: {{.HostConfig.RestartPolicy.Name}}' mariadb-test

WordPress (después de que el primero imprima restart: always):
docker update --restart always wordpress-test && docker inspect --format '{{.Name}} → restart: {{.HostConfig.RestartPolicy.Name}}' wordpress-test





1. Entorno base
VM Debian 13 en VirtualBox; SSH desde el host: ssh aitorres@127.0.0.1 -p 2222 (forwarding 2222→22 en la NAT de VirtualBox).
Docker Engine + Compose plugin instalados desde el repositorio apt oficial de Docker (no los paquetes de Debian), usuario añadido al grupo docker (sin sudo), verificación con hello-world.
Repo: https://github.com/Jaitowerr/Inception.git. Layout: Makefile en raíz (pendiente), todo lo demás bajo srcs/.
Reglas del subject que gobiernan cada decisión: imágenes construidas localmente (nada de imágenes oficiales, prohibido latest), red Docker dedicada (no network: host, no links), volúmenes nombrados con datos en /home/aitorres/data, sin bucles infinitos en entrypoints, sin passwords en archivos, NGINX con TLS en 443. El host no lleva ningún paquete de servidor: todo dentro de contenedores.
Flujo: un branch por issue, PR en GitHub, merge a main. Issue 6 = MariaDB (PR #24), issue 7 = WordPress (mergeado hoy), issue 8 = NGINX (siguiente).
2. Lo construido y verificado
Red: docker network create inception-net (bridge definida por usuario → DNS interno por nombre de contenedor). MariaDB y WordPress se encuentran por nombre, sin IPs.
MariaDB (srcs/requirements/mariadb/): Dockerfile (base debian:bookworm, wipe de /var/lib/mysql tras el apt porque Debian pre-inicializa y estropea el check de volumen vacío), conf/60-override.cnf (bind-address 0.0.0.0, skip-name-resolve, comentarios con # — en MariaDB sí valen), tools/init-mariadb.sh (inicializa solo si no existe /var/lib/mysql/mysql; crea BD wordpress, usuario wpuser, grants; luego mysqld en primer plano). Arranque de prueba: docker run -d --name mariadb-test con MYSQL_ROOT_PASSWORD=, MYSQL_DATABASE=wordpress, MYSQL_USER=wpuser, MYSQL_PASSWORD=. Verificado: init solo la primera vez, stop/start no re-inicializa, SELECTs OK como root y wpuser.
WordPress (srcs/requirements/wordpress/): Dockerfile (base bookworm, php-fpm + extensiones meta de PHP 8.2, curl, ca-certificates), conf/www.conf (pool [www], listen = 0.0.0.0:9000 por TCP, no socket — clave para que NGINX le llegue desde otro contenedor; pm = dynamic con sus 4 directivas; comentarios solo con ;), tools/init-wordpress.sh (mkdir -p /var/www → si no existe wp-settings.php, descarga tarball y extrae → genera wp-config.php desde las 4 variables DB_* → chown www-data → espera a MariaDB con loop finito de 30 intentos → exec php-fpm8.2 -F). Arranque de prueba en --network inception-net con DB_NAME=wordpress, DB_USER=wpuser, DB_PASSWORD=, DB_HOST=mariadb-test. Verificado: MariaDB is reachable., contenedor Up, y puerto 9000 alcanzable desde otro contenedor (PUERTO-9000-OK).
Reinicio (obligatorio del subject): docker update --restart always mariadb-test wordpress-test — verificado con reboot real de la VM: los dos Up solos al arrancar.
3. Los problemas que ya sufrimos (para reconocerlos al reconstruir)
tar: /var/www: Cannot open — ningún paquete crea /var/www; el script debe hacer mkdir -p antes de extraer. Si lo ves, falta ese mkdir.
syntax error, unexpected END_OF_LINE + Unable to include ... www.conf at line N — líneas de comentario con # en un .conf de PHP. Desde PHP 7.0 el # NO comenta en los INI de PHP (php.ini, pool.d/*.conf): solo vale ;. En MariaDB pasa lo contrario (# vale). Regla: ; en PHP, # en MariaDB. Debug: docker run --rm --entrypoint cat <imagen> -An <ruta> ($=LF, ^M$=CRLF de Windows, BOM visible; el "in Unknown on line 2" es cosmético, el fiable es el at line N).
Access denied for user 'wpuser' (30 Waiting, exit 1) — contraseña enviada ≠ contraseña guardada. WordPress solo envía credenciales. La real se recupera con docker inspect mariadb-test --format '{{range .Config.Env}}{{println .}}{{end}}' | grep MYSQL. El loop no distingue "BD caída" de "password mala"; el lado de MariaDB lo aclara en sus logs.
Exited (255) sin explicación tras apagar el PC — muerte externa (VM apagada con los contenedores dentro). Firma: logs sin mensaje de shutdown (un mysqld limpio siempre se despide; silencio = muerte violenta). Arreglo: restart: always. Y parado ≠ borrado: docker start revivi con datos; los checks -d/-f de los init-scripts evitan re-inicializar.
docker rm no es idempotente — segunda llamada → No such container: significa que la primera funcionó. -f fuerza el borrado de un contenedor en ejecución.
WordPress se re-descarga en cada contenedor nuevo — sin volumen, el tarball vive en la capa del contenedor y muere con el docker rm (el reboot no cuenta: el mismo contenedor revivió y saltó la descarga). Es el argumento de los volúmenes nombrados, pendiente para Compose.
Build fallido no deja imagen — solo capas cacheadas. Y la imagen es una foto de srcs/ en el momento del build: cualquier fix exige editar → push → git pull en la VM → rebuild. El build cachea por capas: cambiar un archivo invalida desde su COPY hacia abajo; el apt-get sale CACHED.
4. Reconstrucción desde cero en otra máquina
VM Debian 13 en VirtualBox (o PC de 42) + SSH/forwarding si aplica.
Docker Engine + Compose desde el repo oficial; grupo docker; hello-world.
git clone https://github.com/Jaitowerr/Inception.git (repo privado: token/acceso como dokumentamos).
docker network create inception-net.
docker build -t mariadb:1.0 srcs/requirements/mariadb/ y arrancar mariadb-test con las 4 variables MYSQL_*.
docker build -t wordpress:1.0 srcs/requirements/wordpress/ y arrancar wordpress-test en la red con las 4 DB_*.
Verificar: docker logs wordpress-test (reachable + Up) y el test del 9000 con /dev/tcp.
docker update --restart always en ambos + prueba de sudo reboot.
Siguiente issue: NGINX con TLS → luego Compose (volúmenes, secrets, restart: always), Makefile, dominio, docs.









### NGINX

NGINX es el único punto de entrada a la infraestructura. El servicio se construye desde un Dockerfile propio basado en Debian y escucha por HTTPS en el puerto 443, utilizando un certificado TLS autofirmado para `aitorres.42.fr`.

NGINX comparte los archivos de WordPress mediante un volumen montado en modo de solo lectura. Sirve directamente los archivos estáticos y reenvía las peticiones PHP a PHP-FPM en el servicio `wordpress` a través de la red Docker dedicada.

La configuración se encuentra en `srcs/requirements/nginx/conf/inception.conf`. La imagen genera el certificado durante la construcción y elimina el sitio predeterminado de Debian para utilizar únicamente la configuración del proyecto.

La integración se verificó desde la red Docker con una petición HTTPS a NGINX. WordPress respondió con una redirección HTTP 302 a `/wp-admin/install.php`, como corresponde antes de completar la instalación del sitio.





Cómo encaja todo
Cada carpeta de srcs/requirements/ tiene su Dockerfile, y ese Dockerfile copia dentro de la imagen su conf/ y su tools/ con COPY.
docker-compose.yml ya no ejecuta nada a mano. Para cada servicio hace build: ./requirements/x, que lanza ese Dockerfile.
Además de construir, Compose crea la red y los volúmenes, inyecta las variables, aplica restart: always y arranca en orden.
El Dockerfile construye la imagen. Compose es el que la pone en marcha con todo lo de alrededor.

Quién llama al .env
Nadie lo llama explícitamente: Compose lo lee solo. Busca un archivo llamado .env en el directorio del proyecto, que es la carpeta del docker-compose.yml, o sea srcs/. Por eso funciona sin ninguna línea que lo mencione. El recorrido es este:

Compose carga srcs/.env y obtiene MYSQL_*.
Sustituye cada ${MYSQL_PASSWORD} del .yml por su valor.
El bloque environment: los pasa al contenedor como variables de entorno.
init-mariadb.sh e init-wordpress.sh las leen como variables normales ($MYSQL_PASSWORD, $DB_PASSWORD).
Los Dockerfiles nunca ven el .env, y por eso no hay contraseñas dentro de las imágenes.



### Docker Compose

`srcs/docker-compose.yml` orquesta los tres servicios (`mariadb`, `wordpress` y
`nginx`). Cada uno se construye con `build:` desde su carpeta en
`srcs/requirements/`, cuyo Dockerfile copia su configuración y su script de arranque.

- **Red:** los tres servicios comparten la red dedicada `inception_net`; se
  encuentran por nombre de servicio (por ejemplo, WordPress usa `mariadb` como host).
- **Volúmenes:** `mariadb_data` guarda la base de datos y `wordpress_data` los
  archivos del sitio. NGINX monta este último en solo lectura.
- **Reinicio:** los tres usan `restart: always`.
- **Orden de arranque:** MariaDB, luego WordPress y por último NGINX (`depends_on`).
- **Puertos:** solo NGINX publica el 443; MariaDB y PHP-FPM quedan dentro de la red.
- **Configuración sensible:** las credenciales se leen de `srcs/.env`, un archivo
  local excluido de Git que Compose carga automáticamente.

Verificación: `https://aitorres.42.fr/` responde con una redirección 302 a
`/wp-admin/install.php`, y esa página carga con un 200.




### WordPress: instalación y usuarios

WordPress se instaló desde el instalador web, accediendo mediante HTTPS a
`https://aitorres.42.fr`. Se configuró el idioma español y se estableció
`Inception` como título del sitio. Como es un entorno local de pruebas, se
activó la opción para pedir a los motores de búsqueda que no indexen el sitio.

Se crearon dos cuentas de WordPress:

- **Administrador:** `nimda_wp`.
- **Usuario normal:** `aitorres_wd`, con el perfil **Suscriptor**.

Las contraseñas se guardan localmente y no se incluyen en este repositorio.




## Makefile

Todos los comandos se ejecutan desde la raíz del repositorio y envuelven
`docker compose -f srcs/docker-compose.yml`.

make
Equivale a make up: construye y arranca el proyecto.
make up
Construye las imágenes y levanta los servicios en segundo plano.
make build
Construye las imágenes sin arrancar contenedores.
make down
Para y elimina contenedores y red; conserva los volúmenes.
make re
down + up --build: reinicia reconstruyendo.
make ps
Muestra el estado de los contenedores.
make logs
Sigue los logs de todos los servicios en tiempo real.
make reset
down -v: elimina también los volúmenes y sus datos. Después, make up.
make help
Muestra esta lista de targets.
make reset borra la base de datos y los archivos de WordPress: úsalo solo
cuando quieras empezar de cero. Para reiniciar conservando los datos, usa
make re.



USER_DOC.md — documentación de usuario
Está pensada para quien va a usar o administrar el sitio, sin necesidad de conocer Docker. Empieza describiendo los tres servicios que componen la infraestructura y el papel de cada uno: NGINX como único punto de entrada que sirve el sitio por HTTPS en el puerto 443, WordPress con PHP-FPM como aplicación web y panel de administración, y MariaDB como base de datos que no es accesible desde fuera del proyecto.

Después explica el ciclo de vida del proyecto desde la raíz del repositorio: make construye las imágenes y arranca todo, make down para y elimina los contenedores conservando los datos, make re reinicia reconstruyendo las imágenes, y el target destructivo elimina también los volúmenes y con ellos toda la información. Ese es el punto donde el usuario debe entender que hay una operación que borra la base de datos y los archivos del sitio, y que no es la misma que simplemente parar.

La sección de acceso recoge las dos direcciones útiles, https://aitorres.42.fr para el sitio y /wp-admin para el panel, y advierte de dos cosas que suelen confundir: que el certificado es autofirmado y el navegador mostrará una advertencia que hay que aceptar, y que el dominio debe resolver a la máquina donde corre el proyecto mediante el archivo hosts.

En credenciales establece la regla del proyecto: las contraseñas no están en el repositorio. Las variables de MariaDB viven en un archivo local srcs/.env ignorado por Git que hay que crear antes de arrancar, y las cuentas de WordPress son nimda_wp como administrador y aitorres_wd como usuario normal con rol Suscriptor, con sus contraseñas guardadas fuera del repositorio. Cierra con las comprobaciones básicas: make ps debe mostrar los tres contenedores en estado Up, make logs permite seguir los registros en tiempo real, y la web debe cargar el sitio ya instalado sin redirigir al instalador.

DEV_DOC.md — documentación de desarrollador
Está dirigida a quien va a configurar, construir o mantener la infraestructura, y por eso arranca con la arquitectura: la infraestructura corre en una máquina virtual Debian y se gestiona con Docker Compose, con cada servicio construido localmente desde su propio Dockerfile. Detalla el reparto de responsabilidades entre NGINX, que sirve los archivos estáticos de WordPress y reenvía las peticiones PHP a PHP-FPM; WordPress, que ejecuta PHP-FPM en el puerto 9000 y se conecta a MariaDB; y MariaDB, cuyo puerto no se publica en el host. Los tres comparten la red dedicada inception_net y se descubren por nombre de servicio, sin network: host ni links.

La sección de estructura sitúa cada pieza del repositorio: el Makefile en la raíz, srcs/docker-compose.yml con servicios, imágenes, red y volúmenes, y las tres carpetas bajo srcs/requirements/ con sus Dockerfiles, configuraciones y scripts de inicialización.

La configuración local documenta que Compose lee MYSQL_ROOT_PASSWORD, MYSQL_DATABASE, MYSQL_USER y MYSQL_PASSWORD desde srcs/.env, junto al Compose, y fija la norma de no escribir credenciales en Dockerfiles, scripts ni documentación. La sección de construcción y ejecución recorre los targets del Makefile uno a uno, desde make y make build hasta make down, make re y el target que borra volúmenes, con la advertencia explícita de que ese último elimina los datos persistentes de MariaDB y WordPress.

Persistencia y red explica que los volúmenes nombrados mariadb_data y wordpress_data conservan la base de datos y los archivos del sitio cuando se eliminan los contenedores, que el almacenamiento Docker de la VM tiene su data-root en /home/aitorres/data/docker, y que solo NGINX publica un puerto en el host, el 443, mientras MariaDB y PHP-FPM quedan accesibles únicamente desde la red interna. La sección de TLS y dominio cubre el certificado autofirmado generado al construir la imagen de NGINX y la necesidad de que el dominio resuelva a la VM para acceder desde otra máquina. Termina con una verificación en cinco pasos: make, make ps con los tres servicios Up, abrir el sitio, iniciar sesión en /wp-admin y comprobar la persistencia con make down seguido de make.














































































<!-- README CREADO HASTA AQUI, A APRTIR DE AQUI NO CREADO, BONUS: -->



# STATIC

Antes tenías tres contenedores y un solo camino de entrada. NGINX escuchaba en el 443 con TLS, hablaba con WordPress por el 9000, WordPress hablaba con MariaDB por el 3306, y los dos volúmenes guardaban la base de datos y los archivos del sitio. Todo lo que veías en el navegador lo generaba WordPress en PHP en cada petición, consultando la base de datos. Ese es el obligatorio y sigue igual.

Ahora hay un cuarto contenedor, static, que no participa en nada de eso. Tiene su propia imagen static:1.0, construida desde su propio Dockerfile sobre Debian Bookworm, con NGINX instalado y un único archivo copiado dentro: index.html. No lleva PHP, no lleva WordPress, no lleva MariaDB, no lleva TLS y no monta ningún volumen. Escucha en el puerto 80 del contenedor y Compose lo publica en el 8080 del host, que es un puerto extra permitido porque el subject dice que para el bonus «you may open more ports to suit your needs». Comparte la red inception_net con los demás, pero no necesita hablar con nadie: sirve el HTML y ya.

La diferencia práctica es que el sitio estático es contenido fijo. Cuando pides http://127.0.0.1:8080, NGINX devuelve el mismo archivo siempre, sin consultar base de datos y sin ejecutar código. Es más rápido y más simple, y por eso es el bonus más barato de los cuatro: no toca ninguna imagen existente ni obliga a reconstruir WordPress. Redis habría que añadir php-redis a la imagen de WordPress y un plugin; FTP obliga a montar vsftpd con usuarios y puertos pasivos sobre el volumen; Adminer necesita PHP y su propio servidor. El estático reutiliza el mismo patrón que ya dominas y demuestra que sabes levantar un servicio independiente con su Dockerfile, que es justo lo que pide el bonus.


## cambiar puerto de salida, ejemplo de 8080 a 4444:
Cambio — srcs/docker-compose.yml, en el servicio static
  #Publica el puerto del sitio estático: el bonus permite abrirlo.
    ports:
      # Puerto 4444 de la VM hacia el 80 del contenedor, que es donde escucha NGINX.
      - "4444:80"
make re
curl -I http://127.0.0.1:4444 debe dar 200 OK
WINDOWS PWER SHELL
  & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" controlvm "Inception" natpf1 delete "static"
  & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" controlvm "Inception" natpf1 "static,tcp,127.0.0.1,4444,,4444"

LINUX
VBoxManage controlvm Inception natpf1 delete static
VBoxManage controlvm Inception natpf1 "static,tcp,127.0.0.1,4444,,4444"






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





### Adminer (bonus)

El bonus añade un cliente de base de datos en el navegador, en su propio
contenedor, para poder consultar y editar MariaDB sin entrar en la máquina ni
escribir `mysql` en una consola. Es el sexto contenedor del proyecto y el único
que habla con la base de datos desde fuera de WordPress.

#### Qué hace y por qué

Adminer es una aplicación PHP de un solo archivo que se sirve como una página
web: se abre, se rellena un formulario con el servidor, el usuario, la
contraseña y el nombre de la base de datos, y a partir de ahí se navega por las
tablas, se lanzan consultas SQL y se exportan datos. Es la alternativa ligera a
phpMyAdmin, que ocupa mucho más y trae más dependencias.

La diferencia con el resto de servicios es que Adminer **no guarda nada**. No
monta ningún volumen, no escribe en `wordpress_data` ni en `mariadb_data` y no
participa en el camino de entrada del sitio. Es un cliente: lee y escribe en
MariaDB a través de la red Docker, y si se borra el contenedor no se pierde
información, porque la información siempre estuvo en el volumen de MariaDB.

#### Cómo está construido

- `srcs/requirements/adminer/Dockerfile`: imagen `adminer:1.0` sobre Debian
  Bookworm con Apache, el módulo PHP para Apache y el paquete Debian `adminer`.
  No contiene contraseñas.
- El paquete instala el programa en `/usr/share/adminer/adminer.php`, y el
  Dockerfile lo copia a `/var/www/html/index.php` para que se sirva al entrar en
  la URL. Además borra el `/var/www/html/index.html` que Debian deja como página
  de bienvenida, porque `DirectoryIndex` lo pone por delante de `index.php` y
  tapaba a Adminer.
- Apache escucha en el puerto 80 del contenedor y Compose lo publica en el 8081
  del host, un puerto extra permitido por el subject para el bonus. Es el tercer
  servidor web del proyecto y el único que no es NGINX, así que la cabecera
  `Server: Apache` lo distingue de los demás.
- Comparte la red `inception_net` y depende de `mariadb`, pero no necesita el
  volumen de WordPress para nada.

#### Cómo se conecta a la base de datos

En el campo *Servidor* no vale `localhost`: Adminer vive en su propio
contenedor, así que `localhost` sería él mismo. Hay que escribir `mariadb`, el
nombre del servicio, que es como se resuelve dentro de la red de Compose. El
usuario, la contraseña y el nombre de la base de datos son los `MYSQL_*` del
archivo `srcs/.env`, los mismos que usa WordPress.

La contraseña no se puede pasar por la URL: Adminer solo acepta por parámetros
el servidor, el usuario y la base de datos, así que se pueden prerrellenar tres
de los cinco campos y queda la contraseña por escribir. Es deliberado, porque
una contraseña en la barra de direcciones acaba en el historial del navegador y
en los registros de Apache.

#### Verificación

`curl -I http://127.0.0.1:8081` devuelve `200 OK` con `Server: Apache/2.4.72
(Debian)`, las cookies `adminer_sid` y `adminer_key`, y una
`Content-Security-Policy` con nonce, que son cabeceras de Adminer y no de la
página de bienvenida de Debian. En el navegador aparece el formulario de acceso
y, tras entrar con el servidor `mariadb` y las credenciales del `.env`, se ven
las tablas de WordPress (`wp_posts`, `wp_users`, `wp_options` y el resto).

#### Arranque y parada

`make adminer_on` enciende solo este contenedor y muestra su URL;
`make adminer_off` lo apaga sin tocar el obligatorio ni los otros bonus.



### Backup (bonus)

El bonus añade un servicio de copias de seguridad de la base de datos, en su
propio contenedor, para poder recuperar el sitio si la base se corrompe o si se
borra por accidente. Es el séptimo contenedor del proyecto y el único que lee
MariaDB sin que WordPress intervenga.

#### Qué hace y por qué

El obligatorio guarda la base de datos en el volumen `mariadb_data`, y eso
protege los datos de que se borre el contenedor. No los protege de dos cosas: de
`make reset`, que hace `down -v` y elimina todos los volúmenes del proyecto, y de
una tabla corrupta o un `DELETE` equivocado, que se guardan en el volumen igual
de bien que los datos buenos. Un volcado periódico en un volumen aparte es la
respuesta estándar a los dos casos, y no obliga a modificar ninguna imagen
existente.

#### Cómo está construido

- `srcs/requirements/backup/Dockerfile`: imagen `backup:1.0` sobre Debian
  Bookworm con `mariadb-client` y `cron`. No contiene contraseñas.
- `srcs/requirements/backup/tools/entrypoint.sh`: se ejecuta al arrancar.
  Escribe las credenciales en `/etc/backup.env` con permisos `0600` y cede el
  primer plano a `cron` con `exec`, de modo que `cron` queda como PID 1. Hace
  falta porque `cron` no hereda las variables de entorno del contenedor: sin ese
  fichero, el volcado se lanzaría sin usuario ni contraseña.
- `srcs/requirements/backup/conf/backup.cron`: la tarea programada. Se copia
  como `/etc/cron.d/backup`, sin extensión, porque `cron` ignora los ficheros
  con punto en el nombre. Se ejecuta cada día a las 03:00 y redirige su salida a
  `/proc/1/fd/1`, que es lo que hace que las trazas aparezcan en
  `docker compose logs backup`.
- `srcs/requirements/backup/tools/backup.sh`: el volcado. Usa `mysqldump` con
  `--single-transaction` y `--quick`, comprime con `gzip` y aplica la retención.
- Servicio `backup` en `srcs/docker-compose.yml`: `restart: always`,
  `depends_on: mariadb`, red `inception_net` y el volumen `backup_data` montado
  en `/backups`. No publica ningún puerto.

#### El volumen separado

`backup_data` es un volumen nombrado propio, no una carpeta dentro de
`mariadb_data`. Es la decisión que da sentido al bonus: `make reset` borra los
volúmenes del proyecto, y si las copias vivieran dentro del volumen de MariaDB se
las llevaría por delante junto con la base. Al ser independiente, sobreviven al
`reset` y sirven para restaurar después.

#### Retención

Cada copia se guarda como `/backups/<base>_<fecha-UTC>.sql.gz`. El script borra
las que superan `BACKUP_RETENTION_DAYS` días, que vale 7 por defecto y se ajusta
desde `srcs/.env`. Sin ese límite el volumen crecería sin control.

#### Arranque y comprobación

    # Levanta solo el servicio de copias, sin tocar el resto.
    make backup_on

    # Lanza un volcado inmediato, sin esperar a las 03:00.
    make backup_now

    # Lista las copias guardadas con su tamaño y su fecha.
    make backup_ls

El volcado deja tres trazas en el log: inicio, tamaño del fichero generado y
retención aplicada. Un `.sql.gz` con tamaño distinto de cero es la prueba de que
la copia existe.

#### Restauración

    # Restaura una copia concreta sobre la base de datos actual.
    make backup_restore FILE=wordpress_20261216-021841.sql.gz

El nombre exacto sale de `make backup_ls`. `mysqldump` incluye
`--add-drop-table` por defecto, así que la restauración **borra y recrea** las
tablas del volcado: no fusiona datos. Para una restauración limpia conviene parar
antes con `make down` y levantar después con `make up`.

#### Arranque y parada

`make backup_on` enciende solo este contenedor; `make backup_off` lo para sin
tocar el obligatorio ni los otros bonus, y las copias ya guardadas siguen en
`backup_data`.








