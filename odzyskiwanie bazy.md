# 1. Start pomiaru czasu RTO
date

# 2. Podaj dokładną nazwę swoich plików z folderu backup/
ls -1 backup/

# 3. Odtwórz bazę danych z pliku .sql (zamień NAZWA_PLIKU.sql na swoją!)
docker compose exec -T db sh -c 'mariadb -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE"' < backup/NAZWA_PLIKU.sql

# 4. Rozpakuj pliki (zdjęcia, uploady, config) z powrotem do kontenera shop
docker compose exec -T shop tar xzf - -C /var/www/html < backup/NAZWA_PLIKU.tar.gz

# 5. Koniec pomiaru czasu RTO
date

# db-20261221-1214.sql
# files-20261221-1214.tar.gz