# Appwrite Home Server Setup Guide

Complete guide to transform your **Lenovo B490 laptop** (4GB RAM, 240GB SSD) into a self-hosted Appwrite server for web hosting, cloud storage, databases, and backend services.

---

## 📋 Table of Contents

1. [Overview](#overview)
2. [Prerequisites](#prerequisites)
3. [Hardware Specifications](#hardware-specifications)
4. [Installation Steps](#installation-steps)
5. [Configuration](#configuration)
6. [Accessing Appwrite](#accessing-appwrite)
7. [Maintenance](#maintenance)
8. [Troubleshooting](#troubleshooting)
9. [Best Practices](#best-practices)
10. [Useful Commands](#useful-commands)

---

## 🎯 Overview

This setup will configure your Lenovo B490 as a **24/7 home server** running:

- **Appwrite**: Backend-as-a-Service platform
  - Authentication (OAuth, email/password, magic links, etc.)
  - Database (collections, documents, queries)
  - File Storage (with compression and transformations)
  - Serverless Functions (30+ runtimes)
  - Real-time subscriptions
  - Messaging (email, SMS, push notifications)
  
- **Additional Services**:
  - Web hosting via Appwrite Sites
  - Private cloud storage
  - Database server (MariaDB)
  - RESTful and GraphQL APIs

### What You'll Get

✅ Complete backend solution in one platform  
✅ Web-based admin dashboard  
✅ Automatic security and authentication  
✅ File storage with CDN capabilities  
✅ Real-time database subscriptions  
✅ Serverless functions in multiple languages  
✅ Mobile and web SDKs ready to use

---

## 📦 Prerequisites

### Required Hardware
- **Lenovo B490** (or similar laptop)
- **240GB SSD** (for OS and applications)
- **4GB RAM** (8GB+ recommended but 4GB will work with optimizations)
- **Ethernet connection** (WiFi works but Ethernet is more stable)
- **External USB drive** (for backups, 500GB+ recommended)
- **Laptop cooling pad** (recommended for 24/7 operation)

### Software Requirements
- **USB drive** (8GB+) for Ubuntu installation media
- **Rufus** (Windows) or **Etcher** (any OS) for creating bootable USB
- **Ubuntu Server 24.04 LTS ISO** (download from ubuntu.com)

### Knowledge Requirements
- Basic Linux command line usage
- Understanding of SSH (for remote access)
- Basic networking concepts (IP addresses, ports, DNS)

---

## 🖥️ Hardware Specifications

### Lenovo B490 Typical Specs
```
CPU: Intel Core i3-3110M / i5-3210M (Ivy Bridge, 2012)
RAM: 4GB DDR3 (upgradeable to 16GB)
Storage: 240GB SSD
Network: Gigabit Ethernet + WiFi
Ports: 3x USB, HDMI, VGA, SD Card
TDP: 35W (low power consumption)
```

### Resource Allocation for 4GB RAM
```
Operating System:      ~500MB
Docker Engine:         ~200MB
Appwrite Core:         ~512MB
MariaDB Database:      ~1GB
Redis Cache:           ~256MB
Worker Processes:      ~1.2GB
Available Buffer:      ~300MB
Swap File:             8GB (emergency overflow)
```

---

## 🚀 Installation Steps

### Step 1: Install Ubuntu Server 24.04 LTS

1. **Download Ubuntu Server**
   - Visit: https://ubuntu.com/download/server
   - Download: Ubuntu Server 24.04 LTS (64-bit)

2. **Create Bootable USB**
   - **Windows**: Use Rufus (https://rufus.ie)
   - **macOS/Linux**: Use Etcher (https://www.balena.io/etcher)
   - Write ISO to USB drive (8GB minimum)

3. **Install Ubuntu Server**
   ```
   a. Insert USB and boot from it (F12/F2 during startup)
   b. Select "Install Ubuntu Server"
   c. Choose language and keyboard layout
   d. Configure network (use Ethernet for stability)
      - Select DHCP for automatic IP (or configure static IP)
   e. Storage configuration:
      - Use entire disk (240GB SSD)
      - No LVM or encryption needed (optional if you want it)
   f. Profile setup:
      - Name: appwrite-server
      - Username: [your choice]
      - Password: [strong password]
   g. SSH Setup:
      - ✓ Install OpenSSH server (important for remote access)
   h. Featured Server Snaps:
      - Skip all (we'll install manually)
   i. Complete installation and reboot
   j. Remove USB drive when prompted
   ```

4. **First Login**
   ```bash
   # Login with your username and password
   # Get your server's IP address
   ip addr show
   
   # Note your IP (e.g., 192.168.1.100)
   # You can now SSH from another computer:
   ssh username@192.168.1.100
   ```

---

### Step 2: Run Initial Server Setup

Transfer all setup scripts to your server:

**Option A: Using SCP (from Windows PowerShell)**
```powershell
# Navigate to the directory with scripts
cd "C:\Users\vasa\OneDrive\Desktop\New folder"

# Copy all scripts to server
scp *.sh username@192.168.1.100:~/

# SSH into server
ssh username@192.168.1.100
```

**Option B: Using Git**
```bash
# On Ubuntu server
git clone https://your-repo-url
cd your-repo-directory
```

**Option C: Manual Copy**
```bash
# Create files manually on server using nano
nano 01-ubuntu-server-setup.sh
# Paste content, Ctrl+X to save
```

**Run the setup script:**
```bash
# Make scripts executable
chmod +x *.sh

# Run Ubuntu setup (installs Docker, swap, etc.)
sudo bash 01-ubuntu-server-setup.sh
```

This script will:
- ✓ Update all system packages
- ✓ Install Docker and Docker Compose
- ✓ Create 8GB swap file
- ✓ Configure laptop lid behavior
- ✓ Install monitoring tools
- ✓ Set up automatic security updates

**Reboot after completion:**
```bash
sudo reboot
```

---

### Step 3: Install Appwrite

After reboot, SSH back into your server:

```bash
ssh username@192.168.1.100

# Run Appwrite installation
bash 02-appwrite-install.sh
```

**During installation you'll be asked:**
1. **Domain name**: Enter your domain or press Enter to use IP address
2. **Email**: For SSL certificates (optional)
3. **Confirm**: Type 'y' to proceed

**Installation process:**
- Downloads Appwrite Docker images (~2GB)
- Creates optimized configuration for 4GB RAM
- Starts all Appwrite containers
- Takes 5-10 minutes depending on internet speed

**Verify installation:**
```bash
cd ~/appwrite
docker compose ps
```

All containers should show "Up" status.

---

### Step 4: Configure Security & Networking

```bash
# Run security setup
sudo bash 03-networking-security.sh
```

This configures:
- ✓ UFW firewall (ports 22, 80, 443)
- ✓ Fail2ban (brute-force protection)
- ✓ SSH hardening
- ✓ Optional: Dynamic DNS setup

**Configure your router** for internet access:
1. Log into your router (usually http://192.168.1.1)
2. Find "Port Forwarding" or "Virtual Server"
3. Add these rules:
   ```
   Service: Appwrite-HTTP
   External Port: 80
   Internal IP: [your server IP]
   Internal Port: 80
   Protocol: TCP
   
   Service: Appwrite-HTTPS
   External Port: 443
   Internal IP: [your server IP]
   Internal Port: 443
   Protocol: TCP
   ```

See `~/port-forwarding-guide.txt` for detailed router instructions.

---

### Step 5: Configure Thermal Management

```bash
# Run thermal setup
sudo bash 04-thermal-management.sh
```

This configures:
- ✓ TLP for power/thermal management
- ✓ Battery charge limiting (60-80%)
- ✓ Temperature monitoring
- ✓ CPU frequency optimization
- ✓ Automated alerts for overheating

**Physical setup recommendations:**
- Elevate laptop with stand or books
- Use laptop cooling pad
- Keep vents clear
- Maintain room temperature <25°C

Check temperatures anytime:
```bash
check-system
sensors
```

---

### Step 6: Set Up Automated Backups

```bash
# Run backup setup
sudo bash 05-backup-setup.sh
```

**Choose backup location:**
1. External USB drive (recommended)
2. Network storage (NAS)
3. Local directory

**Backup schedule:**
- Daily: 2:00 AM (kept 7 days)
- Weekly: Sundays (kept 4 weeks)
- Monthly: 1st of month (kept 12 months)

**Manual backup:**
```bash
sudo /usr/local/bin/backup-appwrite.sh
```

**Restore from backup:**
```bash
sudo /usr/local/bin/restore-appwrite.sh
```

---

## ⚙️ Configuration

### Initial Appwrite Setup

1. **Access Appwrite Console**
   ```
   Open browser: http://your-server-ip
   or: http://your-domain.com
   ```

2. **Create Admin Account**
   - Email: your-email@example.com
   - Password: Strong password (12+ characters)
   - Name: Your name

3. **Create Your First Project**
   - Name: My First App
   - Project ID: (auto-generated or custom)
   - Region: Select closest

4. **Configure Project Settings**
   - Go to Project → Settings
   - Add platforms (Web, Android, iOS, etc.)
   - Configure OAuth providers if needed
   - Set up webhooks (optional)

### Adding Web Platform

```
Dashboard → Your Project → Settings → Platforms → Add Platform
Platform: Web App
Name: My Website
Hostname: your-domain.com (or localhost for development)
```

### Creating a Database

```
Dashboard → Your Project → Databases → Create Database
Name: main_db
Database ID: main_db (or auto-generated)

Then create collections (tables):
Collection: users_data
Attributes: Add fields like name, email, age, etc.
Permissions: Configure read/write access
```

### Setting Up Storage

```
Dashboard → Your Project → Storage → Create Bucket
Name: user_avatars
Max File Size: 10MB
Allowed File Extensions: jpg, png, gif
Permissions: Configure access rules
```

### Creating Functions

```
Dashboard → Your Project → Functions → Create Function
Name: send_welcome_email
Runtime: Node.js 18.0
Events: users.*.create (triggered on user creation)
```

---

## 🌐 Accessing Appwrite

### Local Network Access
```
Console: http://192.168.1.100
API Endpoint: http://192.168.1.100/v1
```

### Internet Access (after port forwarding)
```
Console: http://your-domain.com
API Endpoint: http://your-domain.com/v1
```

### Using Appwrite SDKs

**Web (JavaScript/TypeScript)**
```javascript
import { Client, Databases, Account } from "appwrite";

const client = new Client()
    .setEndpoint('http://your-server-ip/v1')
    .setProject('your-project-id');

const databases = new Databases(client);
const account = new Account(client);
```

**Flutter (Dart)**
```dart
import 'package:appwrite/appwrite.dart';

Client client = Client()
    .setEndpoint('http://your-server-ip/v1')
    .setProject('your-project-id');
```

**Python**
```python
from appwrite.client import Client
from appwrite.services.databases import Databases

client = Client()
client.set_endpoint('http://your-server-ip/v1')
client.set_project('your-project-id')

databases = Databases(client)
```

---

## 🔧 Maintenance

### Daily Checks
```bash
# Quick health check
check-system

# Check Appwrite status
cd ~/appwrite && docker compose ps

# View recent logs
cd ~/appwrite && docker compose logs --tail=50
```

### Weekly Tasks
```bash
# Check system updates
sudo apt update && sudo apt list --upgradable

# Review security logs
sudo fail2ban-client status
sudo tail -100 /var/log/auth.log

# Check disk space
df -h

# Review backup status
ls -lh /path/to/backups/daily/
```

### Monthly Tasks
```bash
# Apply system updates
sudo apt update && sudo apt upgrade -y

# Test backup restoration (important!)
sudo /usr/local/bin/restore-appwrite.sh

# Clean Docker resources
docker system prune -a --volumes

# Physical maintenance
# - Clean dust from laptop vents
# - Check battery health
# - Verify cooling pad function
```

### Appwrite Updates
```bash
# Check current version
cd ~/appwrite && docker compose images

# Update to latest version
cd ~/appwrite
docker compose pull
docker compose up -d
```

---

## 🐛 Troubleshooting

### Appwrite Not Accessible

**Check if containers are running:**
```bash
cd ~/appwrite
docker compose ps
```

**Restart Appwrite:**
```bash
cd ~/appwrite
docker compose restart
```

**Check logs for errors:**
```bash
cd ~/appwrite
docker compose logs -f appwrite
```

### High Memory Usage

**Check container memory:**
```bash
docker stats
```

**Reduce memory if needed:**
Edit `~/appwrite/docker-compose.yml` and lower `mem_limit` values, then:
```bash
cd ~/appwrite
docker compose up -d
```

### Overheating Issues

**Check temperatures:**
```bash
sensors
check-system
```

**If over 85°C:**
1. Improve physical cooling (elevate, add cooling pad)
2. Reduce CPU frequency:
   ```bash
   sudo tlp-stat --processor
   sudo nano /etc/tlp.conf
   # Set CPU_MAX_PERF_ON_AC=60
   sudo tlp start
   ```

### Database Connection Errors

**Restart MariaDB:**
```bash
docker restart appwrite-mariadb
```

**Check database logs:**
```bash
docker logs appwrite-mariadb
```

### Disk Space Full

**Check usage:**
```bash
df -h
docker system df
```

**Clean up:**
```bash
# Remove unused Docker images
docker image prune -a

# Remove old logs
sudo journalctl --vacuum-size=100M

# Clean package cache
sudo apt clean
```

### Backup Failures

**Check backup logs:**
```bash
tail -f /var/log/appwrite-backup.log
cat /path/to/backups/backup.log
```

**Common issues:**
- Backup drive not mounted: `mount | grep backup`
- No disk space: `df -h /path/to/backups`
- Permissions: `sudo chown -R $USER:$USER /path/to/backups`

### Cannot Access from Internet

**Check firewall:**
```bash
sudo ufw status
```

**Verify port forwarding:**
- Log into router
- Confirm rules are active
- Test with: https://www.canyouseeme.org

**Check if Appwrite is listening:**
```bash
sudo netstat -tulpn | grep -E '80|443'
```

---

## 💡 Best Practices

### Security

1. **Use Strong Passwords**
   - 16+ characters
   - Mix of letters, numbers, symbols
   - Unique for each service

2. **Enable SSH Key Authentication**
   ```bash
   # On your local machine
   ssh-keygen -t ed25519
   ssh-copy-id username@server-ip
   
   # On server, disable password auth
   sudo nano /etc/ssh/sshd_config
   # Set: PasswordAuthentication no
   sudo systemctl restart sshd
   ```

3. **Regular Updates**
   ```bash
   # Set up auto-updates (already configured)
   sudo dpkg-reconfigure unattended-upgrades
   ```

4. **Monitor Security Logs**
   ```bash
   # Check failed login attempts
   sudo tail -f /var/log/auth.log
   
   # Check fail2ban bans
   sudo fail2ban-client status sshd
   ```

### Performance

1. **Monitor Resource Usage**
   ```bash
   # Real-time monitoring
   htop
   glances
   
   # Docker stats
   docker stats
   ```

2. **Optimize Database**
   ```bash
   # Access MariaDB
   docker exec -it appwrite-mariadb mysql -u appwrite -pappwrite_password appwrite
   
   # Run optimization
   OPTIMIZE TABLE your_table_name;
   ```

3. **Limit Background Workers**
   - Edit `docker-compose.yml`
   - Reduce number of worker replicas if RAM is tight

### Reliability

1. **Test Backups Monthly**
   ```bash
   sudo /usr/local/bin/restore-appwrite.sh
   ```

2. **Monitor Uptime**
   ```bash
   uptime
   systemctl status docker
   ```

3. **Set Up Monitoring Alerts**
   - Consider: Uptime Robot, Healthchecks.io
   - Free tier available
   - Email/SMS alerts for downtime

### Thermal Management

1. **Keep It Cool**
   - Ambient temp <25°C
   - Elevate laptop
   - Use cooling pad
   - Clean vents quarterly

2. **Monitor Continuously**
   ```bash
   # Watch temperatures
   watch sensors
   
   # Check thermal log
   tail -f /var/log/temperature.log
   ```

3. **Set Temperature Limits**
   - Configure in `thermald`
   - Adjust TLP settings
   - Consider undervolting (advanced)

---

## 📝 Useful Commands

### Appwrite Management

```bash
# Start Appwrite
cd ~/appwrite && docker compose start

# Stop Appwrite
cd ~/appwrite && docker compose stop

# Restart Appwrite
cd ~/appwrite && docker compose restart

# View logs (all services)
cd ~/appwrite && docker compose logs -f

# View logs (specific service)
cd ~/appwrite && docker compose logs -f appwrite

# Check container status
cd ~/appwrite && docker compose ps

# Update Appwrite
cd ~/appwrite && docker compose pull && docker compose up -d
```

### System Monitoring

```bash
# Quick system check
check-system

# Detailed system monitor
glances

# Process monitor
htop

# Disk usage
df -h
du -sh /*

# Memory usage
free -h

# Temperature
sensors

# Network connections
sudo netstat -tulpn

# Docker resource usage
docker stats
```

### Backup & Restore

```bash
# Manual backup
sudo /usr/local/bin/backup-appwrite.sh

# Restore from backup
sudo /usr/local/bin/restore-appwrite.sh

# List backups
ls -lh /path/to/backups/daily/

# Check backup logs
tail -f /var/log/appwrite-backup.log
```

### Security

```bash
# Firewall status
sudo ufw status verbose

# Fail2ban status
sudo fail2ban-client status
sudo fail2ban-client status sshd

# Check banned IPs
sudo fail2ban-client get sshd banip

# Unban IP
sudo fail2ban-client set sshd unbanip 1.2.3.4

# Security log
sudo tail -f /var/log/auth.log

# Last logins
last -20
```

### Network

```bash
# Server IP address
hostname -I

# Network interfaces
ip addr show

# Open ports
sudo netstat -tulpn

# Test port forwarding
curl -I http://your-domain.com

# Update Dynamic DNS (DuckDNS)
/usr/local/bin/duckdns-update.sh
```

### Docker

```bash
# List containers
docker ps -a

# Remove stopped containers
docker container prune

# Remove unused images
docker image prune -a

# Remove unused volumes
docker volume prune

# Clean everything
docker system prune -a --volumes

# View Docker disk usage
docker system df
```

---

## 📚 Additional Resources

### Appwrite Documentation
- Official Docs: https://appwrite.io/docs
- API Reference: https://appwrite.io/docs/apis
- SDKs: https://appwrite.io/docs/sdks
- Community: https://appwrite.io/discord

### Ubuntu Server
- Ubuntu Server Guide: https://ubuntu.com/server/docs
- Security: https://ubuntu.com/security

### Docker
- Docker Docs: https://docs.docker.com
- Docker Compose: https://docs.docker.com/compose

### Networking
- Port Forwarding Guide: ~/port-forwarding-guide.txt
- Dynamic DNS: https://www.duckdns.org

### Backup & Recovery
- Backup Guide: ~/backup-restore-guide.txt
- 3-2-1 Backup Rule: https://www.backblaze.com/blog/the-3-2-1-backup-strategy/

---

## 🎓 Next Steps

1. **Secure Your Server**
   - Set up SSL certificates (Let's Encrypt or Cloudflare)
   - Configure SSH key authentication
   - Review and harden security settings

2. **Optimize Performance**
   - Monitor resource usage for a week
   - Adjust container memory limits if needed
   - Consider RAM upgrade to 8GB for better performance

3. **Build Your First App**
   - Create a simple web app using Appwrite
   - Implement authentication
   - Store data in database
   - Upload files to storage

4. **Set Up Monitoring**
   - External uptime monitoring
   - Log aggregation
   - Performance metrics

5. **Plan for Growth**
   - Document your setup
   - Test disaster recovery
   - Consider scaling options

---

## ⚠️ Important Notes

### Hardware Limitations (4GB RAM)
- **Good for**: Personal projects, learning, development, small apps (1-10 users)
- **Not suitable for**: High-traffic websites, multiple concurrent users, heavy workloads
- **Recommendation**: Upgrade to 8GB RAM for better performance

### 24/7 Operation Risks
- **Battery degradation**: Mitigated by charge limiting (60-80%)
- **Overheating**: Monitor temperatures regularly
- **Hardware wear**: Laptops aren't designed for 24/7 use
- **Power consumption**: ~20-40W ($20-50/year electricity)

### Security Considerations
- **Home IP exposure**: Consider VPN or Cloudflare Tunnel
- **No DDoS protection**: Limited to ISP protection
- **Physical security**: Server is in your home
- **Backup importance**: Critical for disaster recovery

### Network Limitations
- **Upload speed**: Home internet typically slow uploads
- **Dynamic IP**: Requires DDNS or static IP service
- **ISP restrictions**: Some ISPs block server hosting
- **Bandwidth caps**: Monitor usage with heavy file transfers

---

## 🤝 Support & Community

### Getting Help
- **Appwrite Discord**: https://appwrite.io/discord
- **GitHub Issues**: https://github.com/appwrite/appwrite/issues
- **Stack Overflow**: Tag questions with `appwrite`

### Contributing
- Report bugs and issues
- Share your setup and optimizations
- Help others in the community
- Contribute to documentation

---

## 📄 License & Credits

This guide is provided as-is for educational purposes.

**Technologies Used:**
- Ubuntu Server 24.04 LTS
- Docker & Docker Compose
- Appwrite (Open Source)
- MariaDB, Redis, Traefik

**Created:** November 2025  
**Last Updated:** November 2025

---

## ✅ Checklist

Use this checklist to track your setup progress:

- [ ] Ubuntu Server 24.04 LTS installed
- [ ] SSH access configured
- [ ] All setup scripts copied to server
- [ ] Script 01: Ubuntu server setup completed
- [ ] System rebooted
- [ ] Script 02: Appwrite installed and running
- [ ] Script 03: Security and networking configured
- [ ] Router port forwarding set up
- [ ] Script 04: Thermal management configured
- [ ] Physical cooling setup (stand, cooling pad)
- [ ] Script 05: Backup system configured
- [ ] External backup drive connected
- [ ] Initial backup completed
- [ ] Appwrite console accessed successfully
- [ ] Admin account created
- [ ] First project created
- [ ] Tested from external network
- [ ] Documentation reviewed
- [ ] Monitoring commands tested
- [ ] Ready to build apps! 🚀

---

**Congratulations!** Your Lenovo B490 is now a powerful Appwrite home server. Start building amazing applications! 🎉
