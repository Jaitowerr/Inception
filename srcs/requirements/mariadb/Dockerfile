FROM debian:bookworm

RUN apt-get update && \
    apt-get install -y --no-install-recommends mariadb-server && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/* && \
    rm -rf /var/lib/mysql && \
    mkdir /var/lib/mysql && \
    chown mysql:mysql /var/lib/mysql

COPY conf/60-override.cnf /etc/mysql/mariadb.conf.d/60-override.cnf
COPY tools/init-mariadb.sh /usr/local/bin/init-mariadb.sh
RUN chmod +x /usr/local/bin/init-mariadb.sh

EXPOSE 3308

ENTRYPOINT ["/usr/local/bin/init-mariadb.sh"]
