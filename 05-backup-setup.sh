#!/bin/bash
#
# Automated Backup Setup for Appwrite
# Creates daily backups of Appwrite data
#
# Usage: sudo bash 05-backup-setup.sh

set -e

echo "=================================="
echo "Appwrite Backup Setup"
echo "=================================="
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo "Please run as root (use sudo)"
    exit 1
fi

# Get current user (the one who ran sudo)
ACTUAL_USER=${SUDO_USER:-$USER}
USER_HOME=$(eval echo ~$ACTUAL_USER)

echo "Configuration:"
echo "- User: $ACTUAL_USER"
echo "- Home: $USER_HOME"
echo ""

# Ask for backup location
echo "Backup Location Options:"
echo "1. External USB drive (recommended)"
echo "2. Network share (NAS/SMB)"
echo "3. Local directory on server"
echo ""
read -p "Choose backup location (1-3): " BACKUP_OPTION

case $BACKUP_OPTION in
    1)
        echo ""
        echo "Connected storage devices:"
        lsblk -o NAME,SIZE,TYPE,MOUNTPOINT,FSTYPE | grep -E 'disk|part'
        echo ""
        read -p "Enter mount point for external drive (e.g., /mnt/backup): " BACKUP_DIR
        
        # Create mount point if it doesn't exist
        mkdir -p $BACKUP_DIR
        
        echo ""
        echo "To auto-mount your USB drive on boot:"
        echo "1. Find device: sudo blkid"
        echo "2. Add to /etc/fstab: UUID=your-uuid $BACKUP_DIR ext4 defaults 0 2"
        ;;
    2)
        read -p "Enter network share path (e.g., //192.168.1.100/backup): " NAS_PATH
        read -p "Enter mount point (e.g., /mnt/nas-backup): " BACKUP_DIR
        read -p "Enter username for network share: " NAS_USER
        read -sp "Enter password: " NAS_PASS
        echo ""
        
        # Install cifs-utils for SMB/CIFS mounting
        apt install -y cifs-utils
        
        # Create mount point
        mkdir -p $BACKUP_DIR
        
        # Create credentials file
        cat > /root/.nas-credentials << EOF
username=$NAS_USER
password=$NAS_PASS
EOF
        chmod 600 /root/.nas-credentials
        
        # Add to fstab for auto-mount
        echo "$NAS_PATH $BACKUP_DIR cifs credentials=/root/.nas-credentials,iocharset=utf8 0 0" >> /etc/fstab
        
        # Try to mount
        mount $BACKUP_DIR || echo "Note: Mount will work after reboot if share is available"
        ;;
    3)
        read -p "Enter local backup directory (e.g., /backups): " BACKUP_DIR
        mkdir -p $BACKUP_DIR
        ;;
esac

# Create backup directory structure
APPWRITE_BACKUP_DIR="$BACKUP_DIR/appwrite"
mkdir -p $APPWRITE_BACKUP_DIR/{daily,weekly,monthly}

echo ""
echo "Backup directory created: $APPWRITE_BACKUP_DIR"

# Create backup script
cat > /usr/local/bin/backup-appwrite.sh << EOF
#!/bin/bash
#
# Appwrite Backup Script
# Backs up Docker volumes and configuration

set -e

BACKUP_ROOT="$APPWRITE_BACKUP_DIR"
DATE=\$(date +%Y-%m-%d_%H-%M-%S)
DAY_OF_WEEK=\$(date +%u)  # 1-7 (Monday-Sunday)
DAY_OF_MONTH=\$(date +%d)

# Determine backup type
if [ "\$DAY_OF_MONTH" = "01" ]; then
    BACKUP_TYPE="monthly"
elif [ "\$DAY_OF_WEEK" = "7" ]; then
    BACKUP_TYPE="weekly"
else
    BACKUP_TYPE="daily"
fi

BACKUP_DIR="\$BACKUP_ROOT/\$BACKUP_TYPE"
BACKUP_NAME="appwrite-backup-\$DATE"
BACKUP_PATH="\$BACKUP_DIR/\$BACKUP_NAME"

echo "=================================="
echo "Appwrite Backup - \$BACKUP_TYPE"
echo "=================================="
echo "Date: \$DATE"
echo "Location: \$BACKUP_PATH"
echo ""

# Create backup directory
mkdir -p "\$BACKUP_PATH"

# Stop Appwrite containers (optional - for consistent backup)
# Uncomment if you want to stop services during backup
# cd $USER_HOME/appwrite && docker compose stop

echo "[1/5] Backing up Docker volumes..."

# Backup MariaDB data
if docker volume inspect appwrite-mariadb > /dev/null 2>&1; then
    echo "Backing up MariaDB..."
    docker run --rm -v appwrite-mariadb:/data -v "\$BACKUP_PATH":/backup ubuntu \
        tar czf /backup/mariadb.tar.gz -C /data .
fi

# Backup Redis data
if docker volume inspect appwrite-redis > /dev/null 2>&1; then
    echo "Backing up Redis..."
    docker run --rm -v appwrite-redis:/data -v "\$BACKUP_PATH":/backup ubuntu \
        tar czf /backup/redis.tar.gz -C /data .
fi

# Backup uploads
if docker volume inspect appwrite-uploads > /dev/null 2>&1; then
    echo "Backing up uploads..."
    docker run --rm -v appwrite-uploads:/data -v "\$BACKUP_PATH":/backup ubuntu \
        tar czf /backup/uploads.tar.gz -C /data .
fi

# Backup certificates
if docker volume inspect appwrite-certificates > /dev/null 2>&1; then
    echo "Backing up certificates..."
    docker run --rm -v appwrite-certificates:/data -v "\$BACKUP_PATH":/backup ubuntu \
        tar czf /backup/certificates.tar.gz -C /data .
fi

# Backup functions
if docker volume inspect appwrite-functions > /dev/null 2>&1; then
    echo "Backing up functions..."
    docker run --rm -v appwrite-functions:/data -v "\$BACKUP_PATH":/backup ubuntu \
        tar czf /backup/functions.tar.gz -C /data .
fi

# Backup configuration
if docker volume inspect appwrite-config > /dev/null 2>&1; then
    echo "Backing up config..."
    docker run --rm -v appwrite-config:/data -v "\$BACKUP_PATH":/backup ubuntu \
        tar czf /backup/config.tar.gz -C /data .
fi

echo "[2/5] Backing up docker-compose configuration..."
if [ -f "$USER_HOME/appwrite/docker-compose.yml" ]; then
    cp "$USER_HOME/appwrite/docker-compose.yml" "\$BACKUP_PATH/"
    cp "$USER_HOME/appwrite/.env" "\$BACKUP_PATH/" 2>/dev/null || true
fi

echo "[3/5] Creating database dump..."
# SQL dump for extra safety
docker exec appwrite-mariadb mysqldump -u appwrite -pappwrite_password appwrite > "\$BACKUP_PATH/database.sql" 2>/dev/null || true

echo "[4/5] Creating backup manifest..."
cat > "\$BACKUP_PATH/MANIFEST.txt" << MANIFEST
Appwrite Backup Manifest
========================
Date: \$DATE
Type: \$BACKUP_TYPE
Hostname: \$(hostname)
Server IP: \$(hostname -I | awk '{print \$1}')

Backup Contents:
- MariaDB data volume
- Redis data volume
- File uploads
- SSL certificates
- Functions
- Configuration files
- Database SQL dump

Docker Volumes:
\$(docker volume ls | grep appwrite)

Container Status:
\$(docker ps --filter name=appwrite --format "table {{.Names}}\t{{.Status}}")
MANIFEST

echo "[5/5] Cleaning old backups..."
# Keep last 7 daily, 4 weekly, 12 monthly backups
find "\$BACKUP_ROOT/daily" -type d -name "appwrite-backup-*" -mtime +7 -exec rm -rf {} + 2>/dev/null || true
find "\$BACKUP_ROOT/weekly" -type d -name "appwrite-backup-*" -mtime +28 -exec rm -rf {} + 2>/dev/null || true
find "\$BACKUP_ROOT/monthly" -type d -name "appwrite-backup-*" -mtime +365 -exec rm -rf {} + 2>/dev/null || true

# Restart Appwrite if it was stopped
# cd $USER_HOME/appwrite && docker compose start

# Calculate backup size
BACKUP_SIZE=\$(du -sh "\$BACKUP_PATH" | awk '{print \$1}')

echo ""
echo "=================================="
echo "Backup Complete!"
echo "=================================="
echo "Type: \$BACKUP_TYPE"
echo "Size: \$BACKUP_SIZE"
echo "Location: \$BACKUP_PATH"
echo ""

# Log backup
echo "\$(date '+%Y-%m-%d %H:%M:%S') - \$BACKUP_TYPE backup completed: \$BACKUP_SIZE" >> "\$BACKUP_ROOT/backup.log"
EOF

chmod +x /usr/local/bin/backup-appwrite.sh

# Create restore script
cat > /usr/local/bin/restore-appwrite.sh << 'EOF'
#!/bin/bash
#
# Appwrite Restore Script
# Restores Appwrite from backup

set -e

if [ "$EUID" -ne 0 ]; then 
    echo "Please run as root (use sudo)"
    exit 1
fi

echo "=================================="
echo "Appwrite Restore"
echo "=================================="
echo ""

# List available backups
echo "Available backups:"
find $APPWRITE_BACKUP_DIR -type d -name "appwrite-backup-*" | sort -r | head -20

echo ""
read -p "Enter full path to backup directory: " RESTORE_PATH

if [ ! -d "$RESTORE_PATH" ]; then
    echo "Error: Backup directory not found"
    exit 1
fi

echo ""
echo "This will restore Appwrite from:"
echo "$RESTORE_PATH"
echo ""
echo "WARNING: This will overwrite current data!"
read -p "Are you sure? (type 'yes' to continue): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
    echo "Restore cancelled"
    exit 0
fi

echo ""
echo "[1/4] Stopping Appwrite..."
cd $USER_HOME/appwrite && docker compose down

echo "[2/4] Removing old volumes..."
docker volume rm appwrite-mariadb appwrite-redis appwrite-uploads appwrite-certificates appwrite-functions appwrite-config 2>/dev/null || true

echo "[3/4] Restoring volumes..."

# Restore each volume
for volume in mariadb redis uploads certificates functions config; do
    if [ -f "$RESTORE_PATH/${volume}.tar.gz" ]; then
        echo "Restoring $volume..."
        docker volume create appwrite-$volume
        docker run --rm -v appwrite-$volume:/data -v "$RESTORE_PATH":/backup ubuntu \
            tar xzf /backup/${volume}.tar.gz -C /data
    fi
done

# Restore configuration
if [ -f "$RESTORE_PATH/docker-compose.yml" ]; then
    cp "$RESTORE_PATH/docker-compose.yml" "$USER_HOME/appwrite/"
    cp "$RESTORE_PATH/.env" "$USER_HOME/appwrite/" 2>/dev/null || true
fi

echo "[4/4] Starting Appwrite..."
cd $USER_HOME/appwrite && docker compose up -d

echo ""
echo "=================================="
echo "Restore Complete!"
echo "=================================="
echo ""
echo "Appwrite should be available shortly"
echo "Check status: cd ~/appwrite && docker compose ps"
echo ""
EOF

chmod +x /usr/local/bin/restore-appwrite.sh

# Set up cron job for automatic backups
echo ""
echo "[1/2] Setting up automated daily backups..."

# Create cron job (runs at 2 AM daily)
(crontab -l 2>/dev/null | grep -v backup-appwrite; echo "0 2 * * * /usr/local/bin/backup-appwrite.sh >> /var/log/appwrite-backup.log 2>&1") | crontab -

echo "Daily backup scheduled for 2:00 AM"

# Run first backup now (optional)
echo ""
read -p "Run initial backup now? (y/n) " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "[2/2] Running initial backup..."
    /usr/local/bin/backup-appwrite.sh
else
    echo "[2/2] Skipping initial backup"
fi

# Create backup guide
cat > ~/backup-restore-guide.txt << EOF
APPWRITE BACKUP & RESTORE GUIDE
===============================

Backup Locations:
----------------
Main backup directory: $APPWRITE_BACKUP_DIR
- daily/   : Daily backups (kept for 7 days)
- weekly/  : Weekly backups (kept for 4 weeks)
- monthly/ : Monthly backups (kept for 12 months)

Backup Schedule:
---------------
- Daily: 2:00 AM (automatic)
- Weekly: Every Sunday
- Monthly: 1st of each month

Manual Commands:
---------------
Run backup manually:
  sudo /usr/local/bin/backup-appwrite.sh

Restore from backup:
  sudo /usr/local/bin/restore-appwrite.sh

View backup logs:
  tail -f /var/log/appwrite-backup.log
  cat $APPWRITE_BACKUP_DIR/backup.log

List backups:
  ls -lh $APPWRITE_BACKUP_DIR/daily/
  ls -lh $APPWRITE_BACKUP_DIR/weekly/
  ls -lh $APPWRITE_BACKUP_DIR/monthly/

Backup Contents:
---------------
Each backup includes:
- MariaDB database volume
- Redis cache volume
- File uploads
- SSL certificates
- Serverless functions
- Configuration files
- Database SQL dump
- docker-compose.yml and .env

Restore Process:
---------------
1. Run restore script:
   sudo /usr/local/bin/restore-appwrite.sh

2. Select backup from list

3. Confirm restoration (type 'yes')

4. Wait for restore to complete

5. Verify Appwrite is working:
   cd ~/appwrite && docker compose ps

Best Practices:
--------------
1. Test restores regularly (monthly)
2. Keep backups on separate physical drive
3. Consider off-site backups (cloud storage)
4. Monitor backup logs for failures
5. Verify backup sizes are reasonable
6. Document any custom configurations

3-2-1 Backup Strategy:
---------------------
Current setup provides 2 of 3:
✓ 3 copies: Original + daily + weekly/monthly
✓ 2 different media: Server + external drive
✗ 1 off-site: Add cloud backup for complete protection

Off-site Backup Options:
-----------------------
1. rsync to remote server
2. rclone to cloud storage (Google Drive, Dropbox, etc.)
3. Manual monthly copy to another location
4. Encrypted backup to cloud with duplicity

Monitor Backup Health:
---------------------
Check last backup date:
  ls -lt $APPWRITE_BACKUP_DIR/daily/ | head -5

Check backup sizes:
  du -sh $APPWRITE_BACKUP_DIR/*

Check for errors:
  grep -i error /var/log/appwrite-backup.log

Troubleshooting:
---------------
If backup fails:
1. Check disk space: df -h
2. Check backup drive is mounted: mount | grep $BACKUP_DIR
3. Check Docker is running: docker ps
4. Check logs: tail /var/log/appwrite-backup.log

If restore fails:
1. Ensure Appwrite is stopped
2. Check backup directory exists and contains files
3. Verify backup files are not corrupted
4. Check available disk space

Emergency Recovery:
------------------
If server fails completely:
1. Install Ubuntu on new/repaired system
2. Run setup scripts (01-04)
3. Install Appwrite (02)
4. Copy backup to new system
5. Run restore script
6. Verify all data is present
EOF

echo ""
echo "=================================="
echo "Backup Setup Complete!"
echo "=================================="
echo ""
echo "Backup Configuration:"
echo "- Location: $APPWRITE_BACKUP_DIR"
echo "- Schedule: Daily at 2:00 AM"
echo "- Retention: 7 daily, 4 weekly, 12 monthly"
echo ""
echo "Commands:"
echo "- Manual backup: sudo /usr/local/bin/backup-appwrite.sh"
echo "- Restore: sudo /usr/local/bin/restore-appwrite.sh"
echo "- View logs: tail -f /var/log/appwrite-backup.log"
echo ""
echo "Files Created:"
echo "- ~/backup-restore-guide.txt"
echo ""
echo "Next Steps:"
echo "1. Test the backup system"
echo "2. Document your backup location"
echo "3. Set up off-site backup (recommended)"
echo "4. Test restore process monthly"
echo ""
