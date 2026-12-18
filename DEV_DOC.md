# DEV_DOC

## Architecture

The infrastructure runs on a Debian virtual machine and is managed with
Docker Compose. Each service is built locally from its own Dockerfile,
with no official service images and no `latest` tag.

Mandatory services:

- **NGINX**: HTTPS entry on port 443; serves WordPress's static files and
  forwards PHP requests to PHP-FPM.
- **WordPress**: runs PHP-FPM on port 9000 and connects to MariaDB.
- **MariaDB**: stores the WordPress database. Its port is not published
  on the host.

Bonus services:

- **static**: static site served by its own NGINX on the container's port 80,
  published on the host's 8080. It uses no PHP, no database, no TLS
  and no volumes.
- **ftp**: vsftpd server that gives read and write access to the WordPress
  volume over FTP, with the control channel on 21 and the passive data channel in the
  range 21000-21010.
- **adminer**: browser-based MariaDB client, published on port 8081.
- **backup**: scheduled MariaDB dumps stored in the `backup_data` volume.
- **redis**: WordPress object cache in its own container, on the internal
  network's port 6379, with no published port and no volume.

All eight services share the dedicated Docker network `inception_net`. They
discover each other by service name. `network: host` and `links` are not used.

## Structure

- `Makefile`: the project's usual commands.
- `srcs/docker-compose.yml`: definition of services, images, network and volumes.
- `srcs/.env`: local project variables; not versioned.
- `srcs/requirements/mariadb/`: Dockerfile, configuration and initialization script.
- `srcs/requirements/wordpress/`: Dockerfile, PHP-FPM configuration and startup script.
- `srcs/requirements/nginx/`: Dockerfile, TLS/NGINX configuration and certificate.
- `srcs/requirements/static/`: Dockerfile, `static.conf` and `index.html` of the static site.
- `srcs/requirements/ftp/`: Dockerfile, `vsftpd.conf` and `entrypoint.sh` of the FTP server.
- `srcs/requirements/adminer/`: Dockerfile for the web database client.
- `srcs/requirements/backup/`: Dockerfile, cron schedule and backup scripts.
- `srcs/requirements/redis/`: Dockerfile and `redis.conf` of the cache service.

## Local configuration

Compose reads the variables from a `.env` file located next to
`srcs/docker-compose.yml`, that is `srcs/.env`. That file is local and must not be
included in Git. Do not write credentials in Dockerfiles, scripts or
documentation.

MariaDB and WordPress variables:

- `MYSQL_ROOT_PASSWORD`: password of MariaDB's root account.
- `MYSQL_DATABASE`: name of the WordPress database.
- `MYSQL_USER`: database user.
- `MYSQL_PASSWORD`: that user's password.

FTP service variables:

- `FTP_USER`: FTP user name. Required.
- `FTP_PASSWORD`: that user's password. Required.
- `FTP_PASV_ADDRESS`: address the server announces for the passive data
  channel. Optional; if missing, `127.0.0.1` is used.
- `BACKUP_RETENTION_DAYS`: number of days to keep backups. Optional; defaults to `7`.

WordPress variables:

- `WP_URL`: public site URL stored in `siteurl` and `home`. Optional; defaults to `https://aitorres.42.fr`.
- `WP_TITLE`: site title. Optional; defaults to `Inception`.
- `WP_ADMIN_USER`: administrator username. Required. It is the 42 login, `aitorres`.
- `WP_ADMIN_PASSWORD`: administrator password. Required.
- `WP_ADMIN_EMAIL`: administrator email. Optional.
- `WP_USER`: second account, with the Subscriber role. Required.
- `WP_USER_PASSWORD`: that account's password. Required.
- `WP_USER_EMAIL`: that account's email. Optional.

Required variables are declared in the compose file with `:?`, so that if one is
missing the startup stops with a clear message instead of bringing up a
half-working container.

## Build and run

From the root of the repository:

- `make`: builds the images and starts the services.
- `make build`: builds the images without starting the services.
- `make ps`: shows the containers' status.
- `make logs`: follows the services' logs.
- `make down`: removes containers and network; keeps the volumes.
- `make re`: removes containers and network, rebuilds the images and starts
  the services again.
- `make reset`: removes the MariaDB and WordPress data volumes but keeps
  `backup_data`. Afterwards, start again with `make up`.
- `make help`: shows the list of available targets.

**Warning:** `make reset` permanently deletes the persistent data of MariaDB and
WordPress. Backups in `backup_data` are preserved.

To work with just one bonus service, without touching the rest:

    # Bring up only FTP, without recreating the other containers.
    docker compose -f srcs/docker-compose.yml up -d ftp

    # Bring up only the static site.
    docker compose -f srcs/docker-compose.yml up -d static

## Persistence and network

The named volumes `mariadb_data` and `wordpress_data` preserve,
respectively, the database and the WordPress files when the containers are
removed. `backup_data` stores database dumps separately and survives `make reset`.
The project uses the VM's Docker storage; the path configured for
`data-root` is `/home/aitorres/data/docker`.

`wordpress_data` is not used by a single service:

- `wordpress` mounts it at `/var/www/wordpress` with read and write access, because
  that is where the site lives and where WordPress writes its files.
- `nginx` mounts it at the same path read-only (`:ro`), because it only needs to
  read the files to serve them.
- `ftp` mounts it at the same path with read and write access, because its job is
  to upload and download files from that volume.

All three pointing to the same path is what makes a file uploaded over FTP
show up on the site without copying anything by hand.

## Published ports

Only the ports of services that must be reachable from outside are published
on the host:

- `443`: NGINX, the site's HTTPS entry.
- `8080`: bonus static site, towards port 80 of its container.
- `8081`: bonus Adminer interface.
- `21`: FTP control channel.
- `21000-21010`: FTP data channel in passive mode.

MariaDB (3306), PHP-FPM (9000) and Redis (6379) publish nothing: they are only
reachable from the project's internal network.

Passive mode needs its range published because the server opens a high port
for each transfer and tells the client which one to connect to. If that range is
not accessible, the control connection works but the transfer hangs. That is why `vsftpd.conf` carries `pasv_address=127.0.0.1` as the default
value and `entrypoint.sh` rewrites it at startup when
`FTP_PASV_ADDRESS` exists, so the same image works for local testing and for
connecting from another machine.

## TLS and domain

The site is served at `https://aitorres.42.fr`. The TLS certificate is
self-signed and generated when building the NGINX image; the browser may
show a trust warning. To access from another machine, the
domain must resolve to the VM's address.

The static site uses no TLS: it is served over HTTP at `http://127.0.0.1:8080`.

## Verification

1. Run `make`.
2. Run `make ps` and confirm that all eight services are in `Up` state:
   `mariadb`, `wordpress`, `nginx`, `static`, `ftp`, `adminer`, `backup` and
   `redis`.
3. Open `https://aitorres.42.fr` and verify that WordPress loads.
4. Log in at `/wp-admin` with a local WordPress account.
5. Open `http://127.0.0.1:8080` and verify that the static site responds.
6. Check FTP by listing the volume:

        # List the volume root with the bonus user.
        curl --user "$FTP_USER:$FTP_PASSWORD" ftp://127.0.0.1/

7. To check persistence, run `make down` and then `make`; confirm
   that the site is still installed and the data remains.

## Bonus: Adminer

Adminer is the bonus's web database client. It is built locally,
like the rest, and published on the host's port `8081` towards the container's `80`.

### Structure

- `srcs/requirements/adminer/Dockerfile`: image `adminer:1.0` on
  `debian:bookworm` with `apache2`, `libapache2-mod-php` and the `adminer` package.
- `srcs/docker-compose.yml`: `adminer` service, with `restart: always`,
  `depends_on: mariadb`, network `inception_net` and the `8081:80` mapping.

### Build decisions

Apache with `mod_php` is used rather than NGINX because Adminer is a single PHP file:
with `mod_php` Apache runs it without a pool, without `fastcgi_pass` and without a second
container. NGINX would need to talk to a separate PHP-FPM, which is exactly the
complexity the bonus does not benefit from.

The Debian package places the program at `/usr/share/adminer/adminer.php`. The
Dockerfile copies it to `/var/www/html/index.php` and deletes Debian's welcome
`index.html`: `DirectoryIndex` resolves `index.html` before
`index.php`, so without that deletion Apache served its welcome page and
Adminer was covered. The symptom was a `200 OK` with `Content-Length: 10701`,
the size of that page.

`ServerName localhost` is also set with `a2enconf` so Apache does not warn
on every start that it cannot resolve its own name.

### Connection

The server typed in the form is `mariadb`, the service name in the Compose
network, never `localhost`. The credentials are
`MYSQL_USER`, `MYSQL_PASSWORD` and `MYSQL_DATABASE` from `srcs/.env`; they are not
duplicated in the Dockerfile or the compose file. Adminer mounts no volumes: it is a
client and all the data stays in `mariadb_data`.

### Verification

1. `make ps` and confirm that `srcs-adminer-1` is `Up` with `8081->80/tcp`.
2. `curl -I http://127.0.0.1:8081` and check `Server: Apache/2.4.72 (Debian)`
   and the `adminer_sid` and `adminer_key` cookies.
3. Open `http://127.0.0.1:8081` and log in with server `mariadb`, the user and
   password from `.env` and the database `wordpress`.
4. Confirm that the `wp_*` tables are listed.

### Troubleshooting

- `docker compose logs adminer` is empty: Apache writes to
  `/var/log/apache2/` inside the container and not to standard output. This is not a
  failure.
- `curl: (56) Recv failure` right after recreating the container: Apache was still
  starting. Repeat the request a few seconds later.
- From another machine, `8081` needs its own NAT rule in VirtualBox. The
  rule applied live with `controlvm natpf1` is not saved in the VM's
  configuration; for it to travel in the OVA it has to be added with
  `modifyvm --natpf1` with the VM powered off.

### Makefile

`make adminer_on` brings up only the service and shows the URL;
`make adminer_off` stops it. Both follow the same pattern as `static_on`,
`static_off`, `ftp_on` and `ftp_off`.


## Bonus: Backup

MariaDB backup service. It is built locally, like the
rest, and publishes no port: it only writes to its volume.

### Structure

- `srcs/requirements/backup/Dockerfile`: image `backup:1.0` on
  `debian:bookworm` with `mariadb-client` and `cron`.
- `srcs/requirements/backup/conf/backup.cron`: daily task, copied to
  `/etc/cron.d/backup` with permissions `0644` and owner `root:root`.
- `srcs/requirements/backup/tools/backup.sh`: dump, compression and retention.
- `srcs/requirements/backup/tools/entrypoint.sh`: publishes the credentials and
  starts `cron` as the main process.
- `srcs/docker-compose.yml`: `backup` service, with `restart: always`,
  `depends_on: mariadb`, network `inception_net` and the `backup_data` volume.

### Build decisions

`cron -f` is the container's PID 1. It is a real foreground daemon, not a
wait loop, so it complies with the subject's rule and the container lives
as long as `cron` does. It is checked with:

    # It must print cron, not sh or tail.
    docker compose -f srcs/docker-compose.yml exec backup cat /proc/1/comm

`cron` does not inherit the container's environment, so a `mysqldump` launched from the
crontab would be left without credentials. The entrypoint writes
`/etc/backup.env` with `umask 077` before handing over control, and `backup.sh`
loads it with `set -a` and `.` at the start. The file ends up as `-rw------- root root`,
so only root can read it inside the container.

The crontab is copied without an extension because `cron` discards files in
`/etc/cron.d` whose name contains a dot. With `backup.cron` in place, the
task would never run and there would be no visible error.

The password is passed to `mysqldump` through `MYSQL_PWD` and not with `--password`, so
it does not appear in the container's process list.

`--single-transaction` gives a consistent dump without locking the tables, so
the backup does not interrupt WordPress while it runs. `--quick` dumps
row by row instead of loading the whole table into memory. `--databases` includes the
`CREATE DATABASE` and the `USE`, so restoring does not need to create the
database by hand.

### Variables

They are read from `srcs/.env`, next to the compose file:

- `MYSQL_DATABASE`, `MYSQL_USER`, `MYSQL_PASSWORD`: the same ones WordPress uses.
- `BACKUP_RETENTION_DAYS`: days of backups to keep. Optional; default
  7.

`MYSQL_HOST` is set in the compose file as `mariadb`, the service name on the
network. The credentials do not appear in the Dockerfile, the compose file or the
image.

### Volume

`backup_data` is mounted at `/backups` and is independent of `mariadb_data` on
purpose: `make reset` removes only the MariaDB and WordPress volumes while
preserving `backup_data`, so the backups remain available for restoration.

### Verification

1. `make ps` and confirm that `srcs-backup-1` is `Up` with the image `backup:1.0`.
2. `docker compose -f srcs/docker-compose.yml exec backup cat /proc/1/comm` must
   print `cron`.
3. `docker compose -f srcs/docker-compose.yml exec backup ls -l /etc/backup.env`
   must show `-rw------- 1 root root`.
4. `make backup_now` must finish with the three traces and a non-zero
   size.
5. `make backup_ls` must list the `.sql.gz` with its date.
6. To check that the scheduled task writes to the log, reproduce its line
   by hand:

        # Same redirection that backup.cron uses towards PID 1's stdout.
        docker compose -f srcs/docker-compose.yml exec backup sh -c '/usr/local/bin/backup.sh >> /proc/1/fd/1 2>&1'

        # Now the traces must appear in the service log.
        docker compose -f srcs/docker-compose.yml logs --tail=20 backup

### Troubleshooting

- `docker compose logs backup` is empty after `make backup_now`: it is not a failure.
  `make backup_now` uses `exec`, and the output of an `exec` goes to the terminal, not to
  PID 1's stdout. The `cron` task does write to the log because its line
  redirects to `/proc/1/fd/1`.
- The dump exists but is empty: `backup.sh` checks the size with `[ -s ]`
  and aborts with `set -e`, so a credentials failure leaves the error in the log
  instead of a half-valid file.
- Restoring drops and recreates the tables: `mysqldump` includes
  `--add-drop-table` by default. It is not a data merge.

### Makefile

`make backup_on` brings up only the service, `make backup_off` stops it,
`make backup_now` runs an immediate dump, `make backup_ls` lists the backups and
`make backup_restore FILE=<backup>` restores a specific one. They follow the same pattern
as `static_on`, `static_off`, `ftp_on`, `ftp_off`, `adminer_on` and `adminer_off`.


## Bonus: Redis

WordPress object cache. It is built locally, like the rest, and publishes no
port: it only answers WordPress over the internal network.

### Structure

- `srcs/requirements/redis/Dockerfile`: image `redis:1.0` on `debian:bookworm`
  with `redis-server`.
- `srcs/requirements/redis/conf/redis.conf`: memory limit and eviction policy.
- `srcs/docker-compose.yml`: `redis` service, with `restart: always`, network
  `inception_net`, no `ports`, no volume and no `depends_on`.
- `srcs/requirements/wordpress/Dockerfile`: `php-redis` extension, the PhpRedis
  client WordPress uses to talk to Redis.
- `srcs/requirements/wordpress/tools/init-wordpress.sh`: writes the Redis
  constants, installs and activates the plugin and enables the cache.

### Build decisions

`maxmemory 128mb` with `allkeys-lru` keeps the cache bounded: when it fills up,
Redis drops whatever has gone unused the longest instead of refusing writes. A
cache that grows without limit ends up competing for the VM's memory with
MariaDB and PHP-FPM.

No volume: the cache is disposable and WordPress rebuilds it on the next visit.
Persisting it would only add a volume to maintain for data that can be
regenerated.

No published port: only WordPress uses it and both sit on `inception_net`, so it
is reached as `redis:6379`. Publishing it would expose it to the host for
nothing.

No `depends_on: redis` in the `wordpress` service: the plugin retries the
connection, so a Redis that starts a second later does not block the site. The
site keeps working without cache until Redis answers.

### The constants in wp-config.php

`wp config set` inserts the constant before an anchor line. By default it looks
for WordPress's standard comment, which the `wp-config.php` generated by the
script does not have, so it aborted with `Unable to locate placement anchor` and,
with `set -e` and `restart: always`, the container entered a restart loop. The
anchor is passed explicitly:

    # Both constants go right above the require_once, before wp-settings.php loads.
    wp config set WP_REDIS_HOST "$REDIS_HOST" --type=constant --anchor="require_once ABSPATH" --placement=before

The call is idempotent: it runs on every start and leaves the same two lines.

### Variables

`REDIS_HOST` and `REDIS_PORT` are set in the compose file for the `wordpress`
service as `redis` and `6379`; they are not secrets and do not live in
`srcs/.env`. The script requires both and stops with a clear message if either
is missing.

### Verification

1. `make ps` and confirm that `srcs-redis-1` is `Up` with `6379/tcp` and no host
   mapping.
2. `docker compose -f srcs/docker-compose.yml exec redis redis-cli ping` must
   answer `PONG`.
3. `make redis_status` must answer `Status: Connected`, `Client: PhpRedis` and
   `Ping: 1`.
4. `make redis_demo` must show the count going from a positive number to `0` and
   back to a positive number after the request.
5. `make redis_ls` must list keys with the `wp:` prefix.

### Troubleshooting

- `Warning: 'redis' is not a registered wp command`: the `redis-cache` plugin is
  not active yet, so `wp redis` does not exist. Check it with
  `docker compose -f srcs/docker-compose.yml exec wordpress wp --allow-root --path=/var/www/wordpress plugin list`
  and confirm that `redis-cache` is `active` and `object-cache.php` is `dropin`.
- `Unable to locate placement anchor` on startup: the anchor is missing from the
  `wp config set` call, as explained above.
- `dbsize` returns `0` right after a restart: the cache was empty and no request
  had arrived yet. Open the site and count again.
- `--scan --pattern 'wp_*'` returns nothing: the separator is a colon, not an
  underscore. The prefix is `wp:`.

### Makefile

`make redis_on` brings up only the service, `make redis_off` stops it,
`make redis_ls` shows the keys, `make redis_clean` empties the cache,
`make redis_status` shows the plugin status and `make redis_demo` runs the
empty-request-count sequence. They follow the same pattern as `static_on`,
`static_off`, `ftp_on`, `ftp_off`, `adminer_on`, `adminer_off`, `backup_on` and
`backup_off`. `REDIS_URL` (default `https://aitorres.42.fr`) is the URL
`redis_demo` requests.
