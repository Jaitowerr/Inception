#!/bin/sh
set -e

# Environment variables injected by docker-compose (never hardcoded here)
: "${MYSQL_ROOT_PASSWORD:?MYSQL_ROOT_PASSWORD is not set}"
: "${MYSQL_DATABASE:?MYSQL_DATABASE is not set}"
: "${MYSQL_USER:?MYSQL_USER is not set}"
: "${MYSQL_PASSWORD:?MYSQL_PASSWORD is not set}"

DATA_DIR="/var/lib/mysql"
SOCK_DIR="/run/mysqld"

mkdir -p "$SOCK_DIR"        # -p por si alguna carpeta no existe entre medias se crea igual
chown mysql:mysql "$SOCK_DIR"   #cambia mysql usuario:grupo en la uta donde apunta mysql

# First run only: everything below runs when the volume is empty
if [ ! -d "$DATA_DIR/mysql" ]; then
    echo "First run: initializing MariaDB data directory..."
    chown -R mysql:mysql "$DATA_DIR"
    mariadb-install-db --user=mysql --datadir="$DATA_DIR" --skip-test-db >/dev/null

    # Temporary server, reachable only through the local socket
    mysqld --user=mysql --skip-networking --socket="$SOCK_DIR/mysqld.sock" &

    tries=0
    until mariadb-admin --socket="$SOCK_DIR/mysqld.sock" ping >/dev/null 2>&1; do
        tries=$((tries + 1))
        if [ "$tries" -ge 30 ]; then
            echo "Temporary MariaDB server did not become ready" >&2
            exit 1
        fi
        sleep 1
    done

    # Create database and users; passwords come from environment variables
    mariadb -u root --socket="$SOCK_DIR/mysqld.sock" <<EOF
ALTER USER 'root'@'localhost' IDENTIFIED BY '$MYSQL_ROOT_PASSWORD';
CREATE DATABASE IF NOT EXISTS $MYSQL_DATABASE CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
CREATE USER IF NOT EXISTS '$MYSQL_USER'@'%' IDENTIFIED BY '$MYSQL_PASSWORD';
GRANT ALL PRIVILEGES ON $MYSQL_DATABASE.* TO '$MYSQL_USER'@'%';
FLUSH PRIVILEGES;
EOF

    mariadb-admin --socket="$SOCK_DIR/mysqld.sock" --password="$MYSQL_ROOT_PASSWORD" shutdown
    echo "MariaDB initialized."
fi

# Every start (first or later): real server as the main process (PID 1)
echo "Starting MariaDB..."
exec mysqld --user=mysql