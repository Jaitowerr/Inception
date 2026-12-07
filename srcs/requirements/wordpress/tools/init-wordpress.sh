#!/bin/sh
# ============================================================
# init-wordpress.sh — ENTRYPOINT del contenedor WordPress
# Prepara la app en el arranque y deja php-fpm como PID 1.
# ============================================================

set -e # Aborta el script en el primer error

# Las credenciales llegan por entorno
# (la sintaxis ${VAR:?msg} mata el script con mensaje si falta la variable)
: "${DB_NAME:?DB_NAME is not set}"
: "${DB_USER:?DB_USER is not set}"
: "${DB_PASSWORD:?DB_PASSWORD is not set}"
: "${DB_HOST:?DB_HOST is not set}"

# Ruta wp
WP_PATH="/var/www/wordpress"

# Descargar WordPress si no existe, wp-settings.php es el corazón.
if [ ! -f "${WP_PATH}/wp-settings.php" ]; then
    echo "First run: downloading WordPress..."
    mkdir -p /var/www
    # -f falla si el servidor responde error; -sS silencioso pero muestra errores
    curl -fsSL https://downloads.wordpress.org/release/wordpress-7.1.5.tar.gz -o /tmp/wordpress.tar.gz
    # Descomprime en /var/www → crea /var/www/wordpress
    tar -xzf /tmp/wordpress.tar.gz -C /var/www/
    # El .tar.gz ya no hace falta dentro del contenedor
    rm -f /tmp/wordpress.tar.gz
fi

# wp-config.php si no existe , conecta con base datos, mariadb.
if [ ! -f "${WP_PATH}/wp-config.php" ]; then
    echo "Generating wp-config.php..."
    # Frases secretas (salts) oficiales que genera el API de WordPress
    SALTS=$(curl -fsSL https://api.wordpress.org/secret-key/1.1/salt/)
    # Heredoc: escribe el bloque completo; ${VAR} se expande con el valor real
    # Las dos últimas líneas de PHP definen ABSPATH y cargan wp-settings.php (sin ellas WordPress da error 500: wp() no existe)
    cat > "${WP_PATH}/wp-config.php" <<EOF
<?php
define('DB_NAME', '${DB_NAME}');
define('DB_USER', '${DB_USER}');
define('DB_PASSWORD', '${DB_PASSWORD}');
define('DB_HOST', '${DB_HOST}');
define('DB_CHARSET', 'utf8mb4');
define('DB_COLLATE', '');
${SALTS}
\$table_prefix = 'wp_';
if ( ! defined( 'ABSPATH' ) ) { define( 'ABSPATH', __DIR__ . '/' ); }
require_once ABSPATH . 'wp-settings.php';
EOF
fi

# --- Permisos para los workers ---
# Los workers corren como www-data: necesitan LEER el código y
# ESCRIBIR en el directorio (subidas de imágenes, plugins, etc.)
chown -R www-data:www-data "${WP_PATH}"

# --- Esperar a MariaDB con X reintentos ---
# Arrancan en paralelo y MariaDB puede tardar: reintento con contador
# (30 x 2s = 60s máximo). Nada de while true: si no hay BD, exit 1 y muere
attempt=0
max_attempts=30
# mysqli_report(OFF): modo antiguo donde mysqli_connect devuelve false en vez de lanzar excepción
# exit(...) ? 0 : 1 → código 0 si conecta, 1 si falla (el until repite mientras falle)
until php -r 'mysqli_report(MYSQLI_REPORT_OFF); exit(mysqli_connect(getenv("DB_HOST"), getenv("DB_USER"), getenv("DB_PASSWORD"), getenv("DB_NAME")) ? 0 : 1);' >/dev/null 2>&1; do
    attempt=$((attempt + 1))
    if [ "$attempt" -ge "$max_attempts" ]; then
        echo "ERROR: MariaDB not reachable at ${DB_HOST} after ${max_attempts} attempts" >&2
        exit 1
    fi
    echo "Waiting for MariaDB (${attempt}/${max_attempts})..."
    sleep 2
done
echo "MariaDB is reachable."

# --- Daemon real como PID 1 ---
# exec REEMPLAZA este script por php-fpm (no queda bash por detrás);
# -F = primer plano: el contenedor vive mientras php-fpm viva y recibe docker stop
exec php-fpm8.2 -F