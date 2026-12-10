.PHONY: all up build down re ps logs reset help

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

# Muestra la lista de targets disponibles y qué hace cada uno.
help:
	@printf '\033[1;33mInception\033[0m — uso: make [target]\n\n'
	@printf '  \033[1mall\033[0m     Construye las imágenes y arranca el proyecto (target por defecto).\n'
	@printf '  \033[1mup\033[0m      Construye las imágenes y levanta los servicios en segundo plano.\n'
	@printf '  \033[1mbuild\033[0m   Construye las imágenes sin arrancar contenedores.\n'
	@printf '  \033[1mdown\033[0m    Para y elimina contenedores y red; conserva los volúmenes.\n'
	@printf '  \033[1mre\033[0m      down + up --build: reinicia reconstruyendo.\n'
	@printf '  \033[1mps\033[0m      Muestra el estado de los contenedores.\n'
	@printf '  \033[1mlogs\033[0m    Sigue los logs de todos los servicios.\n'
	@printf '  \033[1mreset\033[0m   down -v: borra también los volúmenes y sus datos. Luego usa make up.\n'
	@printf '  \033[1mhelp\033[0m    Muestra esta ayuda.\n'
	