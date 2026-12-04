*This project has been created as part of the 42 curriculum by <aitorres>.*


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

El target exacto se confirmará cuando se cree el Makefile.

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































Borrador de issues, en orden
Instalar Debian en VirtualBox — crear la VM y dejar una instalación limpia que se pueda reproducir.
Documentar y respaldar la VM base — guardar una instantánea antes de instalar herramientas del proyecto; no incluir datos personales en el repositorio.
Preparar Git y la estructura inicial — crear README.md, Makefile y srcs/.
Instalar y comprobar Docker y Compose en Debian.
Diseñar la red, servicios y volúmenes — entender el esquema antes de escribir la configuración.
Crear MariaDB — Dockerfile propio, inicialización y persistencia.
Crear WordPress con PHP-FPM — Dockerfile propio y conexión a la base de datos.
Crear NGINX — Dockerfile propio, TLS y acceso por el puerto 443.
Conectar servicios con Docker Compose — red, volúmenes nombrados y política de reinicio.
Añadir configuración local y secretos seguros — preparar ejemplos sin credenciales reales y excluir archivos locales con .gitignore.
Crear el Makefile — construir y levantar la infraestructura.
Configurar dominio local y probar el sitio — usar <42-login>.42.fr.
Verificar persistencia y recuperación — reiniciar contenedores y comprobar que los datos siguen ahí.
Completar USER_DOC.md y DEV_DOC.md.
Revisar todos los requisitos obligatorios con una checklist.
Intentar los bonus, solo cuando la parte obligatoria funcione perfectamente: Redis, FTP, sitio estático, Adminer y un servicio justificado.
































