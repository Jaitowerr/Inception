# Declara los targets como falsos para que make no los confunda con archivos del repo.
.PHONY: all up build down re ps logs reset help static_on static_off ftp_on ftp_off adminer_on adminer_off backup_on backup_off backup_now backup_ls backup_restore backup_clean





NAME = inception
COMPOSE = docker compose -f srcs/docker-compose.yml
# Banner INCEPTION: variable de varias líneas (define) para poder usarla en las recetas.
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

# Construye las imágenes y levanta la infraestructura en segundo plano.
up:
	$(INTRO)
	$(COMPOSE) up -d --build

# Construye las imágenes sin arrancar los contenedores.
build:
	$(INTRO)
	$(COMPOSE) build

# Para y elimina contenedores y red, conservando los volúmenes con los datos.
down:
	$(INTRO)
	$(COMPOSE) down

# Reinicia el proyecto: baja todo y lo vuelve a levantar reconstruyendo.
re: down
	$(INTRO)
	$(COMPOSE) up -d --build

# Muestra el estado de los contenedores del proyecto.
ps:
	$(INTRO)
	$(COMPOSE) ps

# Muestra los logs de todos los servicios en tiempo real.
logs:
	$(INTRO)
	$(COMPOSE) logs -f

# Borra contenedores, red y volúmenes: elimina los datos de MariaDB y WordPress.
reset:
	$(INTRO)
	$(COMPOSE) down -v

# Enciende solo el sitio estático; up -d lo crea si no existe y no toca el resto de la pila.
static_on:
	docker compose -f srcs/docker-compose.yml up -d static
	@echo "Sitio estático: http://127.0.0.1:8080"

# Apaga solo el sitio estático; stop lo para sin borrarlo, así el siguiente arranque es instantáneo.
static_off:
	docker compose -f srcs/docker-compose.yml stop static
	@echo "Sitio estático apagado"

# Enciende solo el FTP; se usa cuando vas a mover archivos a mano.
ftp_on:
	docker compose -f srcs/docker-compose.yml up -d ftp
	@echo "FTP: ftp://127.0.0.1 (usuario y contraseña en srcs/.env)"

# Apaga solo el FTP; el volumen de WordPress queda intacto porque solo se desmonta del contenedor.
ftp_off:
	docker compose -f srcs/docker-compose.yml stop ftp
	@echo "FTP apagado"
	
# Archivo de entorno local con las credenciales; no está versionado.
ENV_FILE = srcs/.env
FTP_USER = $(shell grep -sE '^FTP_USER=' $(ENV_FILE) | cut -d= -f2-)
FTP_PASSWORD = $(shell grep -sE '^FTP_PASSWORD=' $(ENV_FILE) | cut -d= -f2-)

# Sube un archivo de la VM al volumen: make ftp_env FILE=granjero.txt
ftp_env:
	@test -n "$(FILE)" || { printf 'Uso: make ftp_env FILE=<ruta>\n'; exit 1; }
	curl -v --user '$(FTP_USER):$(FTP_PASSWORD)' -T '$(FILE)' 'ftp://127.0.0.1/$(notdir $(FILE))'

# Baja un archivo del volumen al directorio actual: make ftp_down FILE=wp-login.php
ftp_down:
	@test -n "$(FILE)" || { printf 'Uso: make ftp_down FILE=<nombre>\n'; exit 1; }
	curl -v --user '$(FTP_USER):$(FTP_PASSWORD)' 'ftp://127.0.0.1/$(FILE)' -o '$(FILE)'

# Borra un archivo del volumen: make ftp_dele FILE=granjero.txt
ftp_dele:
	@test -n "$(FILE)" || { printf 'Uso: make ftp_dele FILE=<nombre>\n'; exit 1; }
	curl -v --user '$(FTP_USER):$(FTP_PASSWORD)' 'ftp://127.0.0.1/' -Q 'DELE $(FILE)''

# Lista la raíz del volumen por FTP, para ver qué hay dentro.
ftp_ls:
	curl -s --user '$(FTP_USER):$(FTP_PASSWORD)' 'ftp://127.0.0.1/'


# Enciende solo el contenedor de Adminer, sin tocar el resto de servicios.
adminer_on:
	$(COMPOSE) up -d adminer
	@printf '\033[1;32mAdminer:\033[0m http://127.0.0.1:8081\n'

# Apaga solo el contenedor de Adminer; el obligatorio y los demás bonus siguen arriba.
adminer_off:
	$(COMPOSE) stop adminer


# Levanta el servicio de copias si estaba parado, sin tocar el resto del proyecto.
backup_on:
	$(INTRO)
	$(COMPOSE) up -d backup
	@echo "backup activo: la tarea diaria vuelve a las 03:00 (make backup_now para una copia inmediata)"

# Para el servicio de copias; el contenedor queda detenido y el volumen intacto.
backup_off:
	$(INTRO)
	$(COMPOSE) stop backup
	@echo "backup detenido: las copias ya guardadas siguen en backup_data"

# Lanza un volcado inmediato sin esperar a la tarea diaria de las 03:00.
backup_now:
	$(INTRO)
	$(COMPOSE) exec backup /usr/local/bin/backup.sh

# Lista las copias guardadas en el volumen con su tamaño y su fecha.
backup_ls:
	$(INTRO)
	$(COMPOSE) exec backup ls -lh /backups

# Restaura una copia concreta sobre la base de datos actual; borra las tablas que existan.
# Restaura una copia concreta del volumen; el nombre se pasa como valor de FILE.
backup_restore:
	@test -n "$(FILE)" || { printf 'Uso: make backup_restore FILE=<copia.sql.gz>\n'; exit 1; }
	$(COMPOSE) exec -T backup sh -c 'set -a; . /etc/backup.env; set +a; gunzip -c /backups/$(FILE) | MYSQL_PWD="$$MYSQL_PASSWORD" mysql --host="$$MYSQL_HOST" --user="$$MYSQL_USER"'
	@printf '\033[1;32mRestauración completada:\033[0m %s\n' '$(FILE)'

# Vacía el volumen de copias sin borrarlo: rm -f no falla aunque no haya ningún .sql.gz.
backup_clean:
	$(INTRO)
	docker compose -f srcs/docker-compose.yml exec backup sh -c 'rm -f /backups/*.sql.gz'
	@echo "Copias eliminadas; el volumen backup_data sigue montado"




# Muestra la lista de targets disponibles y qué hace cada uno.
help:
	@printf '\033[1;33mInception\033[0m — uso: make [target]\n\n'
	@printf '  \033[1mall\033[0m     		Construye las imágenes y arranca el proyecto (target por defecto).\n'
	@printf '  \033[1mup\033[0m      		Construye las imágenes y levanta los servicios en segundo plano.\n'
	@printf '  \033[1mbuild\033[0m   		Construye las imágenes sin arrancar contenedores.\n'
	@printf '  \033[1mdown\033[0m    		Para y elimina contenedores y red; conserva los volúmenes.\n'
	@printf '  \033[1mre\033[0m      		down + up --build: reinicia reconstruyendo.\n'
	@printf '  \033[1mps\033[0m      		Muestra el estado de los contenedores.\n'
	@printf '  \033[1mlogs\033[0m    		Sigue los logs de todos los servicios.\n'
	@printf '  \033[1mreset\033[0m   		down -v: borra también los volúmenes y sus datos. Luego usa make up.\n'
	@printf '  \033[1mstatic_on\033[0m   	Enciende el sitio estático (bonus).\n'
	@printf '  \033[1mstatic_off\033[0m   	Apaga el sitio estático (bonus).\n'
	@printf '  \033[1mftp_on\033[0m   		Enciende el FTP (bonus).\n'
	@printf '  \033[1mftp_off\033[0m   		Apaga el FTP (bonus).\n'
	@printf '  \033[1mftp_env\033[0m   		Sube un archivo al volumen: make ftp_env FILE=<ruta>.\n'
	@printf '  \033[1mftp_down\033[0m  		Baja un archivo del volumen: make ftp_down FILE=<nombre>.\n'
	@printf '  \033[1mftp_ls\033[0m    		Lista la raíz del volumen por FTP.\n'
	@printf '  \033[1mftp_dele\033[0m  		Borra un archivo del volumen: make ftp_dele FILE=<nombre>.\n'
	@printf '  \033[1madminer_on\033[0m  	Enciende solo Adminer y muestra su URL.\n'
	@printf '  \033[1madminer_off\033[0m 	Apaga solo Adminer; el resto sigue funcionando.\n'
	@printf '  \033[1mbackup_now\033[0m  Lanza un volcado de MariaDB ahora mismo.\n'
	@printf '  \033[1mbackup_ls\033[0m   Lista las copias guardadas en backup_data.\n'
	@printf '  \033[1mbackup_restore\033[0m  Restaura una copia: make backup_restore FILE=<copia.sql.gz>.\n'
	@printf '  \033[1mbackup_clean\033[0m  	Borra todas las copias del volumen sin eliminarlo.\n'
	@printf '  \033[1mhelp\033[0m    		Muestra esta ayuda.\n'
	