#!/bin/bash

STAMP=$(date +%Y%m%d-%H%M)
mkdir -p backup

docker compose exec -T db sh -c 'mariadb-dump -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE"' > "backup/db-$STAMP.sql"
docker compose exec -T shop tar czf - -C /var/www/html img upload app/config/parameters.php > "backup/files-$STAMP.tar.gz"

ls -lh backup/