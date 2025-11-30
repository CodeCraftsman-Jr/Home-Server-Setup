#!/bin/bash
#
# Appwrite Installation Script (Optimized for 4GB RAM)
# For Lenovo B490 with Ubuntu Server 24.04 LTS
#
# Usage: bash 02-appwrite-install.sh

set -e  # Exit on error

echo "=================================="
echo "Appwrite Installation (4GB RAM Optimized)"
echo "=================================="
echo ""

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo "Error: Docker is not installed. Please run 01-ubuntu-server-setup.sh first."
    exit 1
fi

# Check if user is in docker group
if ! groups | grep -q docker; then
    echo "Warning: Current user is not in docker group. You may need to run with sudo."
fi

# Get server IP address
SERVER_IP=$(hostname -I | awk '{print $1}')

# Ask for configuration
echo "Appwrite Configuration"
echo "======================"
echo ""
read -p "Enter your domain name (or press Enter to use $SERVER_IP): " DOMAIN
DOMAIN=${DOMAIN:-$SERVER_IP}

read -p "Enter your email for SSL certificates (optional, press Enter to skip): " EMAIL

# Generate secure secrets
_APP_OPENSSL_KEY_V1=$(openssl rand -base64 32)

echo ""
echo "Configuration:"
echo "- Domain: $DOMAIN"
echo "- Email: ${EMAIL:-Not set}"
echo ""
read -p "Proceed with installation? (y/n) " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Installation cancelled."
    exit 0
fi

# Create Appwrite directory
APPWRITE_DIR="$HOME/appwrite"
mkdir -p $APPWRITE_DIR
cd $APPWRITE_DIR

echo ""
echo "[1/5] Creating optimized docker-compose.yml for 4GB RAM..."

# Create docker-compose file with memory limits
cat > docker-compose.yml << EOF
version: '3'

services:
  traefik:
    image: traefik:2.11
    container_name: appwrite-traefik
    command:
      - --providers.docker=true
      - --providers.docker.exposedbydefault=false
      - --entrypoints.web.address=:80
      - --entrypoints.websecure.address=:443
    restart: unless-stopped
    ports:
      - 80:80
      - 443:443
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock:ro
      - appwrite-certificates:/certificates
    mem_limit: 128m
    networks:
      - appwrite

  appwrite:
    image: appwrite/appwrite:1.6
    container_name: appwrite
    restart: unless-stopped
    mem_limit: 512m
    networks:
      - appwrite
    labels:
      - traefik.enable=true
      - traefik.http.routers.appwrite.rule=Host(\`$DOMAIN\`)
      - traefik.http.routers.appwrite.entrypoints=web,websecure
      - traefik.http.services.appwrite.loadbalancer.server.port=80
    volumes:
      - appwrite-uploads:/storage/uploads:rw
      - appwrite-cache:/storage/cache:rw
      - appwrite-config:/storage/config:rw
      - appwrite-certificates:/storage/certificates:rw
      - appwrite-functions:/storage/functions:rw
    depends_on:
      - mariadb
      - redis
    environment:
      - _APP_ENV=production
      - _APP_LOCALE=en
      - _APP_OPTIONS_ABUSE=enabled
      - _APP_OPTIONS_FORCE_HTTPS=disabled
      - _APP_OPENSSL_KEY_V1=$_APP_OPENSSL_KEY_V1
      - _APP_DOMAIN=$DOMAIN
      - _APP_DOMAIN_TARGET=$DOMAIN
      - _APP_REDIS_HOST=redis
      - _APP_REDIS_PORT=6379
      - _APP_DB_HOST=mariadb
      - _APP_DB_PORT=3306
      - _APP_DB_SCHEMA=appwrite
      - _APP_DB_USER=appwrite
      - _APP_DB_PASS=appwrite_password
      - _APP_SYSTEM_EMAIL_NAME=Appwrite
      - _APP_SYSTEM_EMAIL_ADDRESS=${EMAIL:-admin@localhost}
      - _APP_SYSTEM_RESPONSE_FORMAT=
      - _APP_SYSTEM_SECURITY_EMAIL_ADDRESS=${EMAIL:-security@localhost}
      - _APP_LOGGING_PROVIDER=
      - _APP_LOGGING_CONFIG=
      - _APP_USAGE_STATS=enabled
      - _APP_STORAGE_LIMIT=30000000000

  appwrite-worker-audits:
    image: appwrite/appwrite:1.6
    container_name: appwrite-worker-audits
    restart: unless-stopped
    mem_limit: 256m
    networks:
      - appwrite
    depends_on:
      - redis
      - mariadb
    environment:
      - _APP_ENV=production
      - _APP_OPENSSL_KEY_V1=$_APP_OPENSSL_KEY_V1
      - _APP_REDIS_HOST=redis
      - _APP_REDIS_PORT=6379
      - _APP_DB_HOST=mariadb
      - _APP_DB_PORT=3306
      - _APP_DB_SCHEMA=appwrite
      - _APP_DB_USER=appwrite
      - _APP_DB_PASS=appwrite_password
      - _APP_LOGGING_PROVIDER=
      - _APP_LOGGING_CONFIG=
    command: worker-audits

  appwrite-worker-webhooks:
    image: appwrite/appwrite:1.6
    container_name: appwrite-worker-webhooks
    restart: unless-stopped
    mem_limit: 256m
    networks:
      - appwrite
    depends_on:
      - redis
      - mariadb
    environment:
      - _APP_ENV=production
      - _APP_OPENSSL_KEY_V1=$_APP_OPENSSL_KEY_V1
      - _APP_REDIS_HOST=redis
      - _APP_REDIS_PORT=6379
      - _APP_SYSTEM_SECURITY_EMAIL_ADDRESS=${EMAIL:-security@localhost}
      - _APP_LOGGING_PROVIDER=
      - _APP_LOGGING_CONFIG=
    command: worker-webhooks

  appwrite-worker-deletes:
    image: appwrite/appwrite:1.6
    container_name: appwrite-worker-deletes
    restart: unless-stopped
    mem_limit: 256m
    networks:
      - appwrite
    depends_on:
      - redis
      - mariadb
    volumes:
      - appwrite-uploads:/storage/uploads:rw
      - appwrite-cache:/storage/cache:rw
      - appwrite-certificates:/storage/certificates:rw
    environment:
      - _APP_ENV=production
      - _APP_OPENSSL_KEY_V1=$_APP_OPENSSL_KEY_V1
      - _APP_REDIS_HOST=redis
      - _APP_REDIS_PORT=6379
      - _APP_DB_HOST=mariadb
      - _APP_DB_PORT=3306
      - _APP_DB_SCHEMA=appwrite
      - _APP_DB_USER=appwrite
      - _APP_DB_PASS=appwrite_password
      - _APP_LOGGING_PROVIDER=
      - _APP_LOGGING_CONFIG=
    command: worker-deletes

  appwrite-worker-databases:
    image: appwrite/appwrite:1.6
    container_name: appwrite-worker-databases
    restart: unless-stopped
    mem_limit: 256m
    networks:
      - appwrite
    depends_on:
      - redis
      - mariadb
    environment:
      - _APP_ENV=production
      - _APP_OPENSSL_KEY_V1=$_APP_OPENSSL_KEY_V1
      - _APP_REDIS_HOST=redis
      - _APP_REDIS_PORT=6379
      - _APP_DB_HOST=mariadb
      - _APP_DB_PORT=3306
      - _APP_DB_SCHEMA=appwrite
      - _APP_DB_USER=appwrite
      - _APP_DB_PASS=appwrite_password
      - _APP_LOGGING_PROVIDER=
      - _APP_LOGGING_CONFIG=
    command: worker-databases

  appwrite-worker-builds:
    image: appwrite/appwrite:1.6
    container_name: appwrite-worker-builds
    restart: unless-stopped
    mem_limit: 512m
    networks:
      - appwrite
    depends_on:
      - redis
      - mariadb
    volumes:
      - appwrite-functions:/storage/functions:rw
      - /var/run/docker.sock:/var/run/docker.sock
    environment:
      - _APP_ENV=production
      - _APP_OPENSSL_KEY_V1=$_APP_OPENSSL_KEY_V1
      - _APP_REDIS_HOST=redis
      - _APP_REDIS_PORT=6379
      - _APP_DB_HOST=mariadb
      - _APP_DB_PORT=3306
      - _APP_DB_SCHEMA=appwrite
      - _APP_DB_USER=appwrite
      - _APP_DB_PASS=appwrite_password
      - _APP_LOGGING_PROVIDER=
      - _APP_LOGGING_CONFIG=
    command: worker-builds

  appwrite-worker-certificates:
    image: appwrite/appwrite:1.6
    container_name: appwrite-worker-certificates
    restart: unless-stopped
    mem_limit: 128m
    networks:
      - appwrite
    depends_on:
      - redis
      - mariadb
    volumes:
      - appwrite-config:/storage/config:rw
      - appwrite-certificates:/storage/certificates:rw
    environment:
      - _APP_ENV=production
      - _APP_OPENSSL_KEY_V1=$_APP_OPENSSL_KEY_V1
      - _APP_REDIS_HOST=redis
      - _APP_REDIS_PORT=6379
      - _APP_DB_HOST=mariadb
      - _APP_DB_PORT=3306
      - _APP_DB_SCHEMA=appwrite
      - _APP_DB_USER=appwrite
      - _APP_DB_PASS=appwrite_password
      - _APP_DOMAIN=$DOMAIN
      - _APP_DOMAIN_TARGET=$DOMAIN
      - _APP_SYSTEM_SECURITY_EMAIL_ADDRESS=${EMAIL:-security@localhost}
      - _APP_LOGGING_PROVIDER=
      - _APP_LOGGING_CONFIG=
    command: worker-certificates

  appwrite-worker-functions:
    image: appwrite/appwrite:1.6
    container_name: appwrite-worker-functions
    restart: unless-stopped
    mem_limit: 512m
    networks:
      - appwrite
    depends_on:
      - redis
      - mariadb
    volumes:
      - appwrite-functions:/storage/functions:rw
      - /var/run/docker.sock:/var/run/docker.sock
    environment:
      - _APP_ENV=production
      - _APP_OPENSSL_KEY_V1=$_APP_OPENSSL_KEY_V1
      - _APP_REDIS_HOST=redis
      - _APP_REDIS_PORT=6379
      - _APP_DB_HOST=mariadb
      - _APP_DB_PORT=3306
      - _APP_DB_SCHEMA=appwrite
      - _APP_DB_USER=appwrite
      - _APP_DB_PASS=appwrite_password
      - _APP_LOGGING_PROVIDER=
      - _APP_LOGGING_CONFIG=
    command: worker-functions

  appwrite-worker-mails:
    image: appwrite/appwrite:1.6
    container_name: appwrite-worker-mails
    restart: unless-stopped
    mem_limit: 128m
    networks:
      - appwrite
    depends_on:
      - redis
    environment:
      - _APP_ENV=production
      - _APP_OPENSSL_KEY_V1=$_APP_OPENSSL_KEY_V1
      - _APP_REDIS_HOST=redis
      - _APP_REDIS_PORT=6379
      - _APP_SYSTEM_EMAIL_NAME=Appwrite
      - _APP_SYSTEM_EMAIL_ADDRESS=${EMAIL:-admin@localhost}
      - _APP_LOGGING_PROVIDER=
      - _APP_LOGGING_CONFIG=
    command: worker-mails

  appwrite-worker-messaging:
    image: appwrite/appwrite:1.6
    container_name: appwrite-worker-messaging
    restart: unless-stopped
    mem_limit: 256m
    networks:
      - appwrite
    depends_on:
      - redis
    environment:
      - _APP_ENV=production
      - _APP_OPENSSL_KEY_V1=$_APP_OPENSSL_KEY_V1
      - _APP_REDIS_HOST=redis
      - _APP_REDIS_PORT=6379
      - _APP_LOGGING_PROVIDER=
      - _APP_LOGGING_CONFIG=
    command: worker-messaging

  appwrite-maintenance:
    image: appwrite/appwrite:1.6
    container_name: appwrite-maintenance
    restart: unless-stopped
    mem_limit: 128m
    networks:
      - appwrite
    depends_on:
      - redis
    environment:
      - _APP_ENV=production
      - _APP_OPENSSL_KEY_V1=$_APP_OPENSSL_KEY_V1
      - _APP_REDIS_HOST=redis
      - _APP_REDIS_PORT=6379
      - _APP_DB_HOST=mariadb
      - _APP_DB_PORT=3306
      - _APP_DB_SCHEMA=appwrite
      - _APP_DB_USER=appwrite
      - _APP_DB_PASS=appwrite_password
      - _APP_LOGGING_PROVIDER=
      - _APP_LOGGING_CONFIG=
    command: maintenance

  mariadb:
    image: mariadb:10.11
    container_name: appwrite-mariadb
    restart: unless-stopped
    mem_limit: 1024m
    networks:
      - appwrite
    volumes:
      - appwrite-mariadb:/var/lib/mysql:rw
    environment:
      - MYSQL_ROOT_PASSWORD=rootpassword
      - MYSQL_DATABASE=appwrite
      - MYSQL_USER=appwrite
      - MYSQL_PASSWORD=appwrite_password
    command: --default-authentication-plugin=mysql_native_password --innodb-flush-method=fsync --innodb-buffer-pool-size=512M --wait_timeout=28800

  redis:
    image: redis:7.2-alpine
    container_name: appwrite-redis
    restart: unless-stopped
    mem_limit: 256m
    networks:
      - appwrite
    volumes:
      - appwrite-redis:/data:rw
    command: --maxmemory 200mb --maxmemory-policy allkeys-lru

networks:
  appwrite:

volumes:
  appwrite-mariadb:
  appwrite-redis:
  appwrite-cache:
  appwrite-uploads:
  appwrite-certificates:
  appwrite-functions:
  appwrite-config:
EOF

echo "Docker Compose file created successfully!"

# Create .env file
cat > .env << EOF
_APP_OPENSSL_KEY_V1=$_APP_OPENSSL_KEY_V1
_APP_DOMAIN=$DOMAIN
_APP_DOMAIN_TARGET=$DOMAIN
EOF

echo ""
echo "[2/5] Pulling Docker images (this may take several minutes)..."
docker compose pull

echo ""
echo "[3/5] Starting Appwrite containers..."
docker compose up -d

echo ""
echo "[4/5] Waiting for Appwrite to initialize (60 seconds)..."
sleep 60

echo ""
echo "[5/5] Checking container status..."
docker compose ps

echo ""
echo "=================================="
echo "Appwrite Installation Complete!"
echo "=================================="
echo ""
echo "Access your Appwrite instance:"
echo "- Console: http://$DOMAIN"
echo "- API Endpoint: http://$DOMAIN/v1"
echo ""
echo "First-time setup:"
echo "1. Open http://$DOMAIN in your browser"
echo "2. Create your admin account"
echo "3. Create your first project"
echo ""
echo "Useful commands:"
echo "- Check status: cd $APPWRITE_DIR && docker compose ps"
echo "- View logs: cd $APPWRITE_DIR && docker compose logs -f"
echo "- Stop Appwrite: cd $APPWRITE_DIR && docker compose stop"
echo "- Start Appwrite: cd $APPWRITE_DIR && docker compose start"
echo "- Restart Appwrite: cd $APPWRITE_DIR && docker compose restart"
echo ""
echo "Memory usage:"
docker stats --no-stream --format "table {{.Container}}\t{{.MemUsage}}" | head -15
echo ""
echo "Next steps:"
echo "- Run 03-networking-security.sh to configure firewall and SSL"
echo "- Run 04-thermal-management.sh to optimize laptop cooling"
echo ""
