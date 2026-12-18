# USER_DOC

## Services

Mandatory services:

- **NGINX**: single entry point; serves the site over HTTPS on port 443.
- **WordPress (PHP-FPM)**: the website and its admin panel.
- **MariaDB**: WordPress database; not accessible from outside.

Bonus services:

- **static**: independent static site, served over HTTP on port 8080.
  It uses neither WordPress nor a database: it always returns the same page.
- **ftp**: FTP server that gives read and write access to the WordPress
  files, to upload and download files without logging into the machine.
- **adminer**: browser-based database management at port 8081.
- **backup**: scheduled MariaDB backups, stored in the `backup_data` volume.
- **redis**: WordPress object cache in its own container; it publishes no port
  and is only reachable from the project's internal network.

## Starting and stopping

From the root of the repository:

- `make`: builds the images and starts the project.
- `make down`: stops and removes the containers; the data is kept.
- `make re`: restarts the project, rebuilding the images.
- `make reset`: removes the MariaDB and WordPress data volumes but keeps
  `backup_data`. Afterwards, start again with `make up`.
- `make help`: shows the list of available targets.

**Warning:** `make reset` permanently deletes the persistent data of MariaDB and
WordPress. Backups in `backup_data` are preserved.

## Access

- Site: `https://aitorres.42.fr`
- Admin panel: `https://aitorres.42.fr/wp-admin`
- Bonus static site: `http://127.0.0.1:8080`

The certificate is self-signed, so the browser will show a warning that has
to be accepted. The domain must resolve to the machine where the
project runs (`hosts` file).

The static site uses no certificate or domain: it is opened over HTTP with the
address and port, and it shows no warning.

## Credentials

The WordPress accounts are created automatically on the first start, from the
`WP_*` variables in `srcs/.env`:

- Administrator: `aitorres`
- Regular user (Subscriber): `aitorres_wd`

Their passwords are kept outside the repository.

## FTP: uploading and downloading files

FTP is for moving files by hand: uploading an image, dropping a document or
downloading a copy of something that is already on the site. The FTP root is the root of
WordPress, so what you upload appears on the site and what is on the site you
can download. There is no separate folder that then has to be copied by hand.

### Connecting

With a graphical client such as FileZilla:

- Server: `127.0.0.1`
- Port: `21`
- User and password: those of `FTP_USER` and `FTP_PASSWORD` in `srcs/.env`
- Transfer mode: passive

From a terminal, with `curl`:

    # List the root of the WordPress volume through FTP.
    curl --user "$FTP_USER:$FTP_PASSWORD" ftp://127.0.0.1/

### Uploading a file

    # Upload a local file to the root of the WordPress volume.
    curl --user "$FTP_USER:$FTP_PASSWORD" -T archivo.txt ftp://127.0.0.1/archivo.txt

The file ends up in the volume and NGINX serves it as a static file, so it can be
opened in the browser at `https://aitorres.42.fr/archivo.txt`.

### Downloading a file

    # Download a file from the volume to the current directory.
    curl --user "$FTP_USER:$FTP_PASSWORD" ftp://127.0.0.1/archivo.txt -o archivo.txt

### Deleting a file

    # Delete a file from the volume over FTP.
    curl --user "$FTP_USER:$FTP_PASSWORD" ftp://127.0.0.1/ -Q 'DELE archivo.txt'

### What permissions uploaded files have

Files that were already in the volume belong to `www-data` with permissions
`775`. Those uploaded over FTP end up as `ftpuser` with permissions `644`, because
the server applies `local_umask=022`. WordPress can read them but not
rewrite them. If an uploaded file has to be modifiable by WordPress, its
permissions have to be adjusted inside the container.

### If the connection hangs

FTP uses two connections: a control one on port 21 and a data one. In
passive mode the server opens a high port from the range 21000-21010 and tells the
client which one to connect to. If that range is not reachable, the control connection
works but the transfer is left waiting. In that case, check
that the ports are published and that `FTP_PASV_ADDRESS` in `srcs/.env` holds
an address the client can reach.

## Checking that everything works

- `make ps`: all eight containers must show as `Up`: `mariadb`, `wordpress`,
  `nginx`, `static`, `ftp`, `adminer`, `backup` and `redis`.
- `make logs`: shows the services' logs in real time.
- `https://aitorres.42.fr` must load the site without going back to the installer.
- `http://127.0.0.1:8080` must show the bonus static site.
- FTP must list the volume's contents with the user from `srcs/.env`.



## Adminer (bonus)

Adminer lets you manage the WordPress database from the browser.
It opens at:

- `http://127.0.0.1:8081`

In the login form, select **MySQL** and fill in:

- **Server:** `mariadb`
- **User:** the value of `MYSQL_USER` in `srcs/.env`
- **Password:** the value of `MYSQL_PASSWORD` in `srcs/.env`
- **Database:** the value of `MYSQL_DATABASE` in `srcs/.env`

The server must be `mariadb`, not `localhost`: Adminer and MariaDB are in
different containers and communicate over the project's internal network. Do not
include the passwords in this document or in Git.

To start or stop Adminer without affecting the rest of the services:

- `make adminer_on`: starts Adminer.
- `make adminer_off`: stops Adminer.

On login, Adminer shows the database and its tables. Use it with care:
from here data can be modified or deleted.

If you access from another machine's browser and the page does not open, a
VirtualBox NAT rule for port `8081` may be needed. To access from the
virtual machine itself, open `http://127.0.0.1:8081`.


## Backups (bonus)

The project makes copies of the database so the site can be recovered if something
breaks. The copies are stored in their own volume, separate from MariaDB's,
so they survive even `make reset`.

### Running a backup now

    # Generate an immediate backup, without waiting for the daily one.
    make backup_now

The project also makes an automatic backup every day at 03:00. Nothing has to be
done for it to happen.

### Listing the stored backups

    # List the backups with their size and date.
    make backup_ls

Each backup is named `<database>_<date>.sql.gz`, with the date in UTC. Those of the last
7 days are kept; older ones are deleted automatically so the disk does not
fill up.

### Restoring a backup

    # Restore a specific backup; the name comes from make backup_ls.
    make backup_restore FILE=wordpress_20261216-021841.sql.gz

**Warning:** restoring replaces the current tables with those of the backup. Anything
created after that backup is lost. For a clean restore,
stop the project with `make down` first and start it again with `make up`
afterwards.

### Starting and stopping the service

- `make backup_on`: starts the backup service if it was stopped.
- `make backup_off`: stops it; the backups already stored remain.

### Checking that it works

- `make ps`: `srcs-backup-1` must appear in `Up` state.
- `make backup_now` must finish with three lines: dump start, file size
  and retention applied.
- `make backup_ls` must show at least one `.sql.gz` with a non-zero size.


## Redis cache (bonus)

Redis keeps WordPress's object cache in memory, so the queries and options the
site repeats are served without asking MariaDB again. It runs in its own
container and publishes no port: only WordPress reaches it, over the project's
internal network.

Nothing has to be configured by hand. On the first start, `init-wordpress.sh`
writes `WP_REDIS_HOST` and `WP_REDIS_PORT` into `wp-config.php`, installs and
activates the `redis-cache` plugin and enables the cache.

### Checking that it works

    # Plugin status inside WordPress: Connected, PhpRedis and Ping: 1.
    make redis_status

    # Empty the cache, request the site and show it refilled.
    make redis_demo

`make redis_demo` prints the number of keys, empties the cache, shows the `0`,
requests `https://aitorres.42.fr` and counts again. If the last number is greater
than zero, WordPress rebuilt the cache with a single visit.

### Listing the cached keys

    # Number of keys and a sample of their names.
    make redis_ls

The keys carry the `wp:` prefix and are recognisable: `wp:userlogins:<user>`,
`wp:post-queries:wp_query-...`, `wp:transient:...`.

### Starting and stopping the service

- `make redis_on`: starts the Redis container.
- `make redis_off`: stops it. WordPress keeps serving the site, only without
  cache.
- `make redis_clean`: empties the cache without stopping anything.

The cache is disposable: emptying it or losing it costs nothing, because
WordPress rebuilds it on the next visit. The real data stays in MariaDB.
