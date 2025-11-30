# Quick Start Guide - Appwrite Home Server

## 🚀 Fast Setup (30 minutes)

### 1. Install Ubuntu Server (10 min)
```
1. Download Ubuntu Server 24.04 LTS
2. Create bootable USB with Rufus/Etcher
3. Boot from USB and install
4. Enable OpenSSH during installation
5. Reboot and note your server IP
```

### 2. Run Setup Scripts (15 min)
```bash
# Copy scripts to server
scp *.sh username@server-ip:~/

# SSH into server
ssh username@server-ip

# Make scripts executable
chmod +x *.sh

# Run setup (in order)
sudo bash 01-ubuntu-server-setup.sh
sudo reboot

# After reboot
ssh username@server-ip
bash 02-appwrite-install.sh
sudo bash 03-networking-security.sh
sudo bash 04-thermal-management.sh
sudo bash 05-backup-setup.sh
```

### 3. Access Appwrite (5 min)
```
1. Open browser: http://your-server-ip
2. Create admin account
3. Create your first project
4. Start building! 🎉
```

---

## 📋 Files Overview

| File | Purpose | Run As | Duration |
|------|---------|--------|----------|
| `01-ubuntu-server-setup.sh` | Install Docker, swap, basics | `sudo` | 5 min |
| `02-appwrite-install.sh` | Install Appwrite (optimized for 4GB RAM) | user | 5-10 min |
| `03-networking-security.sh` | Configure firewall, fail2ban, SSH | `sudo` | 2 min |
| `04-thermal-management.sh` | Setup cooling, battery, monitoring | `sudo` | 2 min |
| `05-backup-setup.sh` | Automated daily backups | `sudo` | 3 min |
| `README.md` | Complete documentation | - | - |

---

## 💡 Key Commands

```bash
# Check system health
check-system

# Appwrite status
cd ~/appwrite && docker compose ps

# View logs
cd ~/appwrite && docker compose logs -f

# Restart Appwrite
cd ~/appwrite && docker compose restart

# Manual backup
sudo /usr/local/bin/backup-appwrite.sh

# Monitor temperatures
sensors
```

---

## ⚠️ Important Notes

- **4GB RAM Limitation**: Suitable for personal projects, 1-10 users
- **Upgrade to 8GB**: Recommended for better performance ($20-40)
- **Cooling**: Elevate laptop, use cooling pad
- **Backups**: Test monthly with restore script
- **Security**: Set up port forwarding on router

---

## 🆘 Quick Troubleshooting

**Appwrite not starting?**
```bash
cd ~/appwrite && docker compose restart
docker ps  # Check container status
docker logs appwrite  # Check logs
```

**Out of memory?**
```bash
free -h  # Check RAM/swap
docker stats  # Check container usage
```

**Overheating?**
```bash
sensors  # Check temperature
check-system  # Full health check
```

---

## 📚 Full Documentation

See `README.md` for complete guide including:
- Detailed installation steps
- Configuration options
- Maintenance procedures
- Troubleshooting guide
- Best practices
- Security hardening

---

## 🎯 What You Get

✅ **Authentication** - OAuth, email/password, magic links  
✅ **Database** - NoSQL with queries and relationships  
✅ **Storage** - File uploads with transformations  
✅ **Functions** - Serverless in 30+ languages  
✅ **Realtime** - WebSocket subscriptions  
✅ **Messaging** - Email, SMS, push notifications  
✅ **Web Hosting** - Deploy static sites and SPAs  
✅ **APIs** - REST and GraphQL ready  

---

## 🔗 Resources

- **Appwrite Docs**: https://appwrite.io/docs
- **Discord Community**: https://appwrite.io/discord
- **API Reference**: https://appwrite.io/docs/apis
- **GitHub**: https://github.com/appwrite/appwrite

---

**Ready to build amazing apps!** 🚀
