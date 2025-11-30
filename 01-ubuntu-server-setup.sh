#!/bin/bash
#
# Ubuntu Server 24.04 LTS Initial Setup Script
# For Lenovo B490 with 4GB RAM and 240GB SSD
#
# Run this script after installing Ubuntu Server 24.04 LTS
# Usage: sudo bash 01-ubuntu-server-setup.sh

set -e  # Exit on error

echo "=================================="
echo "Ubuntu Server Setup for Appwrite"
echo "=================================="
echo ""

# Update system
echo "[1/8] Updating system packages..."
apt update && apt upgrade -y

# Install essential packages
echo "[2/8] Installing essential packages..."
apt install -y \
    curl \
    wget \
    git \
    vim \
    htop \
    net-tools \
    ufw \
    fail2ban \
    unattended-upgrades \
    ca-certificates \
    gnupg \
    lsb-release \
    software-properties-common

# Configure automatic security updates
echo "[3/8] Configuring automatic security updates..."
cat > /etc/apt/apt.conf.d/50unattended-upgrades << 'EOF'
Unattended-Upgrade::Allowed-Origins {
    "${distro_id}:${distro_codename}-security";
};
Unattended-Upgrade::AutoFixInterruptedDpkg "true";
Unattended-Upgrade::MinimalSteps "true";
Unattended-Upgrade::Remove-Unused-Kernel-Packages "true";
Unattended-Upgrade::Remove-Unused-Dependencies "true";
Unattended-Upgrade::Automatic-Reboot "false";
EOF

systemctl enable unattended-upgrades
systemctl start unattended-upgrades

# Create swap file (8GB for 4GB RAM system)
echo "[4/8] Creating 8GB swap file..."
if [ ! -f /swapfile ]; then
    fallocate -l 8G /swapfile
    chmod 600 /swapfile
    mkswap /swapfile
    swapon /swapfile
    echo '/swapfile none swap sw 0 0' >> /etc/fstab
    echo "Swap file created successfully"
else
    echo "Swap file already exists"
fi

# Optimize swap usage for server
echo "vm.swappiness=10" >> /etc/sysctl.conf
echo "vm.vfs_cache_pressure=50" >> /etc/sysctl.conf
sysctl -p

# Install Docker
echo "[5/8] Installing Docker..."
# Remove old Docker versions if any
apt remove -y docker docker-engine docker.io containerd runc 2>/dev/null || true

# Add Docker's official GPG key
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
chmod a+r /etc/apt/keyrings/docker.gpg

# Add Docker repository
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
  $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null

# Install Docker Engine
apt update
apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Start and enable Docker
systemctl enable docker
systemctl start docker

# Add current user to docker group (run commands without sudo)
if [ -n "$SUDO_USER" ]; then
    usermod -aG docker $SUDO_USER
    echo "Added $SUDO_USER to docker group. Please log out and back in for this to take effect."
fi

# Configure Docker for low memory environment
echo "[6/8] Configuring Docker for 4GB RAM system..."
mkdir -p /etc/docker
cat > /etc/docker/daemon.json << 'EOF'
{
    "log-driver": "json-file",
    "log-opts": {
        "max-size": "10m",
        "max-file": "3"
    },
    "storage-driver": "overlay2",
    "default-ulimits": {
        "nofile": {
            "Name": "nofile",
            "Hard": 64000,
            "Soft": 64000
        }
    }
}
EOF

systemctl restart docker

# Configure lid close behavior (laptop as server)
echo "[7/8] Configuring laptop lid behavior..."
sed -i 's/#HandleLidSwitch=suspend/HandleLidSwitch=ignore/' /etc/systemd/logind.conf
sed -i 's/#HandleLidSwitchDocked=ignore/HandleLidSwitchDocked=ignore/' /etc/systemd/logind.conf
systemctl restart systemd-logind

# Install monitoring tools
echo "[8/8] Installing monitoring tools..."
apt install -y lm-sensors glances

# Detect sensors
yes | sensors-detect

echo ""
echo "=================================="
echo "Setup Complete!"
echo "=================================="
echo ""
echo "Next steps:"
echo "1. Reboot your system: sudo reboot"
echo "2. After reboot, check Docker: docker --version"
echo "3. Run the Appwrite installation script: 02-appwrite-install.sh"
echo ""
echo "System Info:"
echo "- RAM: $(free -h | awk '/^Mem:/ {print $2}')"
echo "- Swap: $(free -h | awk '/^Swap:/ {print $2}')"
echo "- Docker: $(docker --version)"
echo ""
