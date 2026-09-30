# INCEPTION

### Tarea 1: Proyecto Inception explicado desde cero

El proyecto **Inception** consiste en construir una pequeña infraestructura web utilizando **Docker**. No se trata simplemente de instalar WordPress en tu ordenador: tienes que crear varios contenedores, configurarlos correctamente y hacer que trabajen juntos.

La infraestructura estará formada principalmente por:

1. **NGINX**: recibirá las conexiones del navegador.
2. **WordPress con PHP-FPM**: ejecutará la aplicación WordPress.
3. **MariaDB**: almacenará los datos de WordPress.

La idea general es esta:

```text
Navegador
   │
   │ HTTPS por el puerto 443
   ▼
NGINX
   │
   │ Red interna de Docker
   ▼
WordPress + PHP-FPM
   │
   │ Red interna de Docker
   ▼
MariaDB
```

### 1. ¿Por qué se hace este proyecto?

El objetivo no es únicamente conseguir que WordPress funcione. El proyecto quiere que aprendas a:

- Administrar servicios en un sistema Linux.
- Utilizar Docker.
- Crear imágenes Docker desde cero.
- Configurar contenedores.
- Conectar varios contenedores mediante una red.
- Gestionar datos persistentes.
- Configurar un servidor web.
- Utilizar HTTPS y certificados TLS.
- Separar correctamente los servicios.
- Gestionar variables de entorno y contraseñas.
- Entender cómo se ejecutan los procesos dentro de un contenedor.
- Saber explicar todo lo que has construido.

En resumen, debes aprender a montar una infraestructura parecida, a pequeña escala, a la que se utiliza en entornos profesionales.

### 2. ¿Qué significa utilizar Docker aquí?

Docker permite ejecutar servicios separados dentro de **contenedores**.

Un contenedor no es exactamente una máquina virtual completa. Es un entorno aislado que utiliza parte del sistema operativo principal, pero tiene sus propios procesos, archivos y configuración.

En este proyecto no debes instalarlo todo directamente en la máquina virtual. Debes separar los servicios:

- Un contenedor para NGINX.
- Un contenedor para WordPress y PHP-FPM.
- Un contenedor para MariaDB.

Cada contenedor debe tener una función concreta.

Por ejemplo:

- MariaDB no debería encargarse de servir páginas web.
- WordPress no debería aceptar directamente conexiones desde Internet.
- NGINX debe ser el punto de entrada principal.

### 3. ¿Qué hay que construir exactamente?

Debes crear una infraestructura Docker funcional con los siguientes elementos.

#### 3.1. Contenedor de NGINX

NGINX será el servidor web y la puerta de entrada a la aplicación.

Debe:

- Escuchar mediante HTTPS.
- Utilizar TLS versión 1.2 o 1.3.
- Utilizar el puerto `443`.
- Comunicarse con WordPress mediante la red interna de Docker.
- Servir como único punto de entrada externo.

La idea es que el usuario acceda a algo parecido a:

```text
https://tu_login.42.fr
```

El nombre exacto dependerá de tu login de 42.

NGINX no debe hablar directamente con MariaDB. Su comunicación será con WordPress/PHP-FPM.

#### 3.2. Contenedor de WordPress

WordPress será la aplicación web.

Debe:

- Estar instalado dentro de su propio contenedor.
- Utilizar PHP-FPM.
- Comunicarse con MariaDB.
- Tener sus archivos almacenados en un volumen persistente.
- Poder ser servido correctamente por NGINX.

PHP-FPM es el proceso que ejecuta el código PHP. NGINX recibe la petición del navegador y se coordina con PHP-FPM para generar la respuesta.

#### 3.3. Contenedor de MariaDB

MariaDB será la base de datos de WordPress.

Debe:

- Ejecutarse en su propio contenedor.
- Crear y utilizar la base de datos necesaria.
- Tener usuarios y contraseñas configurados de manera segura.
- Guardar sus datos en un volumen persistente.
- Ser accesible desde WordPress por la red interna de Docker.

MariaDB no debe estar expuesto directamente a Internet. Solo debería ser accesible por los servicios que lo necesitan dentro de Docker.

#### 3.4. Red Docker

Los contenedores deben comunicarse a través de una red Docker.

Esta red permite que:

- NGINX encuentre a WordPress.
- WordPress encuentre a MariaDB.
- Los servicios se comuniquen utilizando sus nombres de servicio.
- No sea necesario exponer todos los puertos al exterior.

La comunicación interna y la comunicación externa deben estar separadas:

- Desde Internet, el usuario entra por NGINX.
- Dentro de Docker, los contenedores se comunican entre ellos.

#### 3.5. Volúmenes persistentes

Debes utilizar volúmenes para que los datos no desaparezcan cuando elimines o reinicies los contenedores.

Se necesitan, como mínimo, dos zonas de datos:

1. Una para los archivos de WordPress.
2. Otra para los datos de MariaDB.

El documento indica que los datos deben almacenarse en:

```text
/home/usuario/data
```

En tu caso, `usuario` debe sustituirse por el usuario correspondiente de tu máquina.

Esto es importante porque un contenedor puede eliminarse y volver a crearse. Si los datos están guardados únicamente dentro del contenedor, podrías perderlos.

Con volúmenes:

```text
Contenedor eliminado
        │
        ▼
Los datos siguen existiendo en el volumen
```

### 4. ¿Qué lenguajes y formatos vas a utilizar?

El proyecto no consiste principalmente en programar una aplicación desde cero. Vas a utilizar varios lenguajes y formatos de configuración.

#### 4.1. Dockerfile

Cada servicio debe tener su propio `Dockerfile`.

El `Dockerfile` contiene instrucciones para construir una imagen Docker. Por ejemplo, sirve para indicar:

- Qué sistema base utilizar.
- Qué paquetes instalar.
- Qué archivos copiar.
- Qué comandos ejecutar durante la creación de la imagen.
- Qué proceso debe iniciarse al arrancar el contenedor.

No debes descargar directamente imágenes ya preparadas de WordPress, NGINX o MariaDB para resolver todo el proyecto. Debes construir tus propias imágenes utilizando Alpine o Debian como base.

#### 4.2. YAML

El archivo `docker-compose.yml` se escribe en formato YAML.

Ahí se define:

- Qué servicios existen.
- Qué imágenes deben construirse.
- Qué Dockerfile utiliza cada servicio.
- Qué redes existen.
- Qué volúmenes se montan.
- Qué variables de entorno se utilizan.
- Qué dependencias tienen los servicios.

YAML no es un lenguaje de programación tradicional. Es un formato para escribir configuraciones estructuradas.

#### 4.3. Shell

Probablemente tendrás que utilizar scripts de shell para:

- Crear bases de datos.
- Crear usuarios.
- Inicializar servicios.
- Preparar directorios.
- Configurar WordPress.
- Arrancar correctamente los procesos.

Estos scripts deben estar bien hechos. No debes mantener un contenedor activo utilizando trucos como:

```bash
tail -f
```

o:

```bash
sleep infinity
```

El contenedor debe mantenerse vivo porque su proceso principal real está funcionando.

#### 4.4. Configuración de NGINX

También tendrás que escribir un archivo de configuración de NGINX.

Ahí definirás:

- El servidor.
- El dominio.
- El puerto HTTPS.
- Los certificados.
- Las versiones TLS permitidas.
- La ubicación de los archivos de WordPress.
- La comunicación con PHP-FPM.

#### 4.5. PHP y WordPress

No tienes que crear WordPress desde cero, pero sí debes entender:

- Que WordPress es una aplicación PHP.
- Que PHP-FPM ejecuta PHP.
- Que NGINX necesita comunicarse con PHP-FPM.
- Que WordPress necesita una base de datos.
- Que las credenciales de MariaDB deben coincidir con la configuración de WordPress.

#### 4.6. Makefile

Debes crear un `Makefile` en la raíz del proyecto.

Su función es proporcionar comandos sencillos para:

- Construir los servicios.
- Levantar la infraestructura.
- Detenerla.
- Eliminarla.
- Limpiar recursos si es necesario.

El `Makefile` debe utilizar `docker-compose.yml` para construir y ejecutar el proyecto.

### 5. Requisitos importantes del proyecto

#### 5.1. Utilizar una máquina virtual

Todo debe ejecutarse dentro de una máquina virtual.

La finalidad es que trabajes en un entorno controlado, parecido al que utilizarías en una infraestructura real.

#### 5.2. Utilizar Alpine o Debian

Las imágenes base de tus contenedores deben utilizar Alpine o Debian, concretamente una versión estable adecuada según lo que indique el subject.

No debes usar imágenes preparadas que ya contengan todo el servicio configurado.

#### 5.3. No utilizar `latest`

No debes utilizar etiquetas genéricas como:

```text
latest
```

La razón es que `latest` puede cambiar con el tiempo. Si una imagen cambia, tu proyecto podría dejar de funcionar de una manera imprevisible.

Es mejor indicar una versión concreta y controlada.

#### 5.4. No guardar contraseñas directamente en los Dockerfiles

No debes escribir las contraseñas directamente dentro de los `Dockerfile`.

Las credenciales deben gestionarse mediante variables de entorno, archivos de configuración apropiados o el mecanismo de secretos indicado por el proyecto.

También debes evitar subir contraseñas al repositorio Git.

#### 5.5. No utilizar ciertos trucos

Está prohibido utilizar mecanismos como:

- `--link`
- `network: host`
- `tail -f`
- `sleep infinity`
- Bucles infinitos usados únicamente para mantener vivo un contenedor

El proyecto quiere que entiendas cómo funcionan correctamente los procesos y los contenedores, no que los mantengas activos artificialmente.

### 6. ¿Qué significa PID 1?

Dentro de un contenedor, el primer proceso que se inicia normalmente tiene el identificador de proceso `PID 1`.

Ese proceso es muy importante porque:

- Es el proceso principal del contenedor.
- Si termina, el contenedor normalmente termina.
- Debe recibir correctamente las señales del sistema.
- Debe iniciar el servicio real del contenedor.

Por ejemplo:

- En el contenedor de MariaDB, el proceso principal debe ser MariaDB.
- En el contenedor de NGINX, debe ser NGINX.
- En el contenedor de WordPress, debe ejecutarse PHP-FPM correctamente.

No se debe iniciar un proceso falso únicamente para impedir que el contenedor termine.

### 7. Plan de trabajo: una fase cada día

El subject no establece obligatoriamente que tengas que hacerlo en días concretos. El siguiente calendario es una forma ordenada de organizar el trabajo.

### Día 1: Entender el proyecto y preparar el entorno

#### Objetivo

Comprender qué tienes que construir antes de escribir archivos.

#### Qué estudiar

- Qué es Docker.
- Qué es una imagen.
- Qué es un contenedor.
- Qué es una red Docker.
- Qué es un volumen.
- Diferencia entre una máquina virtual y un contenedor.
- Qué papel tiene NGINX.
- Qué papel tiene WordPress.
- Qué papel tiene MariaDB.
- Qué significa PHP-FPM.

#### Qué preparar

- La máquina virtual.
- El sistema operativo.
- Docker.
- Docker Compose.
- El repositorio Git.
- La estructura inicial de carpetas.

#### Resultado del día

Al terminar deberías poder explicar, sin mirar apuntes:

> “El navegador entra por NGINX, NGINX se comunica con WordPress/PHP-FPM y WordPress utiliza MariaDB para guardar los datos.”

No empieces todavía con el bonus. Primero entiende la arquitectura obligatoria.

### Día 2: Crear la estructura del proyecto

#### Objetivo

Organizar correctamente los archivos.

Una estructura posible será parecida a:

```text
Inception/
├── Makefile
├── README.md
├── USER_DOC.md
├── DEV_DOC.md
└── srcs/
    ├── docker-compose.yml
    ├── .env
    └── requirements/
        ├── nginx/
        ├── wordpress/
        └── mariadb/
```

La estructura exacta puede variar, pero debe ser clara y coherente con el subject.

#### Qué hacer

- Crear las carpetas de cada servicio.
- Crear los espacios para los `Dockerfile`.
- Crear el archivo de Compose.
- Crear el `Makefile`.
- Decidir dónde estarán los scripts.
- Decidir cómo se gestionarán las variables y los secretos.

#### Qué aprender

- Organización de un proyecto de infraestructura.
- Diferencia entre archivos de construcción, configuración y ejecución.
- Cómo evitar mezclar los archivos de un servicio con los de otro.

### Día 3: Construir MariaDB

#### Objetivo

Conseguir que MariaDB funcione correctamente de forma independiente.

#### Qué hacer

- Crear el `Dockerfile` de MariaDB.
- Elegir la imagen base permitida.
- Instalar MariaDB.
- Crear el script de inicialización.
- Configurar la base de datos.
- Crear el usuario necesario.
- Configurar las contraseñas sin escribirlas directamente en el `Dockerfile`.
- Preparar el volumen de datos.
- Configurar el proceso principal de MariaDB.

#### Qué comprobar

- El contenedor arranca.
- MariaDB está funcionando.
- La base de datos se crea.
- El usuario puede conectarse.
- Los datos permanecen después de reiniciar el contenedor.
- Las credenciales se están leyendo correctamente.

#### Qué debes entender

WordPress no guarda toda la información en sus archivos. Los usuarios, publicaciones, ajustes y otros datos importantes se guardan en MariaDB.

### Día 4: Preparar WordPress y PHP-FPM

#### Objetivo

Conseguir que WordPress funcione con PHP-FPM.

#### Qué hacer

- Crear el `Dockerfile` de WordPress.
- Instalar PHP-FPM y las dependencias necesarias.
- Instalar o preparar WordPress.
- Configurar los datos de conexión a MariaDB.
- Configurar PHP-FPM.
- Preparar el volumen de los archivos de WordPress.
- Asegurarte de que PHP-FPM escucha donde NGINX espera encontrarlo.

#### Qué comprobar

- WordPress puede iniciar.
- PHP-FPM está ejecutándose.
- WordPress puede comunicarse con MariaDB.
- La configuración de WordPress utiliza las variables correctas.
- Los archivos persisten en el volumen.

#### Qué debes entender

NGINX no ejecuta directamente el código PHP. NGINX recibe la petición y la envía a PHP-FPM, que procesa el PHP y devuelve el resultado.

### Día 5: Configurar NGINX y HTTPS

#### Objetivo

Hacer que el sitio sea accesible mediante HTTPS.

#### Qué hacer

- Crear el `Dockerfile` de NGINX.
- Instalar NGINX.
- Crear la configuración del servidor.
- Configurar el dominio local.
- Crear o preparar los certificados TLS.
- Permitir TLS 1.2 o TLS 1.3.
- Escuchar por el puerto `443`.
- Configurar la comunicación con WordPress/PHP-FPM.

#### Qué comprobar

- El dominio apunta a tu máquina.
- El navegador puede conectarse.
- La conexión utiliza HTTPS.
- NGINX es el único punto de entrada externo.
- NGINX puede encontrar a WordPress.
- Las páginas PHP se procesan correctamente.

#### Qué debes entender

HTTPS no es simplemente escribir `https` en la dirección. Necesitas:

- Un certificado.
- Una clave.
- Una configuración TLS.
- Una versión de protocolo permitida.
- Un servidor que escuche en el puerto correcto.

### Día 6: Crear la red, los volúmenes y Docker Compose

#### Objetivo

Conectar todos los servicios.

#### Qué hacer

En `docker-compose.yml` debes definir:

- El servicio de NGINX.
- El servicio de WordPress.
- El servicio de MariaDB.
- La red Docker.
- El volumen de WordPress.
- El volumen de MariaDB.
- Las variables de entorno.
- Las relaciones entre servicios.
- Las instrucciones para construir las imágenes.

#### Qué comprobar

- Todos los contenedores se construyen.
- Todos los contenedores arrancan.
- Los contenedores están conectados a la misma red.
- WordPress encuentra MariaDB.
- NGINX encuentra WordPress.
- Los volúmenes están montados en las rutas correctas.
- Los datos aparecen en `/home/usuario/data`.

#### Qué debes entender

Docker Compose sirve para describir la infraestructura completa de forma declarativa. En vez de lanzar manualmente muchos comandos, describes los servicios y Compose los coordina.

### Día 7: Crear y probar el Makefile

#### Objetivo

Controlar el proyecto con comandos sencillos.

#### Qué debería permitir el Makefile

Por ejemplo, comandos equivalentes a:

- Construir las imágenes.
- Levantar los contenedores.
- Parar los contenedores.
- Eliminar los contenedores.
- Limpiar los recursos del proyecto.

Los nombres concretos de los comandos dependen de cómo organices el proyecto.

#### Qué comprobar

- El proyecto puede iniciarse desde cero.
- El Makefile utiliza Docker Compose.
- No necesitas escribir manualmente una larga lista de comandos.
- El proyecto puede detenerse y volver a iniciarse.
- Los datos siguen existiendo.

### Día 8: Probar la persistencia y los errores

#### Objetivo

Comprobar que la infraestructura funciona incluso después de diferentes situaciones.

#### Pruebas importantes

- Detener los contenedores.
- Volver a iniciarlos.
- Eliminar los contenedores y reconstruirlos.
- Comprobar que WordPress sigue teniendo sus datos.
- Comprobar que MariaDB sigue teniendo sus datos.
- Revisar los logs.
- Comprobar que cada contenedor tiene su proceso principal correcto.
- Verificar que no hay comandos prohibidos.
- Confirmar que no hay contraseñas publicadas.

#### Qué aprender

Un proyecto no está terminado simplemente porque “arranca una vez”. Debe poder reiniciarse y mantener los datos.

### Día 9: Documentar el proyecto

#### Objetivo

Explicar claramente lo que has construido.

Debes preparar los documentos solicitados.

#### `README.md`

Debe explicar aspectos generales del proyecto, como:

- Qué es la infraestructura.
- Qué servicios contiene.
- Cómo están conectados.
- Qué es Docker.
- Diferencia entre Docker y máquinas virtuales.
- Diferencia entre imágenes y contenedores.
- Qué son los volúmenes.
- Qué es Docker Compose.
- Qué es NGINX.
- Qué es WordPress.
- Qué es MariaDB.
- Qué es HTTPS/TLS.
- Cómo se gestionan los secretos.
- Cómo se inicia el proyecto.

#### `USER_DOC.md`

Debe estar pensado para una persona que quiere utilizar el proyecto, no modificarlo.

Puede explicar:

- Qué hace el proyecto.
- Qué requisitos necesita el usuario.
- Cómo iniciar la infraestructura.
- Cómo detenerla.
- Cómo acceder al sitio.
- Dónde se encuentran los datos.
- Qué hacer si aparece un problema básico.

#### `DEV_DOC.md`

Debe estar pensado para una persona que quiere desarrollar o modificar el proyecto.

Puede explicar:

- Cómo está organizado el repositorio.
- Cómo se construye cada imagen.
- Cómo se conectan los servicios.
- Cómo funcionan los volúmenes.
- Cómo se gestionan las variables.
- Dónde modificar NGINX.
- Dónde modificar WordPress.
- Dónde modificar MariaDB.
- Cómo revisar logs.
- Cómo reconstruir los contenedores.

### Día 10: Preparar la evaluación y la defensa oral

#### Objetivo

Ser capaz de explicar y modificar tu propio proyecto.

En la evaluación no basta con enseñar que la página funciona. También pueden preguntarte por qué has tomado determinadas decisiones o pedirte que cambies algo.

#### Debes saber explicar

- Qué hace cada contenedor.
- Por qué hay tres servicios separados.
- Cómo se comunican entre ellos.
- Cómo funciona la red Docker.
- Qué datos se guardan en cada volumen.
- Por qué NGINX es el punto de entrada.
- Por qué se utiliza HTTPS.
- Qué hace PHP-FPM.
- Cómo se conecta WordPress a MariaDB.
- Qué ocurre si eliminas un contenedor.
- Qué ocurre si eliminas un volumen.
- Qué proceso es el principal de cada contenedor.
- Cómo se gestionan las contraseñas.
- Cómo se construyen las imágenes.
- Cómo inicia el proyecto el `Makefile`.

#### Recomendación

No memorices únicamente comandos. Entiende qué ocurre en cada paso.

Por ejemplo, debes poder explicar algo como:

> “Cuando el usuario visita el dominio, la petición llega a NGINX por HTTPS en el puerto 443. NGINX se comunica con PHP-FPM dentro de la red Docker. WordPress procesa la petición y consulta MariaDB para obtener los datos. Los archivos de WordPress y los datos de MariaDB se guardan en volúmenes, por lo que no desaparecen al recrear los contenedores.”

### 8. ¿Qué se evalúa principalmente?

La parte obligatoria es la más importante.

Si la infraestructura obligatoria no funciona correctamente, la parte adicional o bonus puede no tenerse en cuenta.

Se evalúa especialmente:

- Que los contenedores funcionen.
- Que los servicios estén separados.
- Que la red esté bien configurada.
- Que los volúmenes sean persistentes.
- Que HTTPS funcione.
- Que se utilicen las versiones TLS exigidas.
- Que los datos estén correctamente almacenados.
- Que las contraseñas no estén expuestas.
- Que no utilices mecanismos prohibidos.
- Que hayas creado tus propios Dockerfiles.
- Que el `Makefile` funcione.
- Que sepas explicar el código y la infraestructura.

### 9. ¿Qué es el bonus?

El bonus consiste en añadir servicios adicionales, por ejemplo:

- Redis.
- Un servidor FTP.
- Un sitio web estático que no sea PHP.
- Adminer.
- Otro servicio útil.

Pero debes tener claro el orden correcto:

```text
Primero: infraestructura obligatoria funcionando
Después: documentación y pruebas
Finalmente: bonus
```

No tiene sentido añadir Redis o Adminer si NGINX, WordPress o MariaDB todavía fallan.

### 10. Errores frecuentes que debes evitar

#### Copiar sin entender

Puedes utilizar documentación y buscar información, pero debes entender el resultado. Durante la defensa podrían preguntarte por cualquier archivo.

#### Guardar contraseñas en Git

Nunca debes subir contraseñas reales al repositorio.

#### Utilizar imágenes listas

El proyecto quiere que aprendas a construir tus propias imágenes. No debes resolverlo simplemente descargando imágenes que ya contengan todo configurado.

#### Utilizar `latest`

Esto hace que el resultado pueda cambiar sin que tú modifiques el proyecto.

#### Exponer todos los puertos

No todos los servicios deben estar accesibles desde fuera. La entrada externa debe ser NGINX.

#### Confundir volumen con contenedor

Un contenedor es el entorno donde se ejecuta un servicio. Un volumen es el lugar donde se conservan los datos.

#### Usar `tail -f` o bucles infinitos

Eso oculta problemas y no demuestra que el servicio esté funcionando correctamente.

#### Añadir el bonus demasiado pronto

La prioridad es que la infraestructura obligatoria funcione y pueda ser defendida oralmente.

### 11. Resumen muy sencillo

Este proyecto consiste en construir lo siguiente:

```text
Tu máquina virtual
        │
        ▼
Docker Compose
        │
        ├── NGINX
        │      └── HTTPS, puerto 443
        │
        ├── WordPress + PHP-FPM
        │      └── Aplicación web
        │
        └── MariaDB
               └── Base de datos
```

Los tres contenedores estarán conectados por una red Docker.

Los datos se guardarán en volúmenes persistentes:

```text
/home/usuario/data
```

El acceso será mediante un dominio local parecido a:

```text
https://tu_login.42.fr
```

El proyecto quiere que aprendas a construir, conectar, proteger, persistir y documentar una infraestructura web completa utilizando Docker.

La idea más importante que debes quedarte es esta:

> **NGINX recibe la petición segura del navegador, WordPress procesa la aplicación mediante PHP-FPM, y MariaDB almacena los datos. Docker mantiene cada servicio separado, Docker Compose los conecta y los volúmenes conservan la información.**
