#!/usr/bin/env bash
set -euo pipefail
umask 077

STAMP="$(date +%Y%m%d-%H%M%S)"
mkdir -p backup

echo "[1/3] Zrzut bazy MariaDB..."
docker compose exec -T db sh -c 'mariadb-dump -u root -p"$MARIADB_ROOT_PASSWORD" --single-transaction --routines --triggers "$MARIADB_DATABASE"' \
  > "backup/db-${STAMP}.sql"

echo "[2/3] Archiwum plików sklepu (img, upload, download, themes, modules, override)..."
docker compose exec -T shop bash -c '
  TARGETS=()
  for p in img upload download themes modules override; do
    [ -e "/var/www/html/$p" ] && TARGETS+=("$p")
  done
  tar czf - -C /var/www/html --exclude="*/cache/*" "${TARGETS[@]}"
' > "backup/files-${STAMP}.tar.gz"

echo "[3/3] Archiwum konfiguracji lokalnej (docker/, docker-compose.yml)..."
tar czf "backup/config-${STAMP}.tar.gz" docker-compose.yml docker/

echo "=== Weryfikacja backupu ==="
ls -lh "backup/db-${STAMP}.sql" "backup/files-${STAMP}.tar.gz" "backup/config-${STAMP}.tar.gz"
echo "Katalogi w files-${STAMP}.tar.gz:"
tar -tzf "backup/files-${STAMP}.tar.gz" | cut -d/ -f1 | sort -u