# MP3 – PrestaShop 9.0: sklep, hardening i audyt bezpieczeństwa

## 1. Struktura projektu

```text
.
├── README.md
├── backup
│   ├── config-20261222-092809.tar.gz
│   ├── db-20261222-092809.sql
│   └── files-20261222-092809.tar.gz
├── backup.sh
├── codespaces-proxy.php
├── docker
│   ├── Dockerfile
│   ├── codespaces-proxy.php
│   ├── parameters.php
│   ├── proxy.ini
│   └── security-headers.conf
├── docker-compose.yml
├── raport-audytu.html
├── start.sh
├── stop.sh
├── tabelka-porównianie_L6-B2.html
├── zap-raport-po.txt
├── zap-raport.txt
└── zap.yaml
```

Środowisko działa w **GitHub Codespaces** (port `8080` ustawiony jako **Private**) na bazie **MariaDB 11** i niestandardowego obrazu **`prestashop-lab:9.0`**. Trwałość danych zapewniają wolumeny `db_data` (`/var/lib/mysql`) oraz `shop_data` (`/var/www/html`).

**Obsługa środowiska:**
- Uruchamianie i zatrzymywanie: `./start.sh` oraz `./stop.sh` (lub `docker compose up -d` / `docker compose stop`).
- Przebudowa po zmianach w `docker/Dockerfile` lub `docker-compose.yml`: `docker compose config --quiet && docker compose up -d --build shop`.
- Kopia zapasowa i odtwarzanie: `./backup.sh` (tworzy w `backup/` pliki `db-*.sql`, `files-*.tar.gz` oraz `config-*.tar.gz`)

---

## 2. Zakres wdrożenia

### Sklep PrestaShop 9.0 (L6):
- **Środowisko (G2):** PrestaShop 9.0 + MariaDB 11 w Docker Compose, motyw domyślny **Hummingbird** (Bootstrap 5), panel administracyjny pod `/admin-lab/` (`PS_INSTALL_AUTO: "0"`).
- **Katalog i VAT (G3):** domyślna waluta **PLN**, aktywne reguły **VAT 23%, 8%, 5%** dla Polski (ceny B2C brutto), **3 kategorie** i **6 produktów** (4 proste, 2 wariantowe / z kombinacjami) z uzupełnionym SKU oraz atrybutami `alt` na zdjęciach.
- **Wysyłka i płatności (G4):** strefa **Polska**, skonfigurowani przewoźnicy z progiem darmowej dostawy oraz płatności testowe: **przelew bankowy** i **płatność przy odbiorze (COD)**.
- **Strony prawne i zakupy (G5):** 3 strony CMS w stopce (**Regulamin**, **Polityka prywatności**, **Zwroty / odstąpienie od umowy** – wersja edukacyjna), wymagana zgoda na regulamin w koszyku (*Preferencje → Zamówienia*) oraz przetestowana zmiana statusu zamówienia w *Sprzedaż → Zamówienia*.
- **Porównanie platform (B2):** zestawienie WooCommerce vs PrestaShop 9 znajduje się w pliku `tabelka-porównianie_L6-B2.html`.

### Hardening i backup 3-2-1 (L7):
- **Konfiguracja i utrudnienia:** zmieniony katalog panelu (`admin` → `admin-lab`, pozostawiony `admin-api`), usunięty katalog `install`, ukryty nagłówek `X-Powered-By`.
- **Kopia zapasowa:** `./backup.sh` zapisuje w `backup/` spójny zrzut bazy (`mariadb-dump --single-transaction --routines --triggers`), katalogi sklepu (`img`, `upload`, `download`, `themes`, `modules`, `override` bez `*/cache/*`) oraz konfigurację (`docker-compose.yml`, `docker/`). Wykonać przed publikacją weryfikację, że `backup/` i `docker/parameters.php` są wykluczone w `.gitignore`.
- **Test odtworzenia i uzupełnienia L7:** `TODO: wpisać faktyczny stan dla inwentaryzacji/aktualizacji modułów, profilu pracownika (2FA/limit prób logowania), wyłączenia trybu debug, pliku .htaccess z uprawnieniami 755/644/640, kopii 2 i 3 (reguła 3-2-1) oraz zmierzonego RTO/RPO.` *(Archiwum `files-*.tar.gz` nie obejmuje `admin-lab`, `mails/`, `translations/` ani `.htaccess`; przy odtwarzaniu nie rozpakowywać `tar` bezpośrednio na zamontowane pliki `codespaces-proxy.php` i `parameters.php`.)*

### Audyt bezpieczeństwa i nagłówki G2 (L8):
- **Nagłówki G2 (trwałe w obrazie):** `docker/Dockerfile` włącza na stałe `mod_headers` i ustawia `ServerName localhost` (katalog `/etc/apache2/` leży poza wolumenem `shop_data`). Plik `docker/security-headers.conf` montowany jako `:ro` do `/etc/apache2/conf-enabled/zz-security-headers.conf` ustawia:
  - `Strict-Transport-Security: max-age=31536000; includeSubDomains`
  - `X-Content-Type-Options: nosniff`
  - `Referrer-Policy: strict-origin-when-cross-origin`
  - `X-Frame-Options: SAMEORIGIN`
  - `Permissions-Policy: geolocation=(), microphone=(), camera=()`
  - `Content-Security-Policy-Report-Only` (`default-src 'self'`, `script-src 'self' 'unsafe-inline' 'unsafe-eval'`, `style-src 'self' 'unsafe-inline'`, `img-src 'self' data: https:`, `font-src 'self' data:`, `connect-src 'self'`, `frame-ancestors 'self'`, `object-src 'none'`, `base-uri 'self'`) — tryb raportowania pozwala zweryfikować zasoby w DevTools bez blokowania PrestaShop 9 i motywu Hummingbird
  - usunięcie `X-Powered-By` (`Header always unset X-Powered-By`)
- **Skan OWASP ZAP (G1):** konfiguracja w `zap.yaml`, wyniki skanu własnego sklepu przed i po wdrożeniu poprawek zapisano w `zap-raport.txt` i `zap-raport-po.txt`.
- **Raport z audytu (G4):** pełny raport (zakres, metoda, podsumowanie, znaleziska z priorytetami, rekomendacje, RODO i licencje) znajduje się w `raport-audytu.html` (do wydruku jako PDF 3–5 stron).

---

## 3. Rozwiązane problemy środowiska i bezpieczeństwo

| Problem | Przyczyna | Rozwiązanie |
| :--- | :--- | :--- |
| Utrata danych po odtworzeniu kontenerów | Brak trwałych wolumenów i zmiany Apache poza `/var/www/html` | Wolumeny `db_data` i `shop_data`, obraz `prestashop-lab:9.0` oraz konfiguracja w `docker/` |
| Pętla `ERR_TOO_MANY_REDIRECTS` i *Mixed Content* | Reverse proxy HTTPS → HTTP w Codespaces i `PS_SSL_ENABLED = 0` | `PS_SSL_ENABLED = 1`, `PS_SSL_ENABLED_EVERYWHERE = 1`, `PS_CANONICAL_REDIRECT = 0` |
| Moduły w panelu przekierowywały na `localhost` | Stary `codespaces-proxy.php` ustawiał tylko `HTTPS`, nie podmieniał `HTTP_HOST` | Rozszerzony `docker/codespaces-proxy.php` (pomija `localhost`/`127.0.0.1` i CLI, spada na `PS_DOMAIN`) ładowany przez `docker/proxy.ini` |
| `404 Not Found` na `/admin-lab/` | Przy `PS_INSTALL_AUTO: "0"` panel pozostawał pod nazwą `admin` | Zmiana nazwy `admin` → `admin-lab` (katalog `admin-api` bez zmian) |
| Niepełny wcześniejszy backup `.tar.gz` | Archiwum zawierało wyłącznie `img/` | `backup.sh` rozdzielający SQL, pliki sklepu i konfigurację `docker/` |

**Weryfikacja nagłówków G2:** `docker compose exec shop bash -c 'apache2ctl -M | grep headers && apache2ctl -t'` oraz `curl -sI` (wszystkie 6 nagłówków bezpieczeństwa, brak `X-Powered-By`, odpowiedź `200 OK`) i sprawdzenie DevTools → Network / Console.

*Security by obscurity vs ochrona:* zmiana nazwy panelu (`admin-lab`) i usunięcie `X-Powered-By` tylko utrudniają rozpoznanie; realną ochronę dają kontrola dostępu, silne hasła i 2FA, aktualne komponenty, poprawne uprawnienia plików oraz HTTPS.

---

## 4. Etyka skanowania, RODO i dokumentacja końcowa

- **Etyka i zakres:** skany OWASP ZAP wykonano wyłącznie wobec własnego środowiska laboratoryjnego.
- **RODO i licencje:** polityka prywatności (wersja edukacyjna) jest podpięta w stopce sklepu; szczegóły przeglądu OWASP Top 10 (2025), zgód cookies, rejestru czynności, dostawców do umów powierzenia, licencji zdjęć/fontów oraz tabeli znalezisk dokumentuje `raport-audytu.html` (wspierany przez `zap-raport.txt` i `zap-raport-po.txt`).
- **Higiena repozytorium:** nie commitować `backup/`, `docker/parameters.php`, tokenów ani prawdziwych haseł w `docker-compose.yml` (port `8080` pozostaje jako **Private**).

---

## 5. Użycie AI

- **Technologiczne:** asystent Gemini pomógł w diagnostyce środowiska Docker/Codespaces (wolumeny, pętla przekierowań, *Mixed Content*, przekierowania modułów na `localhost`) oraz przygotowaniu `docker/codespaces-proxy.php`, `docker/Dockerfile`, `docker/security-headers.conf` i `backup.sh`.
- **Dokumentacja:** pomoc w ułożeniu struktury i szkieletu `README.md`.
- **Weryfikacja ręczna:** samodzielne uruchomienie i sprawdzenie komend (`docker compose config`, `apache2ctl -t`, `curl -sI`), testy modułów w `/admin-lab/`, sprawdzenie DevTools, skany OWASP ZAP oraz weryfikacja spójności archiwów `backup/`.
- **Treści i grafiki na stronie sklepu:** `Generowanie polityki prywatności`