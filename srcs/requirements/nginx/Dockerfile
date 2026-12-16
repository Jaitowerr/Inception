FROM debian:bookworm

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends nginx openssl && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /etc/nginx/ssl && \
    openssl req -x509 -nodes -newkey rsa:2048 -days 365 \
      -keyout /etc/nginx/ssl/aitorres.42.fr.key \
      -out /etc/nginx/ssl/aitorres.42.fr.crt \
      -subj "/CN=aitorres.42.fr"
      
COPY conf/inception.conf /etc/nginx/conf.d/inception.conf

RUN rm -f /etc/nginx/sites-enabled/default

CMD ["nginx", "-g", "daemon off;"]
