#!/bin/sh

set -e

: "${DB_NAME:?DB_NAME is not set}"
: "${DB_USER:?DB_USER is not set}"
: "${DB_PASSWORD:?DB_PASSWORD is not set}"
: "${DB_HOST:?DB_HOST is not set}"
: "${WP_URL:?WP_URL is not set}"
: "${WP_TITLE:?WP_TITLE is not set}"
: "${WP_ADMIN_USER:?WP_ADMIN_USER is not set}"
: "${WP_ADMIN_PASSWORD:?WP_ADMIN_PASSWORD is not set}"
: "${WP_ADMIN_EMAIL:?WP_ADMIN_EMAIL is not set}"
: "${WP_USER:?WP_USER is not set}"
: "${WP_USER_PASSWORD:?WP_USER_PASSWORD is not set}"
: "${WP_USER_EMAIL:?WP_USER_EMAIL is not set}"
: "${REDIS_HOST:?REDIS_HOST is not set}"
: "${REDIS_PORT:?REDIS_PORT is not set}"

WP_PATH="/var/www/wordpress"
WP_CLI="wp --allow-root --path=${WP_PATH}"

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

if [ -f "${WP_PATH}/wp-config.php" ]; then
    echo "Syncing wp-config.php with environment..."
    sed -i \
        -e "s|^define('DB_NAME',.*|define('DB_NAME', '${DB_NAME}');|" \
        -e "s|^define('DB_USER',.*|define('DB_USER', '${DB_USER}');|" \
        -e "s|^define('DB_PASSWORD',.*|define('DB_PASSWORD', '${DB_PASSWORD}');|" \
        -e "s|^define('DB_HOST',.*|define('DB_HOST', '${DB_HOST}');|" \
        "${WP_PATH}/wp-config.php"
fi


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

${WP_CLI} config set WP_REDIS_HOST "${REDIS_HOST}" --type=constant --anchor="require_once ABSPATH" --placement=before
${WP_CLI} config set WP_REDIS_PORT "${REDIS_PORT}" --type=constant --raw --anchor="require_once ABSPATH" --placement=before

if ! ${WP_CLI} core is-installed >/dev/null 2>&1; then
    echo "Installing WordPress at ${WP_URL}..."
    ${WP_CLI} core install \
        --url="${WP_URL}" \
        --title="${WP_TITLE}" \
        --admin_user="${WP_ADMIN_USER}" \
        --admin_password="${WP_ADMIN_PASSWORD}" \
        --admin_email="${WP_ADMIN_EMAIL}" \
        --skip-email
fi

if ! ${WP_CLI} user get "${WP_USER}" --field=ID >/dev/null 2>&1; then
    echo "Creating user ${WP_USER}..."
    ${WP_CLI} user create "${WP_USER}" "${WP_USER_EMAIL}" \
        --role=subscriber \
        --user_pass="${WP_USER_PASSWORD}"
fi

if ! ${WP_CLI} plugin is-installed redis-cache >/dev/null 2>&1; then
    echo "Installing Redis object cache plugin..."
    ${WP_CLI} plugin install redis-cache --activate
fi

${WP_CLI} redis enable

chown -R www-data:www-data "${WP_PATH}"

exec php-fpm8.2 -F