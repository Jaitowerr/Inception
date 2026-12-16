#!/bin/sh

set -e

: "${DB_NAME:?DB_NAME is not set}"
: "${DB_USER:?DB_USER is not set}"
: "${DB_PASSWORD:?DB_PASSWORD is not set}"
: "${DB_HOST:?DB_HOST is not set}"

WP_PATH="/var/www/wordpress"

if [ ! -f "${WP_PATH}/wp-settings.php" ]; then
    echo "First run: downloading WordPress..."
    mkdir -p /var/www
    curl -fsSL https://downloads.wordpress.org/release/wordpress-7.1.5.tar.gz -o /tmp/wordpress.tar.gz
    tar -xzf /tmp/wordpress.tar.gz -C /var/www/
    rm -f /tmp/wordpress.tar.gz
fi

if [ ! -f "${WP_PATH}/wp-config.php" ]; then
    echo "Generating wp-config.php..."
    SALTS=$(curl -fsSL https://api.wordpress.org/secret-key/1.1/salt/)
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

chown -R www-data:www-data "${WP_PATH}"

attempt=0
max_attempts=30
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

exec php-fpm8.2 -F
