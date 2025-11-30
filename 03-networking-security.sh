#!/bin/bash
#
# Networking and Security Configuration Script
# Sets up firewall, fail2ban, and SSL certificates
#
# Usage: sudo bash 03-networking-security.sh

set -e

echo "=================================="
echo "Networking & Security Setup"
echo "=================================="
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo "Please run as root (use sudo)"
    exit 1
fi

# Get network interface and IP
INTERFACE=$(ip route | grep default | awk '{print $5}')
SERVER_IP=$(hostname -I | awk '{print $1}')

echo "Current Configuration:"
echo "- Network Interface: $INTERFACE"
echo "- Server IP: $SERVER_IP"
echo ""

# Configure UFW Firewall
echo "[1/5] Configuring UFW firewall..."

# Reset UFW to default
ufw --force reset

# Set default policies
ufw default deny incoming
ufw default allow outgoing

# Allow SSH (important - don't lock yourself out!)
ufw allow 22/tcp comment 'SSH'

# Allow HTTP and HTTPS
ufw allow 80/tcp comment 'HTTP'
ufw allow 443/tcp comment 'HTTPS'

# Rate limit SSH to prevent brute force
ufw limit 22/tcp

# Enable UFW
ufw --force enable

echo "Firewall rules configured:"
ufw status numbered

# Configure fail2ban
echo ""
echo "[2/5] Configuring fail2ban..."

# Create jail.local configuration
cat > /etc/fail2ban/jail.local << 'EOF'
[DEFAULT]
# Ban hosts for 1 hour (3600 seconds)
bantime = 3600

# Monitor last 10 minutes
findtime = 600

# Ban after 5 failed attempts
maxretry = 5

# Email notifications (optional)
destemail = root@localhost
sendername = Fail2Ban
action = %(action_mw)s

[sshd]
enabled = true
port = 22
logpath = /var/log/auth.log
maxretry = 3

[sshd-ddos]
enabled = true
port = 22
logpath = /var/log/auth.log
maxretry = 5

[nginx-http-auth]
enabled = true
port = http,https
logpath = /var/log/nginx/error.log

[nginx-limit-req]
enabled = true
port = http,https
logpath = /var/log/nginx/error.log

[nginx-botsearch]
enabled = true
port = http,https
logpath = /var/log/nginx/access.log
          /var/log/nginx/error.log
maxretry = 2
EOF

# Restart fail2ban
systemctl enable fail2ban
systemctl restart fail2ban

echo "Fail2ban status:"
fail2ban-client status

# Configure SSH security
echo ""
echo "[3/5] Hardening SSH configuration..."

# Backup original SSH config
cp /etc/ssh/sshd_config /etc/ssh/sshd_config.backup

# Apply security settings
cat >> /etc/ssh/sshd_config << 'EOF'

# Security hardening
PermitRootLogin no
PasswordAuthentication yes
PubkeyAuthentication yes
ChallengeResponseAuthentication no
UsePAM yes
X11Forwarding no
PrintMotd no
ClientAliveInterval 300
ClientAliveCountMax 2
MaxAuthTries 3
MaxSessions 2
EOF

# Restart SSH (current session stays active)
systemctl restart sshd

echo "SSH hardened (PermitRootLogin disabled)"

# Set up Dynamic DNS helper script
echo ""
echo "[4/5] Creating Dynamic DNS update script..."

read -p "Do you want to set up Dynamic DNS? (y/n) " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo ""
    echo "Dynamic DNS Options:"
    echo "1. DuckDNS (free, easy)"
    echo "2. No-IP (free with limitations)"
    echo "3. Manual setup later"
    echo ""
    read -p "Choose option (1-3): " DDNS_OPTION
    
    if [ "$DDNS_OPTION" = "1" ]; then
        read -p "Enter your DuckDNS domain (e.g., myserver): " DUCK_DOMAIN
        read -p "Enter your DuckDNS token: " DUCK_TOKEN
        
        # Create DuckDNS update script
        cat > /usr/local/bin/duckdns-update.sh << EOF
#!/bin/bash
echo url="https://www.duckdns.org/update?domains=$DUCK_DOMAIN&token=$DUCK_TOKEN&ip=" | curl -k -o /var/log/duckdns.log -K -
EOF
        
        chmod +x /usr/local/bin/duckdns-update.sh
        
        # Add to crontab (update every 5 minutes)
        (crontab -l 2>/dev/null; echo "*/5 * * * * /usr/local/bin/duckdns-update.sh >/dev/null 2>&1") | crontab -
        
        # Run it once
        /usr/local/bin/duckdns-update.sh
        
        echo "DuckDNS configured! Your domain: $DUCK_DOMAIN.duckdns.org"
    else
        echo "Skipping Dynamic DNS setup"
    fi
fi

# SSL Certificate information
echo ""
echo "[5/5] SSL Certificate Setup Information"
echo ""
echo "For SSL certificates, you have two options:"
echo ""
echo "Option 1: Let's Encrypt with Certbot"
echo "  - Free SSL certificates"
echo "  - Auto-renewal"
echo "  - Requires domain name"
echo ""
echo "To install Certbot:"
echo "  sudo apt install certbot"
echo "  sudo certbot certonly --standalone -d yourdomain.com"
echo ""
echo "Option 2: Cloudflare Tunnel (Recommended for home servers)"
echo "  - Free, secure tunnel to your server"
echo "  - No port forwarding needed"
echo "  - Includes SSL automatically"
echo "  - Visit: https://dash.cloudflare.com"
echo ""

# Create port forwarding guide
cat > ~/port-forwarding-guide.txt << 'EOF'
PORT FORWARDING GUIDE FOR ROUTER
================================

To access your Appwrite server from the internet, configure these
port forwarding rules on your router:

Required Ports:
--------------
External Port 80   -> Internal IP:80   (HTTP)
External Port 443  -> Internal IP:443  (HTTPS)

Optional (for SSH access):
External Port 2222 -> Internal IP:22   (SSH - custom external port for security)

Steps:
------
1. Find your router's IP address:
   - Usually 192.168.1.1 or 192.168.0.1
   - Access it in your web browser

2. Log in with admin credentials

3. Find "Port Forwarding" or "Virtual Server" section
   - Location varies by router brand

4. Add port forwarding rules:
   Service Name: Appwrite-HTTP
   External Port: 80
   Internal IP: YOUR_SERVER_IP
   Internal Port: 80
   Protocol: TCP

   Service Name: Appwrite-HTTPS
   External Port: 443
   Internal IP: YOUR_SERVER_IP
   Internal Port: 443
   Protocol: TCP

5. Save and apply settings

6. Test from external network or use: https://www.canyouseeme.org

Router-Specific Guides:
-----------------------
- TP-Link: https://www.tp-link.com/us/support/faq/1379/
- Netgear: https://kb.netgear.com/24290/
- Asus: https://www.asus.com/support/FAQ/1037906/
- Linksys: https://www.linksys.com/support-article?articleNum=136781

Security Note:
--------------
Opening ports to the internet has security risks. Consider:
- Using a VPN instead (WireGuard recommended)
- Using Cloudflare Tunnel (no ports needed)
- Keeping software updated
- Using strong passwords
- Monitoring logs regularly
EOF

echo ""
echo "=================================="
echo "Security Setup Complete!"
echo "=================================="
echo ""
echo "Current Status:"
echo "- Firewall: Active and configured"
echo "- Fail2ban: Active and monitoring"
echo "- SSH: Hardened (root login disabled)"
echo ""
echo "Important Files:"
echo "- Port forwarding guide: ~/port-forwarding-guide.txt"
echo "- SSH config backup: /etc/ssh/sshd_config.backup"
echo "- Firewall rules: sudo ufw status"
echo "- Fail2ban status: sudo fail2ban-client status"
echo ""
echo "Security Recommendations:"
echo "1. Set up SSH key authentication (disable password login)"
echo "2. Configure Dynamic DNS if using home internet"
echo "3. Set up port forwarding on your router"
echo "4. Consider using Cloudflare Tunnel for better security"
echo "5. Enable SSL certificates for HTTPS"
echo "6. Regularly check logs: sudo journalctl -xe"
echo ""
echo "Next step: Run 04-thermal-management.sh"
echo ""
