#!/bin/bash
set -e

DOMAIN=$1
EMAIL=$2
PASSWORD=$3

# Install PHP 8.3 and extensions
add-apt-repository ppa:ondrej/php -y
apt-get update
apt-get install -y php8.3 php8.3-{cli,common,gd,mysql,mbstring,bcmath,xml,curl,zip,intl,sqlite3,fpm} nginx

# Install Composer
curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer

# Setup Pelican Directory
mkdir -p /var/www/pelican
cd /var/www/pelican

# Download Panel
curl -L https://github.com/pelican-dev/panel/releases/latest/download/panel.tar.gz | tar -xzv

# Install Dependencies
chmod -R 755 storage/* bootstrap/cache/
COMPOSER_ALLOW_SUPERUSER=1 composer install --no-dev --optimize-autoloader

# Setup Environment
# php artisan p:environment:setup is failing with flags, so we configure .env directly
cp .env.example .env
sed -i "s|APP_URL=http://panel.test|APP_URL=https://panel.$DOMAIN|" .env
sed -i "s|APP_TIMEZONE=UTC|APP_TIMEZONE=UTC|" .env
sed -i "s|CACHE_DRIVER=redis|CACHE_DRIVER=file|" .env
sed -i "s|SESSION_DRIVER=redis|SESSION_DRIVER=file|" .env
sed -i "s|QUEUE_CONNECTION=redis|QUEUE_CONNECTION=database|" .env

# Setup Database (SQLite)
touch database/database.sqlite
# We need to configure .env to use sqlite
sed -i 's/DB_CONNECTION=mysql/DB_CONNECTION=sqlite/' .env
sed -i 's/DB_HOST=127.0.0.1/#DB_HOST=127.0.0.1/' .env
sed -i 's/DB_PORT=3306/#DB_PORT=3306/' .env
sed -i 's/DB_DATABASE=panel/DB_DATABASE=\/var\/www\/pelican\/database\/database.sqlite/' .env
sed -i 's/DB_USERNAME=pelican/#DB_USERNAME=pelican/' .env
sed -i 's/DB_PASSWORD=/#DB_PASSWORD=/' .env

# Generate Key
php artisan key:generate --force

# Migrate Database
php artisan migrate --seed --force

# Create Admin User
php artisan p:user:make --email="$EMAIL" --password="$PASSWORD" --admin=1 --no-interaction || true

# Set Permissions
chown -R www-data:www-data /var/www/pelican

# Configure NGINX
cat <<EOF > /etc/nginx/sites-available/pelican.conf
server_tokens off;

server {
    listen 80;
    server_name panel.$DOMAIN;
    
    root /var/www/pelican/public;
    index index.php;
    
    access_log /var/log/nginx/pelican.app-access.log;
    error_log  /var/log/nginx/pelican.app-error.log error;
    
    client_max_body_size 100m;
    client_body_timeout 120s;
    sendfile off;
    
    # No SSL configuration here because Cloudflare Tunnel handles it
    # and forwards to port 80.
    
    add_header X-Content-Type-Options nosniff;
    add_header X-XSS-Protection "1; mode=block";
    add_header X-Robots-Tag none;
    add_header Content-Security-Policy "frame-ancestors 'self'";
    add_header X-Frame-Options DENY;
    add_header Referrer-Policy same-origin;
    
    location / {
        try_files \$uri \$uri/ /index.php?\$query_string;
    }
    
    location ~ \.php$ {
        fastcgi_split_path_info ^(.+\.php)(/.+)$;
        fastcgi_pass unix:/run/php/php8.3-fpm.sock;
        fastcgi_index index.php;
        include fastcgi_params;
        fastcgi_param PHP_VALUE "upload_max_filesize = 100M \n post_max_size=100M";
        fastcgi_param SCRIPT_FILENAME \$document_root\$fastcgi_script_name;
        fastcgi_param HTTP_PROXY "";
        fastcgi_intercept_errors off;
        fastcgi_buffer_size 16k;
        fastcgi_buffers 4 16k;
        fastcgi_connect_timeout 300;
        fastcgi_send_timeout 300;
        fastcgi_read_timeout 300;
        include /etc/nginx/fastcgi_params;
    }
    
    location ~ /\.ht {
        deny all;
    }
}
EOF

ln -s /etc/nginx/sites-available/pelican.conf /etc/nginx/sites-enabled/
rm -f /etc/nginx/sites-enabled/default
systemctl restart nginx

# Setup Queue Worker
cat <<EOF > /etc/systemd/system/pelican.service
[Unit]
Description=Pelican Queue Worker
After=network.target

[Service]
User=www-data
Group=www-data
Restart=always
ExecStart=/usr/bin/php /var/www/pelican/artisan queue:work --queue=high,standard,low --sleep=3 --tries=3
StartLimitInterval=180
StartLimitBurst=30
RestartSec=5s

[Install]
WantedBy=multi-user.target
EOF

systemctl enable --now pelican.service
