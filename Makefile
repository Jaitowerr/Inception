.PHONY: all up build down re ps logs reset help static_on static_off ftp_on ftp_off adminer_on adminer_off backup_on backup_off backup_now backup_ls backup_restore backup_clean redis_on redis_off redis_ls redis_clean redis_status redis_demo


NAME = inception
COMPOSE = docker compose -p srcs -f srcs/docker-compose.yml

define INTRO
@printf '\033[1;33m\n'
@printf '%s\n' ' ___ _   _  ____ _____ ____ _____ ___ ___  _   _ '
@printf '%s\n' '|_ _| \ | |/ ___| ____|  _ \_   _|_ _/ _ \| \ | |'
@printf '%s\n' ' | ||  \| | |   |  _| | |_) || |  | | | | |  \| |'
@printf '%s\n' ' | || |\  | |___| |___|  __/ | |  | | |_| | |\  |'
@printf '%s\n' '|___|_| \_|\____|_____|_|    |_| |___\___/|_| \_|'
@printf '\n\033[0m\n'
endef

all: up

up:
	$(INTRO)
	@test -d "$(HOME)/data/docker/tmp" || { mkdir -p "$(HOME)/data/docker" && sudo systemctl restart docker; }
	$(COMPOSE) up -d --build

build:
	$(INTRO)
	$(COMPOSE) build

down:
	$(INTRO)
	$(COMPOSE) down

re: down
	$(INTRO)
	@test -d "$(HOME)/data/docker/tmp" || { mkdir -p "$(HOME)/data/docker" && sudo systemctl restart docker; }
	$(COMPOSE) up -d --build

ps:
	$(INTRO)
	$(COMPOSE) ps

logs:
	$(INTRO)
	$(COMPOSE) logs -f

reset:
	$(INTRO)
	$(COMPOSE) down
	@set -e; for volume in $$(docker volume ls -q --filter label=com.docker.compose.project=srcs --filter label=com.docker.compose.volume=mariadb_data) $$(docker volume ls -q --filter label=com.docker.compose.project=srcs --filter label=com.docker.compose.volume=wordpress_data); do docker volume rm "$$volume"; done

static_on:
	$(COMPOSE) up -d static
	@echo "Static site: http://127.0.0.1:8080"

static_off:
	$(COMPOSE) stop static
	@echo "Static site stopped"

ftp_on:
	$(COMPOSE) up -d ftp
	@echo "FTP: ftp://127.0.0.1 (username and password in srcs/.env)"

ftp_off:
	$(COMPOSE) stop ftp
	@echo "FTP stopped"
	
ENV_FILE = srcs/.env
FTP_USER = $(shell grep -sE '^FTP_USER=' $(ENV_FILE) | cut -d= -f2-)
FTP_PASSWORD = $(shell grep -sE '^FTP_PASSWORD=' $(ENV_FILE) | cut -d= -f2-)
FTP_PORT ?= 21

ftp_env:
	@test -n "$(FILE)" || { printf 'Usage: make ftp_env FILE=<path>\n'; exit 1; }
	curl -v --user '$(FTP_USER):$(FTP_PASSWORD)' -T '$(FILE)' 'ftp://127.0.0.1:$(FTP_PORT)/$(notdir $(FILE))'

ftp_down:
	@test -n "$(FILE)" || { printf 'Usage: make ftp_down FILE=<name>\n'; exit 1; }
	curl -v --user '$(FTP_USER):$(FTP_PASSWORD)' 'ftp://127.0.0.1:$(FTP_PORT)/$(FILE)' -o '$(FILE)'

ftp_dele:
	@test -n "$(FILE)" || { printf 'Usage: make ftp_dele FILE=<name>\n'; exit 1; }
	curl -v --user '$(FTP_USER):$(FTP_PASSWORD)' 'ftp://127.0.0.1:$(FTP_PORT)/' -Q 'DELE $(FILE)'

ftp_ls:
	curl -s --user '$(FTP_USER):$(FTP_PASSWORD)' 'ftp://127.0.0.1:$(FTP_PORT)/'


adminer_on:
	$(COMPOSE) up -d adminer
	@printf '\033[1;32mAdminer:\033[0m http://127.0.0.1:8081\n'

adminer_off:
	$(COMPOSE) stop adminer


backup_on:
	$(INTRO)
	$(COMPOSE) up -d backup
	@echo "Backup service is running: the daily task runs again at 03:00 (run make backup_now for an immediate backup)"

backup_off:
	$(INTRO)
	$(COMPOSE) stop backup
	@echo "Backup service stopped: existing backups remain in backup_data"

backup_now:
	$(INTRO)
	$(COMPOSE) exec backup /usr/local/bin/backup.sh

backup_ls:
	$(INTRO)
	$(COMPOSE) exec backup ls -lh /backups

backup_restore:
	@test -n "$(FILE)" || { printf 'Usage: make backup_restore FILE=<backup.sql.gz>\n'; exit 1; }
	$(COMPOSE) exec -T backup sh -c 'set -a; . /etc/backup.env; set +a; gunzip -c /backups/$(FILE) | MYSQL_PWD="$$MYSQL_PASSWORD" mysql --host="$$MYSQL_HOST" --user="$$MYSQL_USER"'
	@printf '\033[1;32mRestore complete:\033[0m %s\n' '$(FILE)'

backup_clean:
	$(INTRO)
	$(COMPOSE) exec backup sh -c 'rm -f /backups/*.sql.gz'
	@echo "Backups removed; the backup_data volume remains mounted"

REDIS_URL ?= https://aitorres.42.fr

redis_on:
	$(COMPOSE) up -d redis
	@printf '\033[1;32mRedis:\033[0m cache running on the internal network (port 6379, not published)\n'

redis_off:
	$(COMPOSE) stop redis
	@echo "Redis stopped: WordPress keeps working, only without object cache"

redis_ls:
	$(COMPOSE) exec redis redis-cli dbsize
	$(COMPOSE) exec redis redis-cli --scan | head -20

redis_clean:
	$(COMPOSE) exec redis redis-cli flushall
	@echo "Redis cache emptied: WordPress refills it on the next request"

redis_status:
	$(COMPOSE) exec wordpress wp --allow-root --path=/var/www/wordpress redis status

redis_demo:
	@printf '\033[1;33m1) Cached keys before:\033[0m\n'
	$(COMPOSE) exec redis redis-cli dbsize
	@printf '\033[1;33m2) Emptying the cache:\033[0m\n'
	$(COMPOSE) exec redis redis-cli flushall
	$(COMPOSE) exec redis redis-cli dbsize
	@printf '\033[1;33m3) Requesting %s:\033[0m\n' '$(REDIS_URL)'
	curl -sk '$(REDIS_URL)' -o /dev/null
	@printf '\033[1;33m4) Cached keys after one visit:\033[0m\n'
	$(COMPOSE) exec redis redis-cli dbsize


help:
	@printf '\033[1;33mInception\033[0m — usage: make [target]\n\n'
	@printf '  \033[1mall\033[0m     		Builds the images and starts the project (default target).\n'
	@printf '  \033[1mup\033[0m      		Builds the images and starts the services in the background.\n'
	@printf '  \033[1mbuild\033[0m   		Builds the images without starting the containers.\n'
	@printf '  \033[1mdown\033[0m    		Stops and removes containers and network; keeps volumes.\n'
	@printf '  \033[1mre\033[0m      		down + up --build: rebuilds and restarts the project.\n'
	@printf '  \033[1mps\033[0m      		Shows the status of the containers.\n'
	@printf '  \033[1mlogs\033[0m    		Follows the logs for all services.\n'
	@printf '  \033[1mreset\033[0m   		Removes MariaDB and WordPress data while keeping backups. Then run make up.\n'
	@printf '  \033[1mstatic_on\033[0m   		Starts the static site (bonus).\n'
	@printf '  \033[1mstatic_off\033[0m   		Stops the static site (bonus).\n'
	@printf '  \033[1mftp_on\033[0m   		Starts FTP (bonus).\n'
	@printf '  \033[1mftp_off\033[0m   		Stops FTP (bonus).\n'
	@printf '  \033[1mftp_env\033[0m   		Uploads a file to the volume: make ftp_env FILE=<path>.\n'
	@printf '  \033[1mftp_down\033[0m  		Downloads a file from the volume: make ftp_down FILE=<name>.\n'
	@printf '  \033[1mftp_ls\033[0m    		Lists the volume root over FTP.\n'
	@printf '  \033[1mftp_dele\033[0m  		Deletes a file from the volume: make ftp_dele FILE=<name>.\n'
	@printf '  \033[1madminer_on\033[0m  		Starts Adminer and displays its URL.\n'
	@printf '  \033[1madminer_off\033[0m 		Stops Adminer; other services keep running.\n'
	@printf '  \033[1mbackup_now\033[0m  		Creates a MariaDB backup immediately.\n'
	@printf '  \033[1mbackup_ls\033[0m   		Lists the backups stored in backup_data.\n'
	@printf '  \033[1mbackup_restore\033[0m 	Restores a backup: make backup_restore FILE=<backup.sql.gz>.\n'
	@printf '  \033[1mbackup_clean\033[0m  	Deletes all backups from the volume without removing it.\n'
	@printf '  \033[1mredis_on\033[0m  		Starts Redis object cache (bonus).\n'
	@printf '  \033[1mredis_off\033[0m 		Stops Redis object cache (bonus).\n'
	@printf '  \033[1mredis_ls\033[0m   		Shows how many keys Redis holds and lists some of them.\n'
	@printf '  \033[1mredis_clean\033[0m  		Empties the Redis cache; WordPress refills it on the next visit.\n'
	@printf '  \033[1mredis_status\033[0m 		Shows the plugin connection status (Connected, PhpRedis, Ping).\n'
	@printf '  \033[1mredis_demo\033[0m   		Empty, request the site and show the cache refilled: the defense demo.\n'
	@printf '  \033[1mhelp\033[0m    		Shows this help.\n'
