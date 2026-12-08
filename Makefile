.PHONY: all up build down re ps logs fclean clean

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

# Elimina contenedores, red y volúmenes: borra los datos de MariaDB y WordPress.
fclean:
	$(COMPOSE) down -v

# Deja el entorno limpio y lo reconstruye desde cero.
clean: fclean up

