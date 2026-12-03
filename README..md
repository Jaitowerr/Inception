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






Borrador de issues, en orden
Confirmar el entorno de evaluación — preguntar si aceptan WSL2 o exigen Debian en VirtualBox.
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
































