FROM prestashop/prestashop:9.0

RUN a2enmod headers \
    && echo "ServerName localhost" > /etc/apache2/conf-available/servername.conf \
    && a2enconf servername
