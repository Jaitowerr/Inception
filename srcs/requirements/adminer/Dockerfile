FROM debian:bookworm

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
        apache2 \
        libapache2-mod-php \
        adminer \
    && rm -rf /var/lib/apt/lists/*

RUN echo "ServerName localhost" > /etc/apache2/conf-available/servername.conf \
    && a2enconf servername

RUN cp /usr/share/adminer/adminer.php /var/www/html/index.php

RUN rm -f /var/www/html/index.html

CMD ["apache2ctl", "-D", "FOREGROUND"]

EXPOSE 80
