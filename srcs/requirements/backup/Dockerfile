FROM debian:bookworm

RUN apt-get update && apt-get install -y --no-install-recommends mariadb-client cron

RUN rm -rf /var/lib/apt/lists/*

COPY tools/backup.sh /usr/local/bin/backup.sh

COPY tools/entrypoint.sh /usr/local/bin/entrypoint.sh

COPY conf/backup.cron /etc/cron.d/backup

RUN chmod 0755 /usr/local/bin/backup.sh /usr/local/bin/entrypoint.sh

RUN chmod 0644 /etc/cron.d/backup && chown root:root /etc/cron.d/backup

VOLUME ["/backups"]

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
