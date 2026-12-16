TOO MANY REQUESTS
set +H && docker compose exec shop bash -c 'sed -i "/RewriteCond %{HTTPS}/d; /X-Forwarded-Proto/d; /RewriteRule \^ https:/d" /var/www/html/.htaccess && rm -rf /var/www/html/var/cache/*' && docker compose exec db mariadb -u ps -phaslo1234 prestashop -e "UPDATE ps_configuration SET value = '0' WHERE name = 'PS_CANONICAL_REDIRECT';" && docker compose exec -u www-data shop php /var/www/html/bin/console cache:warmup --env=prod

+ 

Usunąc cookies
