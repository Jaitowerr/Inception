*This project has been created as part of the 42 curriculum by aitorres.*

<div align="center">

```
██╗███╗   ██╗ ██████╗███████╗██████╗ ████████╗██╗ ██████╗ ███╗   ██╗
██║████╗  ██║██╔════╝██╔════╝██╔══██╗╚══██╔══╝██║██╔═══██╗████╗  ██║
██║██╔██╗ ██║██║     █████╗  ██████╔╝   ██║   ██║██║   ██║██╔██╗ ██║
██║██║╚██╗██║██║     ██╔══╝  ██╔═══╝    ██║   ██║██║   ██║██║╚██╗██║
██║██║ ╚████║╚██████╗███████╗██║        ██║   ██║╚██████╔╝██║ ╚████║
╚═╝╚═╝  ╚═══╝ ╚═════╝╚══════╝╚═╝        ╚═╝   ╚═╝ ╚═════╝ ╚═╝  ╚═══╝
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
5. [The services inside](#5-the-services-inside)
6. [Docker Compose and Makefile](#6-docker-compose-and-makefile)
7. [Bonus](#7-bonus)
8. [Problems we ran into](#8-problems-we-ran-into)
9. [Resources and AI usage](#9-resources-and-ai-usage)

Additional documentation: [`USER_DOC.md`](USER_DOC.md) (for people who use the site) and [`DEV_DOC.md`](DEV_DOC.md) (for people who maintain it).

---

## 1. Description

Inception sets up a small web infrastructure with **Docker Compose** inside a **Debian virtual machine**. Each service runs in its own container and each image is built from a Dockerfile written by me: no prebuilt NGINX, WordPress or MariaDB image is downloaded, only the `debian:bookworm` base.

The result is a WordPress site running at `https://aitorres.42.fr`, with its database, its admin panel and its data intact even if the containers are deleted.

### What is set up

| Service | Image | What it does | Host port |
|---|---|---|---|
| `nginx` | `nginx:1.0` | Single entry point. HTTPS with TLS 1.2 and 1.3 | **443** |
| `wordpress` | `wordpress:1.0` | WordPress run by PHP-FPM (no NGINX inside) | none |
| `mariadb` | `mariadb:1.0` | WordPress database | none |

And around them:

- A dedicated Docker network, `inception_net`.
- Two named volumes: `mariadb_data` (the database) and `wordpress_data` (the site files). Their data ends up in `/home/aitorres/data`.
- Two WordPress users: the administrator `nimda_wp` (the name cannot contain "admin") and a regular user `aitorres_wd`.
- All containers restart automatically if they go down.

### What is in the repository

Everything is self-made except the base image:

- One Dockerfile per service, its configuration (`conf/`) and its startup script (`tools/`).
- `srcs/docker-compose.yml`, which ties everything together.
- A `Makefile` at the root that wraps Compose.
- This documentation.

```
.
├── Makefile
├── README.md
├── USER_DOC.md
├── DEV_DOC.md
└── srcs/
    ├── .env                      (local, not in Git)
    ├── docker-compose.yml
    └── requirements/
        ├── mariadb/    Dockerfile · conf/60-override.cnf · tools/init-mariadb.sh
        ├── wordpress/  Dockerfile · conf/www.conf · tools/init-wordpress.sh
        ├── nginx/      Dockerfile · conf/inception.conf
        └── bonus/      static · ftp · adminer · backup
```

---

## 2. Architecture

```
                    Browser
                        │  HTTPS :443
                        ▼
┌─────────────────── Debian VM ────────────────────────────┐
│  ┌────────────── inception_net network ──────────────┐   │
│  │                                                   │   │
│  │   nginx ──── FastCGI :9000 ────► wordpress        │   │
│  │     │                               │             │   │
│  │     │ (read-only)                   │ :3306       │   │
│  │     ▼                               ▼             │   │
│  │  wordpress_data ◄──────────────  mariadb          │   │
│  │                                     │             │   │
│  │                                mariadb_data       │   │
│  └───────────────────────────────────────────────────┘   │
│  Docker data-root: /home/aitorres/data/docker            │
└──────────────────────────────────────────────────────────┘
```

How a request travels:

1. The browser reaches port 443, which only NGINX publishes. NGINX terminates TLS.
2. If a static file (image, CSS, JS) is requested, NGINX reads it directly from the WordPress volume.
3. If a `.php` file is requested, NGINX passes it over FastCGI to `wordpress:9000`.
4. PHP-FPM runs WordPress, which queries `mariadb:3306`.
5. The response goes back the same way.

Containers find each other by **service name** thanks to the Docker network's internal DNS; no IP is written in any file. MariaDB and PHP-FPM do not publish ports: they can only be reached from inside the network.

---

## 3. Design decisions

### Virtual machine vs Docker

| | Virtual machine | Docker container |
|---|---|---|
| What it isolates | A whole operating system, with its own kernel | A process, sharing the host's kernel |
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

I use environment variables loaded from `srcs/.env`, which is kept out of Git. There are never passwords in a Dockerfile (whatever is written there is baked into the image), nor in the scripts, nor in the compose file. Secrets would be the next step in security; here I preferred to keep it simple and readable.

### Docker network vs host network

With `network: host` the container uses the machine's network directly: there is no isolation, ports collide and there are no service names. With a dedicated Docker network each container has its own IP, they resolve by name and only what I declare in `ports:` is exposed. That is why I use `inception_net`. `network: host` and `links` are forbidden.

### Volumes vs bind mounts

| | Named volume | Bind mount |
|---|---|---|
| Who manages the path | Docker | Me, with a host path |
| Portability | High | Depends on the host's structure |
| In this project | Used for DB and WordPress | Forbidden for them |

To keep the data in `/home/aitorres/data` without using bind mounts, I change Docker's `data-root` to `/home/aitorres/data/docker`. This way the named volumes end up physically in `/home/aitorres/data/docker/volumes/`.

### Other decisions

- **`debian:bookworm` as the base:** it is the penultimate stable Debian version (the current stable is 13, trixie), as the project requires.
- **Tag `1.0`, never `latest`**, and each image is named the same as its service.
- **PHP-FPM listens over TCP on 9000**, not on a Unix socket: a socket cannot be reached from another container.
- **Startup scripts end with `exec`:** the real service becomes PID 1, receives stop signals and the container lives as long as it does. No `tail -f`, `sleep infinity` or infinite loops.
- **Bounded waits:** when a script waits for MariaDB it does so with a maximum of 30 attempts and then fails with a clear error.

---

## 4. Instructions

### Requirements

- A Debian virtual machine (I use Debian 13 on VirtualBox, with no graphical environment).
- Docker Engine and the Compose plugin.
- `make` and `git`.

### Installing Docker on Debian

From Docker's official repository (Debian's packages lag behind):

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

The `srcs/.env` file is not in Git. Create it with your own values:

```env
MYSQL_ROOT_PASSWORD=<root_password>
MYSQL_DATABASE=wordpress
MYSQL_USER=wpuser
MYSQL_PASSWORD=<user_password>
```

Compose reads it automatically because it sits next to `docker-compose.yml`. If a variable is missing, it stops with a clear message.

### Configuring the domain

The domain `aitorres.42.fr` has to point to the machine serving the site:

```bash
echo "127.0.0.1 aitorres.42.fr" | sudo tee -a /etc/hosts
```

### Build and start

From the root of the repository:

```bash
make
```

It builds the three images, creates the network and the volumes and starts everything. Check that the three containers are `Up`:

```bash
make ps
```

### Installing WordPress (first time only)

Open `https://aitorres.42.fr` (accept the self-signed certificate warning) and follow the installer:

1. Language and site title.
2. Create the administrator `nimda_wp`.
3. Under *Users → Add New*, create `aitorres_wd` with the Subscriber role.

The admin panel is at `https://aitorres.42.fr/wp-admin`.

### Makefile commands

| Command | What it does |
|---|---|
| `make` / `make up` | Builds and starts everything |
| `make build` | Only builds the images |
| `make down` | Stops and removes containers and network. **Keeps the data** |
| `make re` | `down` + rebuild and start. Keeps the data |
| `make ps` | Container status |
| `make logs` | Live logs |
| `make reset` | Like `down` but **also deletes the volumes**: the DB and the WordPress files are lost |
| `make help` | List of commands |

---

## 5. The services inside

### MariaDB

**Dockerfile.** It starts from `debian:bookworm`, installs `mariadb-server` without recommended packages and cleans the apt cache. It then **empties `/var/lib/mysql`**: Debian pre-initializes it on install and, if left alone, the script would think data already exists and skip initialization.

**`60-override.cnf`.** Debian ships `bind-address = 127.0.0.1`, which would only accept connections from inside the container itself. This file sets `0.0.0.0` so WordPress can connect from the Docker network, and `skip-name-resolve` to avoid DNS lookups on every connection. It is called `60-` because MariaDB reads files in alphabetical order and the last one wins: this way it loads after Debian's `50-server.cnf` and overrides it. Listening on `0.0.0.0` does not expose it to the outside because Compose does not publish 3306.

**`init-mariadb.sh`** (it is the `ENTRYPOINT`):

1. Checks that the four `MYSQL_*` variables are present; if any is missing, the container stops and says which one.
2. If the volume is empty (first start): initializes the database, starts a temporary server with no networking, creates the database and the user with their permissions, and shuts the temporary server down.
3. Ends with `exec mysqld`, which becomes PID 1.

Initialization only happens the first time. That is why changing the passwords in `.env` afterwards does not affect an already-created database: you have to run `make reset`.

### WordPress + PHP-FPM

**Dockerfile.** It installs PHP-FPM and the extensions WordPress needs (`php-mysql`, `php-curl`, `php-gd`, `php-mbstring`, `php-xml`, `php-zip`), plus `curl` to download WordPress. It contains no NGINX.

**`www.conf`.** It configures the PHP-FPM pool: workers run as `www-data`, listen over TCP on `0.0.0.0:9000` and use `pm = dynamic` with its four limits (they are mandatory in that mode). Watch out for comments: in PHP files only `;` starts a comment; a `#` breaks startup.

**`init-wordpress.sh`** (it is the `ENTRYPOINT`):

1. Checks the `DB_*` variables.
2. If there is no WordPress in the volume, downloads and extracts it.
3. If `wp-config.php` does not exist, generates it with the credentials from the variables.
4. Adjusts permissions for `www-data`.
5. Waits for MariaDB with a maximum of 30 attempts.
6. Ends with `exec php-fpm8.2 -F`, which becomes PID 1.

### NGINX

**Dockerfile.** It installs NGINX and OpenSSL, and during the build generates a self-signed certificate for `aitorres.42.fr` (key without a passphrase, so NGINX starts on its own, valid for one year). It deletes Debian's default site so nothing listens on port 80, and starts with `daemon off;` to stay in the foreground.

**`inception.conf`.** It listens only on 443 with TLS 1.2 and 1.3. It serves the site files from the WordPress volume (mounted read-only) and sends `.php` requests to `wordpress:9000`. The `try_files` directive hands any path that is not a real file to `index.php`, which is what makes WordPress permalinks work.

The certificate is self-signed, so the browser will warn that it does not trust it. This is expected in a test environment: the connection is still encrypted.

---

## 6. Docker Compose and Makefile

### `docker-compose.yml`

Each service is defined with:

- `build:` the folder of its Dockerfile and `image:` its name and tag.
- `restart: always`.
- `environment:` with variables taken from `.env` (using `${VAR:?message}`, which aborts if one is missing).
- `volumes:` and `networks:`.
- `depends_on:` for the startup order: MariaDB, then WordPress, then NGINX. Note that it only orders the start, it does not wait for the service to be ready; the scripts take care of waiting.

Only NGINX has `ports: "443:443"`. Compose adds the project name (`srcs`) as a prefix, so resources show up in Docker as `srcs_inception_net`, `srcs_mariadb_data`, `srcs_wordpress_data`, etc.

Credentials travel like this: Compose reads `srcs/.env`, substitutes each `${VARIABLE}` and passes it to the container as an environment variable; the script reads it and uses it. The Dockerfiles never see `.env`, which is why there are no passwords inside the images.

### `Makefile`

Everything runs from the root and wraps `docker compose -f srcs/docker-compose.yml`. There is no `clean`/`fclean`: the destructive one is called `reset` so it is clear that it deletes data.

---

## 7. Bonus

Four extra services, each with its own Dockerfile and container. They do not touch any image of the mandatory part and publish the extra ports the project allows for the bonus.

| Service | Image | Purpose | Host port |
|---|---|---|---|
| `static` | `static:1.0` | Static HTML website | 8080 |
| `ftp` | `ftp:1.0` | FTP server over the WordPress volume | 21 and 21000-21010 |
| `adminer` | `adminer:1.0` | Web client for MariaDB | 8081 |
| `backup` | `backup:1.0` | Automatic database backups | none |

### Extra `.env` variables

```env
FTP_USER=ftpuser
FTP_PASSWORD=<ftp_password>
FTP_PASV_ADDRESS=127.0.0.1
BACKUP_RETENTION_DAYS=7
```

`FTP_PASV_ADDRESS` and `BACKUP_RETENTION_DAYS` are optional (those are their default values).

### Static site

A static website (an `index.html`) served by NGINX in a separate container. It has no PHP, no WordPress, no database, no TLS and no volumes: NGINX always returns the same file. It listens on the container's port 80 and Compose publishes it on 8080.

```bash
curl -I http://127.0.0.1:8080
```

To change the port (for example to 4444), edit the `ports:` of the `static` service to `"4444:80"` and run `make re`.

### FTP

A `vsftpd` server whose root **is** the WordPress root: what you upload over FTP shows up on the site, and what is on the site you can download. It mounts `wordpress_data` read-write.

- No anonymous access; the user is jailed in their folder.
- FTP uses two connections: control on 21 and data on another port. In passive mode the server opens a high port and tells the client, which is why the range 21000-21010 is published. The address it announces is `pasv_address` (default `127.0.0.1`, changed with `FTP_PASV_ADDRESS` without rebuilding the image).
- Uploaded files end up owned by `ftpuser` with `644` permissions: WordPress can read them but not rewrite them. WordPress files (`www-data`) cannot be deleted by it: `DELE` answers `550`, which is correct.
- `docker compose logs ftp` is empty even when it works (vsftpd uses syslog); the real test is connecting.

**Uploading and downloading files** (from the repo root, on the machine where Docker runs):

| | With `make` | Without `make` |
|---|---|---|
| Upload | `make ftp_env FILE=~/granjero.txt` | `curl -v --user ftpuser:<FTP_PASSWORD> -T ~/granjero.txt ftp://127.0.0.1/granjero.txt` |
| Download | `make ftp_down FILE=wp-cron.php` | `curl -v --user ftpuser:<FTP_PASSWORD> ftp://127.0.0.1/wp-cron.php -o ~/wp-cron.php` |
| List | `make ftp_ls` | `curl -s --user ftpuser:<FTP_PASSWORD> ftp://127.0.0.1/` |
| Delete | `make ftp_dele FILE=granjero.txt` | `curl -v --user ftpuser:<FTP_PASSWORD> ftp://127.0.0.1/ -Q 'DELE granjero.txt'` |

`ftp_down` saves the file in the directory from which you run `make`.

**Checking that an uploaded file is on the site:**

```bash
docker compose -f srcs/docker-compose.yml exec ftp ls -l /var/www/wordpress/granjero.txt
curl -ks https://aitorres.42.fr/granjero.txt
```

If it shows up over HTTPS, it is in the volume and NGINX serves it as a static file.

### Adminer

A database client in the browser (a lightweight alternative to phpMyAdmin): Apache + PHP + the Debian `adminer` package, at `http://127.0.0.1:8081`. It stores nothing and mounts no volumes; it is just a MariaDB client, so if you delete the container nothing is lost.

To log in:

| Field | Value |
|---|---|
| System | MySQL |
| Server | `mariadb` (not `localhost`: that would be the Adminer container itself) |
| User / password / database | The `MYSQL_*` values from `.env` |

The Dockerfile deletes Debian's welcome `index.html`, because Apache serves it before `index.php` and it was covering Adminer.

```bash
make adminer_on
make adminer_off
```

### Backup

A container with `cron` and `mariadb-client` that dumps the database every day at 03:00 and stores it compressed (`.sql.gz`) in its **own volume**, `backup_data`.

Why a separate volume? Because `make reset` deletes the project's volumes: if the copies were inside the MariaDB volume, they would disappear with it. This way they survive and can be used to restore. Copies older than `BACKUP_RETENTION_DAYS` days (7 by default) are deleted automatically.

Technical detail: `cron` does not inherit the container's environment variables, so `entrypoint.sh` writes the credentials to `/etc/backup.env` (permissions `0600`) and the scheduled task loads it.

```bash
make backup_on
make backup_now
make backup_ls
make backup_restore FILE=<name>.sql.gz
make backup_off
```

Restoring drops and recreates the dump's tables; it does not merge data.

---

## 8. Problems we ran into

| Symptom | Cause | Solution |
|---|---|---|
| `tar: /var/www: Cannot open` | No package creates that directory | `mkdir -p /var/www` before extracting |
| `unexpected END_OF_LINE` in `www.conf` | Comments with `#` in a PHP file | Use `;` (in MariaDB `#` is fine) |
| `Access denied for user 'wpuser'` | The password sent is not the stored one: `.env` is only applied on the first start | Check `.env` or run `make reset` |
| MariaDB skipped initialization | Debian pre-initializes `/var/lib/mysql` on install | Empty it in the Dockerfile |
| Failed on the second start | Initialization was repeated | Put it inside the empty-volume `if` |
| Error 500 in WordPress | `wp-settings.php` was not loaded at the end of `wp-config.php` | Add `ABSPATH` and the `require_once` |
| Containers in `Exited (255)` after shutdown | The VM was powered off with them running | `restart: always` |
| A change is not applied | The image is a snapshot of the moment of the build | Edit and `make re` |
| Adminer shows the Debian page | `index.html` is served before `index.php` | Delete it in the Dockerfile |
| FTP connects but hangs on transfer | The client cannot reach the announced passive IP | Adjust `FTP_PASV_ADDRESS` |

---

## 9. Resources and AI usage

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

### AI usage

I used an AI assistant to understand Docker concepts, review the Dockerfiles and scripts against the subject, debug errors (PHP-FPM comments, FTP passive mode, container restarts) and organize this documentation. I wrote, tested and understood all the code myself in the VM before including it.


<br><br><br><br><br><br><br><br><br><br><br>



# FTP (bonus)

The bonus adds an FTP server in its own container so you can upload and download
files from the WordPress volume without logging into the machine. It is the
fifth service of the project and the only one that writes to `wordpress_data`
from outside WordPress.

#### What it does and why

FTP is the convenient way to move files by hand: upload an image, drop a
`.txt`, download a copy of a site file. The key is that the FTP root **is** the
WordPress root, so what you upload appears on the site and what is on the site
you can download. There is no separate folder that then has to be copied by hand.

#### How it is built

- `srcs/requirements/ftp/Dockerfile`: image `ftp:1.0` on Debian Bookworm with
  `vsftpd` installed. It creates `/var/run/vsftpd/empty`, the empty directory
  vsftpd requires for the chroot, and copies the configuration and the startup
  script. It contains no passwords.
- `srcs/requirements/ftp/conf/vsftpd.conf`: server configuration. No anonymous
  access, with local users, write enabled, user jailed in their home and
  passive mode in the range 21000–21010.
- `srcs/requirements/ftp/conf/entrypoint.sh`: runs at startup. It checks the
  credentials, creates the user if it does not exist, sets its password, adds it
  to the `www-data` group, adjusts the volume permissions, applies the passive
  address and launches `vsftpd` as the main process.
- `ftp` service in `srcs/docker-compose.yml`: builds the image, publishes the
  ports, mounts `wordpress_data` read-write, depends on `wordpress`
  and uses `restart: always`.

#### Ports and passive mode

FTP uses two connections: a control one on port 21 and a data one. In
passive mode the server opens a high port and tells the client which one to
connect to, so that range also has to be published:

- `21`: control channel.
- `21000-21010`: data channel in passive mode.

The server announces an IP address in that reply. If it announces one the
client cannot reach, the control connection works but the transfer
hangs. That is why `vsftpd.conf` carries `pasv_address=127.0.0.1` as the default
value and `entrypoint.sh` rewrites it at startup if `FTP_PASV_ADDRESS` exists.
With that, the same image works for local testing and for connecting from
outside without rebuilding anything.

#### Credentials

The credentials live in `srcs/.env`, next to the compose file:

- `FTP_USER`: FTP user name. Required.
- `FTP_PASSWORD`: its password. Required.
- `FTP_PASV_ADDRESS`: address the server announces for the data channel.
  Optional; if missing, `127.0.0.1` is used.

If either required variable is missing, the container does not start and the entrypoint says so
with a clear message. The passwords do not appear in the Dockerfile, the
compose file or the image.

#### Where files end up

The container mounts the `wordpress_data` volume at `/var/www/wordpress`, which is
also the FTP user's home and jail. A file uploaded over FTP ends up in the
root of the volume, exactly where NGINX looks for the site files. That is why a
`granjero.txt` uploaded over FTP can be opened in the browser at
`https://aitorres.42.fr/granjero.txt`: NGINX serves it as a static file
thanks to `try_files $uri` in `inception.conf`.

Files that were already in the volume belong to `www-data:www-data` with
`775` permissions. Those uploaded by FTP end up as `ftpuser:ftpuser` with `644`
permissions, because `local_umask=022`. WordPress can read them but not rewrite them.

#### Start and check

From the root of the repository:

    docker compose -f srcs/docker-compose.yml up -d ftp
    docker compose -f srcs/docker-compose.yml ps

The `srcs-ftp-1` container must show as `Up` with 21 and the range
21000-21010 published. `docker compose logs ftp` is empty even when everything
works: vsftpd logs through syslog and the container has no syslog daemon, so
the real test is connecting, not looking at the logs.

### TEST

This test moves a real file from the host machine's desktop
to the WordPress volume, checks that it is inside and downloads it again.

#### 0. Why it takes two legs and not one

This is the point that is hardest to see at first. FTP listens on the VM,
but the VM is behind VirtualBox's NAT, which only forwards two ports to the
host: 2222 for SSH and 443 for HTTPS. Port 21 and the range 21000-21010 are
not forwarded, so FTP cannot be reached from the host's desktop.

Hence the transport is split into two legs with two different tools:

- **`scp` over port 2222**: moves the file between the host's desktop and the
  VM's home. It is the only port the NAT lets through.
- **`make` over port 21**: moves the file between the VM's home and the
  WordPress volume. Here we are already inside the VM, where FTP is
  reachable at `127.0.0.1`.

Neither replaces the other: `make` cannot talk to the host's desktop
because it cannot reach it, and `scp` cannot write to the volume
because it does not know FTP. Together they cover the whole path.

#### 1. Prepare the file

On the host machine's desktop. On the 42 host, which is Ubuntu:

    # Create the test file with the requested content.
    printf 'granjero busca esposa\n' > ~/Desktop/granjero.txt

    # Check the content before sending it.
    ls -l ~/Desktop/granjero.txt && cat ~/Desktop/granjero.txt

On Windows, from PowerShell:

    # Set-Content is the PowerShell equivalent of printf.
    Set-Content -Path "$env:USERPROFILE\Desktop\granjero.txt" -Value "granjero busca esposa"

    # Check that it exists and show its content.
    Get-Content "$env:USERPROFILE\Desktop\granjero.txt"

If the desktop folder is called `Escritorio`, change the path to `~/Escritorio/granjero.txt`.

#### 2. Upload: from the desktop to the VM with scp

On the host. Capital `-P` is the port; lowercase `-p` preserves dates and
is not what we want here.

    # Copy the file to the VM's home through port 2222.
    scp -P 2222 ~/Desktop/granjero.txt aitorres@127.0.0.1:~/

On Windows, the local path does not accept `~`, because PowerShell does not expand it:

    # $env:USERPROFILE resolves to C:\Users\aitor; the destination does use ~ because the VM expands it.
    scp -P 2222 "$env:USERPROFILE\Desktop\granjero.txt" aitorres@127.0.0.1:~/

It asks for the password of the VM's `aitorres` user and ends with
`granjero.txt  100%`.

#### 3. Upload: from the VM to the volume with make

On the VM, from the repository root. `FILE` carries the file's local path;
the remote name comes out on its own, because the recipe keeps the `notdir`.

    # Go to the repo root, where the Makefile lives.
    cd ~/Inception

    # Upload to the volume the file that just arrived in the home.
    make ftp_env FILE=~/granjero.txt

It ends with `226 Transfer complete` and the 48 bytes at `100%`.

#### 4. Check that it is inside

    # The FTP container sees it inside the volume, with owner and permissions.
    docker compose -f srcs/docker-compose.yml exec ftp ls -l /var/www/wordpress/granjero.txt

    # The WordPress container sees it, since it mounts the same volume.
    docker compose -f srcs/docker-compose.yml exec wordpress ls -l /var/www/wordpress/granjero.txt

    # NGINX serves it in the browser, because it is in the site root.
    curl -ks https://aitorres.42.fr/granjero.txt

curl's `-k` accepts the self-signed certificate. In the browser you have to get past
the security warning and the text `granjero busca esposa` will show. Its
appearing on the web is the proof that the file is in the volume and not in a
loose folder of the container.

If the file was created from PowerShell, it is in UTF-16 and has to be converted to
read it in the terminal:

    # Convert from UTF-16LE to UTF-8 only if the file comes from Windows.
    curl -ks https://aitorres.42.fr/granjero.txt | iconv -f UTF-16LE -t UTF-8

The FTP listing lets you see the whole volume at a glance:

    # List the volume root; granjero.txt must show with uid 1000 and 48 bytes.
    make ftp_ls

#### 5. Download: from the volume to the VM with make

    # Download wp-cron.php from the volume to the current directory, which is the repo root.
    make ftp_down FILE=wp-cron.php

It ends with `226 Transfer complete` and the 5617 bytes at `100%`. Careful: `ftp_down`
saves in the directory from which you run make, so the file lands in
`~/Inception`, inside the repo. It is advisable to delete it when finished so as not to dirty
`git status`.

#### 6. Download: from the VM to the desktop with scp

On the host. The source is `~/Inception`, not the home, because of the
previous step; the trailing dot is the current directory, which is the desktop.

    # Bring the file from the VM to the host's desktop.
    scp -P 2222 aitorres@127.0.0.1:~/Inception/wp-cron.php .

On Windows, the size is also checked:

    # Length must read 5617, the same as the FTP SIZE gave.
    Get-Item .\wp-cron.php | Select-Object Name, Length

#### 7. Certify that the file was not corrupted

A hash is a fingerprint of the content: if two copies give the same value, they are
identical byte for byte. The original in the volume is compared with the copy that
ended up on the desktop.

On the VM:

    # Fingerprint of the file inside the container.
    docker compose -f srcs/docker-compose.yml exec ftp sha256sum /var/www/wordpress/wp-cron.php

On the Linux host:

    # Fingerprint of the local copy; it must match the previous one.
    sha256sum ~/Desktop/wp-cron.php

On Windows:

    # Get-FileHash uses SHA256 by default.
    Get-FileHash .\wp-cron.php -Algorithm SHA256

Both lines must show the same hash.

#### 8. Clean up

    # Delete the test file from the volume over FTP.
    make ftp_dele FILE=granjero.txt

    # Delete the copy that remained inside the repo.
    rm -f ~/Inception/wp-cron.php

    # Confirm the volume is clean: it must answer No such file or directory.
    docker compose -f srcs/docker-compose.yml exec ftp ls -l /var/www/wordpress/granjero.txt

`ftp_dele` can only delete files owned by `ftpuser` (uid 1000), such as
`granjero.txt`. WordPress's are owned by uid 33 and `DELE` on them answers
`550 Delete operation failed`, which is the correct behavior and shows that
the FTP user has no permission over the core of the site.

#### Alternative: everything from the VM with curl

If you are already inside the VM, the `scp` leg is unnecessary and everything can be done with
`curl`, which is what the make targets run underneath:

    # Upload a file from the home to the volume.
    curl -v --user 'ftpuser:FTP_PASSWORD' -T ~/granjero.txt ftp://127.0.0.1/granjero.txt

    # Download a file from the volume to the home.
    curl -v --user 'ftpuser:FTP_PASSWORD' ftp://127.0.0.1/wp-login.php -o ~/wp-login.php

    # List the volume root.
    curl -s --user 'ftpuser:FTP_PASSWORD' ftp://127.0.0.1/

    # Delete a file from the volume with the DELE command.
    curl -v --user 'ftpuser:FTP_PASSWORD' ftp://127.0.0.1/ -Q 'DELE granjero.txt'

Replace `FTP_PASSWORD` with the value of `FTP_PASSWORD` in `srcs/.env`. If you
prefer a graphical interface, FileZilla works just as well: host `127.0.0.1`, port `21`,
user and password from `.env`, and passive mode.

#### If FTP is ever opened to the host

The container publishes the ports on the VM, but from the host you have to
go through VirtualBox's NAT. In the VM settings, under Network, Advanced,
Port Forwarding, add TCP rules from host to guest: host `21` to
guest `21`, and host `21000` to guest `21000`, and so on up to `21010`. If the
VirtualBox version accepts ranges in the guest port field, a single
rule for `21000-21010` is enough. With those rules and connecting to `127.0.0.1`,
`pasv_address=127.0.0.1` is exactly the right value, because the client opens the
data channel against the host's `127.0.0.1:2100x` and the NAT takes it to the
guest.

If instead of NAT you use a bridged adapter and connect from another machine,
you have to set `FTP_PASV_ADDRESS` to the VM's IP in `srcs/.env` and recreate the
container.



OWN TEST

SENDING A FILE:
  Step 1 — Create the file on the Ubuntu desktop (42 host)
  <!-- SHELL42%: -->
    printf 'granjero busca esposa\n' > ~/Desktop/granjero.txt
    ls -l ~/Desktop/granjero.txt && cat ~/Desktop/granjero.txt

  Step 2 — Copy the file <!-- SHELL42%: -->
    scp -P 2222 ~/Desktop/granjero.txt aitorres@127.0.0.1:~/
    Windows: scp -P 2222 C:\Users\aitor\Desktop\granjero.txt aitorres@127.0.0.1:~/
    <!-- enter the password of user aitorres -->

  Step 3 - Upload the file to the volume over FTP (VM)
  <!-- On the VM -->
    curl -v --user ftpuser:test-ftp-123 -T ~/granjero.txt ftp://127.0.0.1/granjero.txt

  Step 4 — Check that it is inside the volume <!-- On the VM -->
    docker compose -f srcs/docker-compose.yml exec ftp ls -l /var/www/wordpress/granjero.txt
    curl -ks https://aitorres.42.fr/granjero.txt | iconv -f UTF-16LE -t UTF-8

RECEIVING/DOWNLOADING A FILE

  Step 1 - DOWNLOAD A FILE <!-- On the VM -->
    curl -v --user ftpuser:test-ftp-123 ftp://127.0.0.1/wp-login.php -o ~/wp-login.php

  Step 2 — Bring it from the VM to the PC <!-- SHELL42%: -->
    scp -P 2222 aitorres@127.0.0.1:~/wp-login.php .

  Step 3 - If you want to certify it
    sha256sum ~/wp-login.php
    docker compose -f srcs/docker-compose.yml exec ftp sha256sum /var/www/wordpress/wp-login.php


OWN TEST with make:
Send:
  <!-- ON PC -->
  scp -P 2222 ~/Desktop/granjero.txt aitorres@127.0.0.1:~/
  <!-- ON VM -->
   make ftp_env FILE=~/granjero.txt

Receive:
  <!-- ON VM -->
  make ftp_down FILE=wp-cron.php
  <!-- ON PC -->
  scp -P 2222 ~/Desktop/granjero.txt aitorres@127.0.0.1:~/

What we do is use make to download from WordPress or upload to it, and scp to go from the VM to our machine.
