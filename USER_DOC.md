# USER_DOC

## Servicios

- **NGINX**: único punto de entrada; sirve el sitio por HTTPS en el puerto 443.
- **WordPress (PHP-FPM)**: el sitio web y su panel de administración.
- **MariaDB**: base de datos de WordPress; no es accesible desde fuera.

## Arrancar y parar

Desde la raíz del repositorio:

- `make`: construye las imágenes y arranca el proyecto.
- `make down`: para y elimina los contenedores; los datos se conservan.
- `make re`: reinicia el proyecto reconstruyendo las imágenes.
- `make reset`: elimina también los volúmenes y sus datos. Después, hay que
  arrancar de nuevo con `make up`.
- `make help`: muestra la lista de targets disponibles.

**Atención:** `make reset` borra los datos persistentes de MariaDB y WordPress.v

## Acceso

- Sitio: `https://aitorres.42.fr`
- Panel de administración: `https://aitorres.42.fr/wp-admin`

El certificado es autofirmado, así que el navegador mostrará una advertencia
que hay que aceptar. El dominio debe resolver a la máquina donde corre el
proyecto (archivo `hosts`).

## Credenciales

Las contraseñas no están en el repositorio. Las variables de MariaDB están en un
archivo local `srcs/.env`, ignorado por Git, que hay que crear antes de arrancar.
Las cuentas de WordPress son:

- Administrador: `nimda_wp`
- Usuario normal (Suscriptor): `aitorres_wd`

Sus contraseñas se guardan fuera del repositorio.

## Comprobar que todo funciona

- `make ps`: los tres contenedores deben aparecer en estado `Up`.
- `make logs`: muestra los registros de los servicios en tiempo real.
- `https://aitorres.42.fr` debe cargar el sitio sin volver al instalador.