*This project has been created as part of the 42 curriculum by aitorres.*

<div align="center">

```
██╗ ███╗   ██╗  ██████╗ ███████╗ ██████╗  ████████╗ ██╗  ██████╗  ███╗   ██╗
██║ ████╗  ██║ ██╔════╝ ██╔════╝ ██╔══██╗ ╚══██╔══╝ ██║ ██╔═══██╗ ████╗  ██║
██║ ██╔██╗ ██║ ██║      █████╗   ██████╔╝    ██║    ██║ ██║   ██║ ██╔██╗ ██║
██║ ██║╚██╗██║ ██║      ██╔══╝   ██╔═══╝     ██║    ██║ ██║   ██║ ██║╚██╗██║
██║ ██║ ╚████║ ╚██████╗ ███████╗ ██║         ██║    ██║ ╚██████╔╝ ██║ ╚████║
╚═╝ ╚═╝  ╚═══╝  ╚═════╝ ╚══════╝ ╚═╝         ╚═╝    ╚═╝  ╚═════╝  ╚═╝  ╚═══╝
   A dream within a container, within a VM · aitorres
```

![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white)
![Debian](https://img.shields.io/badge/Debian-bookworm-A81D33?logo=debian&logoColor=white)
![NGINX](https://img.shields.io/badge/NGINX-TLS%201.2%2F1.3-009639?logo=nginx&logoColor=white)
![WordPress](https://img.shields.io/badge/WordPress-PHP--FPM-21759B?logo=wordpress&logoColor=white)
![MariaDB](https://img.shields.io/badge/MariaDB-003545?logo=mariadb&logoColor=white)
![School](https://img.shields.io/badge/school-42-black?logo=42&logoColor=white)

</div>

# Inception

## Table of contents

1. [Description](#1-description)
2. [Architecture](#2-architecture)
3. [Design decisions](#3-design-decisions)
4. [Instructions](#4-instructions)
5. [The services in detail](#5-the-services-in-detail)
6. [Docker Compose and Makefile](#6-docker-compose-and-makefile)
7. [Bonus](#7-bonus)
8. [FTP transfer tests](#8-ftp-transfer-tests)
9. [Problems I ran into](#9-problems-i-ran-into)
10. [Resources and AI usage](#10-resources-and-ai-usage)

Additional documentation at the root of the repository: [`USER_DOC.md`](USER_DOC.md) and [`DEV_DOC.md`](DEV_DOC.md), with Spanish versions in [`USER_DOC_es.md`](USER_DOC_es.md) and [`DEV_DOC_es.md`](DEV_DOC_es.md).

---

## 1. Description

Inception sets up a small web infrastructure with **Docker Compose** inside a **Debian virtual machine**. Each service runs in its own container, and every image is built from a Dockerfile written by me: no pre-built NGINX, WordPress or MariaDB image is pulled, only the `debian:bookworm` base.

The result is a working WordPress at `https://aitorres.42.fr`, with its database, its admin panel, and its data intact even if the containers are deleted.

### What is deployed

**Mandatory part:**

| Service | Image | What it does | Host port |
|---|---|---|---|
| `nginx` | `nginx:1.0` | Single entry point. HTTPS with TLS 1.2 and 1.3 | **443** |
| `wordpress` | `wordpress:1.0` | WordPress run by PHP-FPM (no NGINX inside) | none |
| `mariadb` | `mariadb:1.0` | WordPress database | none |

On top of these there are five **bonus** services (`static`, `ftp`, `adminer`, `backup` and `redis`), described in [section 7](#7-bonus).

And around them:

- A dedicated Docker network, `inception_net`.
- Three named volumes: `mariadb_data` (the database), `wordpress_data` (the site files) and `backup_data` (the bonus backups). Their data ends up in `/home/aitorres/data`.
- Two WordPress users: the administrator `nimda_wp` (the administrator's name cannot contain "admin") and a regular user, `aitorres_wd`.
- All containers restart automatically if they crash.

### What is in the repository

Everything is self-made except the base image:

- One Dockerfile per service, its configuration (`conf/`) and its startup script (`tools/`).
- `srcs/docker-compose.yml`, which ties it all together.
- A `Makefile` at the root that wraps Compose.
- This documentation.

```
.
├── Makefile
├── README.md
├── README_es.md
├── USER_DOC.md
├── USER_DOC_es.md
├── DEV_DOC.md
├── DEV_DOC_es.md
└── srcs/
    ├── .env                    (local, not in Git)
    ├── docker-compose.yml
    └── requirements/
        ├── adminer/    Dockerfile
        ├── backup/     Dockerfile · conf/ · tools/
        ├── ftp/        Dockerfile · conf/
        ├── mariadb/    Dockerfile · conf/ · tools/
        ├── nginx/      Dockerfile · conf/
        ├── redis/      Dockerfile · conf/
        ├── static/     Dockerfile · conf/
        └── wordpress/  Dockerfile · conf/ · tools/
```

---

## 2. Architecture

```
                        Browser
                            │  HTTPS :443
                            ▼
┌─ Debian VM ─────────────────────────────────────────────┐
│                                                         │
│  Docker network: inception_net                          │
│                                                         │
│    nginx ──── FastCGI :9000 ────► wordpress             │
│      │                              │   │               │
│      │ reads (read-only)            │   │ :3306         │
│      │                              │   ▼               │
│      ▼                              │  mariadb          │
│  wordpress_data ◄───────────────────┘   │               │
│       (wordpress reads and writes)      ▼               │
│                                    mariadb_data         │
│                                                         │
│  Docker data-root: /home/aitorres/data/docker           │
└─────────────────────────────────────────────────────────┘
```

The diagram shows only the mandatory part; the bonus services are in [section 7](#7-bonus).

How a request travels:

1. The browser reaches port 443, which only NGINX publishes. NGINX terminates TLS.
2. If a static file is requested (image, CSS, JS), NGINX reads it directly from the WordPress volume.
3. If a `.php` file is requested, NGINX passes it over FastCGI to `wordpress:9000`.
4. PHP-FPM runs WordPress, which queries `mariadb:3306`.
5. The response goes back along the same path.

Containers find each other by **service name** thanks to the Docker network's internal DNS; no IP address is written in any file. MariaDB and PHP-FPM publish no ports: they can only be reached from inside the network.

---

## 3. Design decisions

### Virtual machine vs Docker

| | Virtual machine | Docker container |
|---|---|---|
| What it isolates | A complete operating system, with its own kernel | A process, sharing the host kernel |
| Size | Gigabytes | Tens or hundreds of MB |
| Startup | Minutes | Seconds |
| Isolation | Stronger | Lighter (namespaces and cgroups) |

Both are used here: the VM is the environment the project requires and where Docker runs; inside it, each service is a container. The VM is the building and the containers are the rooms.

### Environment variables vs secrets

| | Environment variables | Docker secrets |
|---|---|---|
| How they reach the service | As process variables | As files in `/run/secrets/` |
| Shown by `docker inspect`? | Yes | No |
| Complexity | Minimal | The script has to read files |

I use environment variables loaded from `srcs/.env`, which is kept out of Git. There are never passwords in a Dockerfile (whatever is written there is baked into the image), nor in the scripts, nor in the compose file. Secrets would be the next step in security; here I preferred to keep things simple and readable.

### Docker network vs host network

With `network: host` the container uses the machine's network directly: there is no isolation, ports clash, and there are no service names. With a dedicated Docker network each container has its own IP, they resolve each other by name, and only what I declare in `ports:` is exposed to the outside. That is why I use `inception_net`. `network: host` and `links` are forbidden.

### Volumes vs bind mounts

| | Named volume | Bind mount |
|---|---|---|
| Who manages the path | Docker | Me, with a host path |
| Portability | High | Depends on the host's layout |
| In this project | Used for DB and WordPress | Forbidden for them |

To keep the data in `/home/aitorres/data` without using bind mounts, I change Docker's `data-root` to `/home/aitorres/data/docker`. That way the named volumes physically end up in `/home/aitorres/data/docker/volumes/`.

### Other decisions

- **`debian:bookworm` as the base:** it is the penultimate stable Debian release (the current stable one is 13, trixie), as the project requires.
- **Tag `1.0`, never `latest`**, and each image is named after its service.
- **PHP-FPM listens over TCP on 9000**, not on a Unix socket: a socket cannot be reached from another container.
- **Startup scripts end with `exec`:** the real service becomes PID 1, receives stop signals, and the container lives as long as it does. No `tail -f`, `sleep infinity` or infinite loops.
- **Bounded waits:** when a script waits for MariaDB it does so with a maximum of 30 attempts and then fails with a clear error.

---

## 4. Instructions

### Requirements

- A Debian virtual machine (I use Debian 13 on VirtualBox, with no graphical environment).
- Docker Engine and the Compose plugin.
- `make` and `git`.

### Installing Docker on Debian

From Docker's official repository (Debian's own packages lag behind):

```bash
sudo apt update
sudo apt install -y ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin make git
sudo usermod -aG docker $USER
```

Log out and back in so the `docker` group takes effect, and check with `docker run hello-world`.

### Storing the data in `/home/aitorres/data`

This is done on the machine (it is not in the repo) and **before** the first `make`:

```bash
sudo systemctl stop docker docker.socket
sudo mkdir -p /home/aitorres/data/docker
echo '{ "data-root": "/home/aitorres/data/docker" }' | sudo tee /etc/docker/daemon.json
sudo systemctl start docker
docker info --format '{{.DockerRootDir}}'
```

The last line must print `/home/aitorres/data/docker`.

### Creating the `.env` file

The `srcs/.env` file is not in Git. Create it with your own values. All variables are required except `FTP_PASV_ADDRESS` and `BACKUP_RETENTION_DAYS`, which are optional, and Compose aborts with a clear message if any required one is missing:

```env
MYSQL_ROOT_PASSWORD=<root_password>
MYSQL_DATABASE=wordpress
MYSQL_USER=wpuser
MYSQL_PASSWORD=<user_password>

WP_URL=https://aitorres.42.fr
WP_TITLE=Inception
WP_ADMIN_USER=nimda_wp
WP_ADMIN_PASSWORD=<admin_password>
WP_ADMIN_EMAIL=<admin_email>
WP_USER=aitorres_wd
WP_USER_PASSWORD=<subscriber_password>
WP_USER_EMAIL=<subscriber_email>

FTP_USER=ftpuser
FTP_PASSWORD=<ftp_password>
FTP_PASV_ADDRESS=127.0.0.1
BACKUP_RETENTION_DAYS=7
```

`FTP_PASV_ADDRESS` and `BACKUP_RETENTION_DAYS` are optional (the values shown are their defaults). Compose reads the file only because it sits next to `docker-compose.yml`.

### Configuring the domain

The domain `aitorres.42.fr` must point to the machine serving the site:

```bash
echo "127.0.0.1 aitorres.42.fr" | sudo tee -a /etc/hosts
```

### Build and start

From the repository root:

```bash
make
```

It builds the eight images, creates the network and the volumes, and starts the eight services (the three mandatory ones and the five bonus ones). Check them with:

```bash
make ps
```

### WordPress already installed

There is no installer to fill in. On first start, `init-wordpress.sh` downloads WordPress, generates `wp-config.php`, waits for MariaDB and installs the site with `wp-cli`: it creates the administrator `nimda_wp` and the subscriber `aitorres_wd` with the values from `srcs/.env`. Open `https://aitorres.42.fr` and the site is already set up; the admin panel is at `https://aitorres.42.fr/wp-admin`.

The installation is guarded by `wp core is-installed`, so rebooting the machine or recreating the containers does not repeat it. It only runs again if the `wordpress_data` volume is empty, for example after `make reset`.

On every start, the script syncs `wp-config.php` with the environment variables (`DB_NAME`, `DB_USER`, `DB_PASSWORD`, `DB_HOST`). That way a change in `.env` or in `docker-compose.yml` reaches the configuration file with a `make re`, without editing it by hand.

### Makefile commands

| Command | What it does |
|---|---|
| `make` / `make up` | Builds and starts everything |
| `make build` | Only builds the images |
| `make down` | Stops and removes containers and network. **Keeps the data** |
| `make re` | `down` + rebuild and start. Keeps the data |
| `make ps` | Container status |
| `make logs` | Live logs |
| `make reset` | Deletes the MariaDB and WordPress volumes, but keeps `backup_data` |
| `make help` | Command list |

The bonus targets are in [section 7](#7-bonus).

---

## 5. The services in detail

### MariaDB

**Dockerfile.** Starts from `debian:bookworm`, installs `mariadb-server` without recommended packages and cleans the apt cache. It then **empties `/var/lib/mysql`**: Debian pre-initializes it on install and, if left alone, the script would think data already exists and skip initialization.

**`60-override.cnf`.** Debian ships `bind-address = 127.0.0.1`, which would only accept connections from inside the container itself. This file sets `0.0.0.0` so WordPress can connect from the Docker network, and `skip-name-resolve` to avoid a DNS lookup on every connection. It is named `60-` because MariaDB reads files in alphabetical order and the last one wins: it is loaded after Debian's `50-server.cnf` and overrides it. Listening on `0.0.0.0` does not expose it to the outside because Compose does not publish 3306.

**`init-mariadb.sh`** (the `ENTRYPOINT`):

1. Checks that the four `MYSQL_*` variables are present; if any is missing, the container stops and says which.
2. If the volume is empty (first start): initializes the database, starts a temporary server with no networking, creates the database and the user with their permissions, and shuts the temporary server down.
3. Ends with `exec mysqld`, which becomes PID 1.

Initialization only happens the first time. That is why changing the passwords in `.env` afterwards does not affect an already-created database: you have to run `make reset`.

### WordPress + PHP-FPM

**Dockerfile.** Installs PHP-FPM and the extensions WordPress needs (`php-mysql`, `php-curl`, `php-gd`, `php-mbstring`, `php-xml`, `php-zip`), plus `curl` to download WordPress. It does not include NGINX.

**`www.conf`.** Configures the PHP-FPM pool: workers run as `www-data`, listen over TCP on `0.0.0.0:9000` and use `pm = dynamic` with its four limits (they are mandatory in that mode). Careful with comments: in PHP files only `;` starts a comment; a `#` breaks startup.

**`init-wordpress.sh`** (the `ENTRYPOINT`):

1. Checks the `MYSQL_*` and `WP_*` variables.
2. If there is no WordPress in the volume, downloads and extracts it.
3. If `wp-config.php` does not exist, generates it with the credentials from the variables; if it exists, syncs the four `DB_*` values with `sed`.
4. Waits for MariaDB with a maximum of 30 attempts.
5. Installs the site with `wp-cli` if it is not installed, and creates the subscriber if it does not exist.
6. Sets permissions for `www-data`.
7. Ends with `exec php-fpm8.2 -F`, which becomes PID 1.

### NGINX

**Dockerfile.** Installs NGINX and OpenSSL, and during the build generates a self-signed certificate for `aitorres.42.fr` (key without a passphrase so NGINX can start unattended, valid for one year). It removes Debian's default site so nothing listens on port 80, and starts with `daemon off;` to stay in the foreground.

**`inception.conf`.** Listens only on 443 with TLS 1.2 and 1.3. Serves the site's files from the WordPress volume (mounted read-only) and sends `.php` requests to `wordpress:9000`. The `try_files` directive passes any path that is not a real file to `index.php`, which is what makes WordPress permalinks work.

The certificate is self-signed, so the browser will warn that it does not trust it. That is expected in a test environment: the connection is encrypted all the same.

---

## 6. Docker Compose and Makefile

### `docker-compose.yml`

Each service is defined with:

- `build:` the folder of its Dockerfile and `image:` its name and tag.
- `restart: always`.
- `environment:` with variables taken from `.env` (using `${VAR:?message}`, which aborts if one is missing).
- `volumes:` and `networks:`.
- `depends_on:` for startup order: MariaDB, then WordPress, then NGINX. Note that it only orders startup; it does not wait for the service to be ready — the scripts handle waiting.

Among the mandatory services, only NGINX publishes a port (`443:443`). The bonus services also publish the documented ports. Compose adds the project name (`srcs`) as a prefix, so resources show up in Docker as `srcs_inception_net`, `srcs_mariadb_data`, `srcs_wordpress_data`, etc.

Credentials travel like this: Compose reads `srcs/.env`, substitutes each `${VARIABLE}` and passes it to the container as an environment variable; the script reads and uses it. The Dockerfiles never see `.env`, which is why there are no passwords inside the images.

### `Makefile`

Everything is run from the root and wraps `docker compose -p srcs -f srcs/docker-compose.yml`. There is no `clean`/`fclean`: the destructive target is called `reset` to make it clear that it deletes data.

---

## 7. Bonus

Five extra services, each with its own Dockerfile and container. They do not touch any of the mandatory images and publish the extra ports the project allows for the bonus.

| Service | Image | Purpose | Host port |
|---|---|---|---|
| `static` | `static:1.0` | Static HTML website | 8080 |
| `ftp` | `ftp:1.0` | FTP server over the WordPress volume | 21 and 21000-21010 |
| `adminer` | `adminer:1.0` | Web client for MariaDB | 8081 |
| `backup` | `backup:1.0` | Automatic database backups | none |
| `redis` | `redis:1.0` | WordPress object cache | none |

### Bonus targets

| Command | What it does |
|---|---|
| `make static_on` / `make static_off` | Starts or stops the static site |
| `make ftp_on` / `make ftp_off` | Starts or stops the FTP server |
| `make ftp_env FILE=<path>` | Uploads a file to the WordPress volume |
| `make ftp_down FILE=<name>` | Downloads a file from the volume to the machine |
| `make ftp_ls` | Lists the volume root over FTP |
| `make ftp_dele FILE=<name>` | Deletes a file from the volume |
| `make adminer_on` / `make adminer_off` | Starts or stops Adminer |
| `make backup_on` / `make backup_off` | Starts or stops the backup service |
| `make backup_now` | Runs a backup immediately |
| `make backup_ls` | Lists the stored backups |
| `make backup_restore FILE=<name>.sql.gz` | Restores a backup |
| `make backup_clean` | Deletes all backups without removing the volume |
| `make redis_on` / `make redis_off` | Starts or stops Redis |
| `make redis_ls` | Shows the number of cached keys and lists some of them |
| `make redis_clean` | Empties the Redis cache |
| `make redis_status` | Shows the Redis plugin status inside WordPress |
| `make redis_demo` | Empties the cache, requests the site and shows it refilled |

### Static site

A static website (a single `index.html`) served by NGINX in a separate container. It has no PHP, no WordPress, no database, no TLS and no volumes: NGINX always returns the same file. It listens on port 80 inside the container and Compose publishes it on 8080.

```bash
curl -I http://127.0.0.1:8080
```

To change the port (for example to 4444), edit the `ports:` of the `static` service to `"4444:80"` and run `make re`.

### FTP

A `vsftpd` server whose root **is** the WordPress root: what you upload over FTP shows up on the site, and what is on the site you can download. It mounts `wordpress_data` read-write.

- No anonymous access; the user is jailed in its folder.
- FTP uses two connections: control on 21 and data on another port. In passive mode the server opens a high port and tells the client, which is why the 21000-21010 range is published. The address it announces is `pasv_address` (default `127.0.0.1`, changed with `FTP_PASV_ADDRESS` without rebuilding the image).
- Uploaded files end up owned by `ftpuser` with `644` permissions: WordPress can read them but not rewrite them. The user cannot delete WordPress's files (`www-data`): `DELE` answers `550`, which is correct.
- `docker compose logs ftp` is empty even when it works (vsftpd logs through syslog); the real test is to connect.

Full details and tests are in [section 8](#8-ftp-transfer-tests).

### Adminer

A database client in the browser (a lightweight alternative to phpMyAdmin): Apache + PHP + the Debian `adminer` package, at `http://127.0.0.1:8081`. It stores nothing and mounts no volumes; it is just a MariaDB client, so deleting the container loses nothing.

To log in:

| Field | Value |
|---|---|
| System | MySQL |
| Server | `mariadb` (not `localhost`: that would be Adminer's own container) |
| User / password / database | The `MYSQL_*` values from `.env` |

The Dockerfile deletes Debian's welcome `index.html`, because Apache serves it before `index.php` and it was hiding Adminer.

### Backup

A container with `cron` and `mariadb-client` that dumps the database every day at 03:00 and stores it compressed (`.sql.gz`) in its **own volume**, `backup_data`.

Why a separate volume? It keeps the backups independent from the database's data. `make reset` removes the MariaDB and WordPress volumes but deliberately keeps `backup_data`, so the backups can be used to restore the site. Backups older than `BACKUP_RETENTION_DAYS` days (7 by default) are deleted automatically.

Technical detail: `cron` does not inherit the container's environment variables, so `entrypoint.sh` writes the credentials to `/etc/backup.env` (permissions `0600`) and the scheduled job loads it.

Restoring drops and recreates the tables in the dump; it does not merge data.

### Redis

WordPress object cache in its own container. WordPress stores frequently repeated queries and options in Redis and serves them from memory instead of asking MariaDB again.

#### How it is built

| File | What it does |
|---|---|
| `srcs/requirements/redis/Dockerfile` | `redis:1.0` image based on `debian:bookworm` with `redis-server`. It publishes no ports and mounts no volumes |
| `srcs/requirements/redis/conf/redis.conf` | Memory limit and `allkeys-lru` eviction policy: when full, Redis discards the least recently used data |
| `redis` service in `docker-compose.yml` | `restart: always`, `inception_net` network, no `ports`, no volume and no `depends_on` |
| `php-redis` in the `wordpress` Dockerfile | PHP extension that communicates with Redis (the PhpRedis client) |
| `init-wordpress.sh` | Writes `WP_REDIS_HOST` and `WP_REDIS_PORT` to `wp-config.php`, installs and activates the `redis-cache` plugin, and runs `wp redis enable` |

#### Why it does not publish port 6379

Only WordPress uses it, and WordPress is on the same Docker network. Publishing it would expose it to the host unnecessarily. It is reached by service name: `redis:6379`.

#### Why it has no volume

The cache is disposable: if it is lost, WordPress rebuilds it on the next visit. The actual data remains in `mariadb_data`.

#### The container and the plugin are two separate pieces

The bonus requires an additional service in its own container: that is the `redis` service. The `redis-cache` plugin is the client that uses it from inside WordPress. Without the container, there would be no Redis service to connect to; without the plugin, WordPress would not cache anything. Both pieces are in place.

#### Checking that it works

```bash
make redis_status
```

It should report `Status: Connected`, `Client: PhpRedis` and `Ping: 1`.

To prove that caching works, empty the cache and watch it refill:

```bash
make redis_demo
```

The demo prints the current key count, empties the cache, shows `0`, requests the site and counts again. A result such as `40 → 0 → 40` means WordPress rebuilt the cache after a single visit.

#### `make` commands

| Command | What it does |
|---|---|
| `make redis_on` | Starts the Redis container |
| `make redis_off` | Stops it. WordPress keeps serving the site, only without the cache |
| `make redis_ls` | Shows how many keys there are and lists some of them (they use the `wp:` prefix) |
| `make redis_clean` | Empties the cache with `flushall` |
| `make redis_status` | Shows the plugin status inside WordPress |
| `make redis_demo` | Empties the cache, requests the site and shows it refilled |

`REDIS_URL` (default `https://aitorres.42.fr`) is the URL requested by `redis_demo`. It can be changed without editing the Makefile: `make redis_demo REDIS_URL=https://other.domain`.

---

## 8. FTP transfer tests

The bonus adds an FTP server in its own container to upload and download files from the WordPress volume without entering the container. It is the only bonus service that writes to `wordpress_data` from outside WordPress.

### What it does and why

The FTP root **is** the WordPress root: what you upload shows up on the site, and what is on the site you can download. There is no separate folder that then has to be copied by hand.

### How it is built

| File | What it does |
|---|---|
| `srcs/requirements/ftp/Dockerfile` | `ftp:1.0` image on Debian bookworm with `vsftpd`. Creates `/var/run/vsftpd/empty` (an empty directory vsftpd requires for the chroot) and copies the configuration and startup script. Contains no passwords |
| `srcs/requirements/ftp/conf/vsftpd.conf` | No anonymous access, local users, write enabled, user jailed in its home, and passive mode in the 21000-21010 range |
| `srcs/requirements/ftp/conf/entrypoint.sh` | Checks the credentials, creates the user if it does not exist, sets its password, adds it to the `www-data` group, adjusts the volume's permissions, applies the passive address and launches `vsftpd` as the main process |
| `ftp` service in `docker-compose.yml` | Builds the image, publishes the ports, mounts `wordpress_data` read-write, depends on `wordpress` and uses `restart: always` |

### Ports and passive mode

FTP uses two connections: a control one and a data one. In passive mode the server opens a high port and tells the client which one to connect to, so that range is published too:

| Port | Purpose |
|---|---|
| `21` | Control channel |
| `21000-21010` | Data channel in passive mode |

The server announces an IP in that reply. If the client cannot reach it, the control connection works but the transfer hangs. That is why `vsftpd.conf` ships with `pasv_address=127.0.0.1` by default, and `entrypoint.sh` rewrites it on startup if `FTP_PASV_ADDRESS` is set. That way the same image works locally and from another machine without rebuilding anything.

### Credentials

They live in `srcs/.env`, next to the compose file:

| Variable | Description |
|---|---|
| `FTP_USER` | FTP user name. Required |
| `FTP_PASSWORD` | Its password. Required |
| `FTP_PASV_ADDRESS` | Address the server announces for the data channel. Optional (default `127.0.0.1`) |

If either required variable is missing, the container does not start and the entrypoint says so with a clear message. The passwords do not appear in the Dockerfile, the compose file or the image.

### Where files land and with what permissions

The container mounts `wordpress_data` at `/var/www/wordpress`, which is also the FTP user's home and jail. An uploaded file ends up at the volume root, right where NGINX looks for the site's files. That is why a `granjero.txt` uploaded over FTP opens at `https://aitorres.42.fr/granjero.txt`: NGINX serves it as a static file thanks to the `try_files $uri` in `inception.conf`.

| Files | Owner | Permissions |
|---|---|---|
| Those already in the volume (WordPress) | `www-data:www-data` (uid 33) | `775` |
| Those uploaded via FTP | `ftpuser:ftpuser` (uid 1000) | `644` (from `local_umask=022`) |

WordPress can read files uploaded over FTP but cannot rewrite them. And the FTP user can **not** delete WordPress's files: `DELE` answers `550 Delete operation failed`, which is the correct behavior.

### Start and check

From the repository root:

```bash
docker compose -f srcs/docker-compose.yml up -d ftp
docker compose -f srcs/docker-compose.yml ps
```

The `srcs-ftp-1` container must show as `Up` with port 21 and the 21000-21010 range published.

`docker compose logs ftp` is empty even though everything works: vsftpd logs through syslog and the container has no syslog daemon. The real test is to connect, not to read the logs.

### The port in the commands

The Makefile targets include `FTP_PORT ?= 21`, so by default they talk to port 21 and nothing needs to be touched. To try another port, pass it on the same line and that value applies only for that run:

```bash
make ftp_ls FTP_PORT=2121
```

Without the variable, the target goes back to 21. This lets you demonstrate a port change without editing the Makefile.

### FTP `make` commands

All are run from the repository root, inside the VM.

| Command | What it does |
|---|---|
| `make ftp_env FILE=<path>` | **Uploads** a file from the VM to the WordPress volume |
| `make ftp_down FILE=<name>` | **Downloads** a file from the WordPress volume to the VM |
| `make ftp_ls` | Lists the volume root |
| `make ftp_dele FILE=<name>` | Deletes a file from the volume (only `ftpuser`'s own) |

In `ftp_env`, `FILE` holds the file's local path and the name in the volume is derived automatically (the recipe keeps `notdir`). In `ftp_down`, `FILE` is the file's name in the volume, and it is saved in the directory you run `make` from.

### Test 1: upload a file from the VM to WordPress

**1. Create the file in the VM:**

```bash
printf 'granjero busca esposa\n' > ~/granjero.txt
ls -l ~/granjero.txt && cat ~/granjero.txt
```

It must show 22 bytes and the text `granjero busca esposa`.

**2. Upload it to the volume:**

```bash
cd ~/Inception
make ftp_env FILE=~/granjero.txt
```

It ends with `226 Transfer complete`.

**3. Check that it is inside:**

```bash
make ftp_ls
docker compose -f srcs/docker-compose.yml exec ftp ls -l /var/www/wordpress/granjero.txt
docker compose -f srcs/docker-compose.yml exec wordpress ls -l /var/www/wordpress/granjero.txt
curl -ks https://aitorres.42.fr/granjero.txt
```

| Command | What it proves |
|---|---|
| `make ftp_ls` | `granjero.txt` appears at the volume root, with uid 1000 |
| `exec ftp ls ...` | The FTP container sees it, with its owner and permissions |
| `exec wordpress ls ...` | The WordPress container sees it: it is the same volume |
| `curl -ks ...` | NGINX serves it over HTTPS (`-k` accepts the self-signed certificate) |

You can also open `https://aitorres.42.fr/granjero.txt` in the VM's browser. Seeing it on the web proves the file is in the volume and not in a stray folder inside the container.

### Test 2: download a file from WordPress to the VM

**1. Download it from the volume:**

```bash
cd ~/Inception
make ftp_down FILE=wp-cron.php
```

It ends with `226 Transfer complete` and 5617 bytes at 100 %. The file lands in the current directory, that is, in `~/Inception`, inside the repo.

**2. Check it:**

```bash
ls -l wp-cron.php
```

**3. Verify it was not corrupted.** A hash is a fingerprint of the content: if two copies give the same value, they are byte-for-byte identical.

```bash
sha256sum wp-cron.php
docker compose -f srcs/docker-compose.yml exec ftp sha256sum /var/www/wordpress/wp-cron.php
```

Both lines must show the **same hash**.

### Cleaning up afterwards

```bash
make ftp_dele FILE=granjero.txt
rm -f ~/Inception/wp-cron.php ~/granjero.txt
docker compose -f srcs/docker-compose.yml exec ftp ls -l /var/www/wordpress/granjero.txt
```

The last command must answer `No such file or directory`. Deleting `wp-cron.php` from the repo avoids cluttering `git status`.

### Alternative without `make`: using `curl`

This is what the `make` targets run underneath. Replace `<FTP_PASSWORD>` with the value of `FTP_PASSWORD` from `srcs/.env`.

| Action | Command |
|---|---|
| Upload | `curl -v --user ftpuser:<FTP_PASSWORD> -T ~/granjero.txt ftp://127.0.0.1/granjero.txt` |
| Download | `curl -v --user ftpuser:<FTP_PASSWORD> ftp://127.0.0.1/wp-login.php -o ~/wp-login.php` |
| List | `curl -s --user ftpuser:<FTP_PASSWORD> ftp://127.0.0.1/` |
| Delete | `curl -v --user ftpuser:<FTP_PASSWORD> ftp://127.0.0.1/ -Q 'DELE granjero.txt'` |

If you prefer a graphical client, FileZilla (or another) works just as well: host `127.0.0.1`, port `21`, user and password from `.env`, and passive mode.

### Connecting from another machine

To reach the FTP server from outside the VM, set `FTP_PASV_ADDRESS` to the VM's IP in `srcs/.env` and recreate the container (`make re`). That makes the server announce an address the client can reach. If there is NAT in between, you also need to forward port 21 and the 21000-21010 range.

---

## 9. Problems I ran into

| Symptom | Cause | Fix |
|---|---|---|
| `tar: /var/www: Cannot open` | No package creates that directory | `mkdir -p /var/www` before extracting |
| `unexpected END_OF_LINE` in `www.conf` | `#` comments in a PHP file | Use `;` (`#` is fine in MariaDB) |
| `Access denied for user 'wpuser'` | The password sent is not the stored one: `.env` is only applied on first start | Check `.env` or run `make reset` |
| MariaDB skipped initialization | Debian pre-initializes `/var/lib/mysql` on install | Empty it in the Dockerfile |
| It failed on the second start | Initialization was being repeated | Put it inside the empty-volume `if` |
| Error 500 in WordPress | `wp-settings.php` was not loaded at the end of `wp-config.php` | Add `ABSPATH` and the `require_once` |
| Containers in `Exited (255)` after shutdown | The VM was powered off while they were running | `restart: always` |
| A change is not applied | The image is a snapshot taken at build time | Edit and `make re` |
| Adminer shows the Debian page | `index.html` is served before `index.php` | Delete it in the Dockerfile |
| FTP connects but hangs on transfer | The client cannot reach the announced passive IP | Adjust `FTP_PASV_ADDRESS` |
| `Unable to locate placement anchor` when WordPress starts | `wp config set` looks for the standard WordPress comment, which is absent from the `wp-config.php` generated by the script | Pass the anchor explicitly: `--anchor="require_once ABSPATH" --placement=before` |

---

## 10. Resources and AI usage

### Documentation

- [Docker](https://docs.docker.com/) and [Dockerfile reference](https://docs.docker.com/reference/dockerfile/)
- [Dockerfile best practices](https://docs.docker.com/build/building/best-practices/)
- [Docker Compose](https://docs.docker.com/compose/)
- [Debian](https://www.debian.org/doc/)
- [NGINX](https://nginx.org/en/docs/)
- [MariaDB](https://mariadb.com/kb/en/documentation/)
- [PHP-FPM](https://www.php.net/manual/en/install.fpm.configuration.php)
- [WordPress](https://developer.wordpress.org/)
- [OpenSSL](https://docs.openssl.org/)
- [vsftpd](https://security.appspot.com/vsftpd.html)
- [Redis](https://redis.io/docs/latest/)

### AI usage

I used an AI assistant to understand Docker concepts, review the Dockerfiles and scripts against the subject, debug errors (PHP-FPM comments, FTP passive mode, container restarts) and organize this documentation. I wrote all the code myself, and tested and understood it in the VM before including it.
