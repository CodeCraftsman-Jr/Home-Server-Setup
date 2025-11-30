#!/bin/bash
#
# Thermal Management and Monitoring Setup
# Optimizes laptop cooling and monitors temperatures
#
# Usage: sudo bash 04-thermal-management.sh

set -e

echo "=================================="
echo "Thermal Management Setup"
echo "=================================="
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo "Please run as root (use sudo)"
    exit 1
fi

# Install necessary packages
echo "[1/6] Installing thermal management packages..."
apt update
apt install -y lm-sensors fancontrol tlp tlp-rdw thermald acpi

# Detect sensors
echo ""
echo "[2/6] Detecting hardware sensors..."
yes | sensors-detect

# Load kernel modules
modprobe coretemp
modprobe acpi_cpufreq

# Test sensors
echo ""
echo "Current temperatures:"
sensors

# Configure TLP for laptop battery and thermal management
echo ""
echo "[3/6] Configuring TLP (battery and thermal optimization)..."

# Backup original config
cp /etc/tlp.conf /etc/tlp.conf.backup

# Create optimized TLP configuration
cat > /etc/tlp.conf << 'EOF'
# TLP Configuration for Server Mode

# Set CPU governor to powersave (cooler) or performance (faster but hotter)
CPU_SCALING_GOVERNOR_ON_AC=powersave
CPU_SCALING_GOVERNOR_ON_BAT=powersave

# CPU Energy Performance Hints
CPU_ENERGY_PERF_POLICY_ON_AC=balance_performance
CPU_ENERGY_PERF_POLICY_ON_BAT=balance_power

# Set CPU min/max frequency (adjust based on your CPU)
# Leave empty for automatic
CPU_MIN_PERF_ON_AC=0
CPU_MAX_PERF_ON_AC=80
CPU_MIN_PERF_ON_BAT=0
CPU_MAX_PERF_ON_BAT=60

# Boost CPU frequency (1=enable, 0=disable)
CPU_BOOST_ON_AC=0
CPU_BOOST_ON_BAT=0

# Battery charge thresholds (Lenovo)
# This helps preserve battery life for 24/7 operation
START_CHARGE_THRESH_BAT0=60
STOP_CHARGE_THRESH_BAT0=80

# Battery care (keeps battery between 60-80% when plugged in)
# Prevents battery degradation from constant 100% charge
NATACPI_ENABLE=1
TPACPI_ENABLE=1
TPSMAPI_ENABLE=1

# Runtime Power Management
RUNTIME_PM_ON_AC=auto
RUNTIME_PM_ON_BAT=auto

# USB autosuspend (disable for external drives)
USB_AUTOSUSPEND=0

# Disk devices
DISK_DEVICES="sda"
DISK_APM_LEVEL_ON_AC="254"
DISK_APM_LEVEL_ON_BAT="128"

# WiFi power save
WIFI_PWR_ON_AC=off
WIFI_PWR_ON_BAT=off

# Sound power save
SOUND_POWER_SAVE_ON_AC=0
SOUND_POWER_SAVE_ON_BAT=1

# Network power management
WOL_DISABLE=Y

# PCIe Active State Power Management
PCIE_ASPM_ON_AC=default
PCIE_ASPM_ON_BAT=default
EOF

# Enable and start TLP
systemctl enable tlp
systemctl start tlp

echo "TLP configured and started"
echo "Battery charge will be limited to 60-80% to prevent degradation"

# Enable thermald for thermal management
echo ""
echo "[4/6] Configuring thermald (Intel thermal daemon)..."
systemctl enable thermald
systemctl start thermald

# Create temperature monitoring script
echo ""
echo "[5/6] Creating temperature monitoring script..."

cat > /usr/local/bin/monitor-temps.sh << 'EOF'
#!/bin/bash
#
# Temperature Monitoring Script
# Logs temperatures and sends alerts if too hot

LOG_FILE="/var/log/temperature.log"
ALERT_TEMP=80  # Alert if CPU exceeds 80°C
MAX_TEMP=90    # Critical temperature

# Get CPU temperature
CPU_TEMP=$(sensors | grep 'Core 0' | awk '{print $3}' | sed 's/+//;s/°C//' | cut -d'.' -f1)

# Log temperature
echo "$(date '+%Y-%m-%d %H:%M:%S') - CPU: ${CPU_TEMP}°C" >> $LOG_FILE

# Check if temperature is critical
if [ "$CPU_TEMP" -gt "$MAX_TEMP" ]; then
    echo "CRITICAL: CPU temperature ${CPU_TEMP}°C exceeds ${MAX_TEMP}°C!" | tee -a $LOG_FILE
    # Could send email or notification here
    logger -t thermal-monitor "CRITICAL: CPU temperature ${CPU_TEMP}°C"
elif [ "$CPU_TEMP" -gt "$ALERT_TEMP" ]; then
    echo "WARNING: CPU temperature ${CPU_TEMP}°C exceeds ${ALERT_TEMP}°C" | tee -a $LOG_FILE
    logger -t thermal-monitor "WARNING: CPU temperature ${CPU_TEMP}°C"
fi

# Keep only last 1000 lines of log
tail -n 1000 $LOG_FILE > $LOG_FILE.tmp && mv $LOG_FILE.tmp $LOG_FILE
EOF

chmod +x /usr/local/bin/monitor-temps.sh

# Create systemd service for continuous monitoring
cat > /etc/systemd/system/thermal-monitor.service << 'EOF'
[Unit]
Description=Temperature Monitoring Service
After=multi-user.target

[Service]
Type=simple
ExecStart=/bin/bash -c 'while true; do /usr/local/bin/monitor-temps.sh; sleep 300; done'
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

# Enable monitoring service
systemctl daemon-reload
systemctl enable thermal-monitor
systemctl start thermal-monitor

echo "Temperature monitoring enabled (checks every 5 minutes)"

# Create manual monitoring command
echo ""
echo "[6/6] Creating monitoring commands..."

cat > /usr/local/bin/check-system << 'EOF'
#!/bin/bash
#
# Quick system health check

echo "======================================"
echo "System Health Check"
echo "======================================"
echo ""

echo "CPU Temperatures:"
sensors | grep -E 'Core|temp1'
echo ""

echo "CPU Usage:"
top -bn1 | grep "Cpu(s)" | awk '{print "CPU: " $2 "% user, " $4 "% system, " $8 "% idle"}'
echo ""

echo "Memory Usage:"
free -h | awk 'NR==2{printf "RAM: %s / %s (%.2f%% used)\n", $3, $2, $3*100/$2}'
free -h | awk 'NR==3{printf "Swap: %s / %s\n", $3, $2}'
echo ""

echo "Disk Usage:"
df -h / | awk 'NR==2{printf "Root: %s / %s (%s used)\n", $3, $2, $5}'
echo ""

echo "Docker Containers:"
if command -v docker &> /dev/null; then
    docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Size}}" 2>/dev/null || echo "Docker not running"
else
    echo "Docker not installed"
fi
echo ""

echo "System Load:"
uptime
echo ""

echo "Temperature Log (last 10 entries):"
tail -n 10 /var/log/temperature.log 2>/dev/null || echo "No temperature logs yet"
echo ""
EOF

chmod +x /usr/local/bin/check-system

# Create cooling tips file
cat > ~/cooling-tips.txt << 'EOF'
LAPTOP COOLING TIPS FOR 24/7 SERVER OPERATION
==============================================

Physical Setup:
--------------
1. Elevate the laptop (use a laptop stand or books)
   - Allows airflow underneath
   - Reduces heat buildup

2. Use a laptop cooling pad
   - Active cooling with fans ($15-30)
   - Passive cooling pads also help

3. Keep vents clear
   - Don't cover ventilation holes
   - Maintain 2-3 inches clearance around laptop

4. Clean regularly
   - Dust accumulates in fans/heatsinks
   - Clean every 3-6 months with compressed air
   - Consider professional cleaning annually

5. Remove or limit battery charging
   - Keeps battery between 60-80% (already configured)
   - Or remove battery entirely if possible
   - Lithium batteries degrade at 100% charge + heat

6. Ambient temperature
   - Keep room cool (< 25°C / 77°F)
   - Avoid direct sunlight
   - Use AC in summer if possible

Software Optimizations (Already Applied):
-----------------------------------------
- TLP: Battery and thermal management
- Thermald: Intel thermal daemon
- CPU governor: Set to powersave
- CPU boost: Disabled
- Temperature monitoring: Active

Monitoring Commands:
-------------------
check-system              # Quick health check
sensors                   # Current temperatures
tlp-stat                  # TLP status and settings
docker stats              # Container resource usage
htop                      # Interactive process viewer
glances                   # System monitoring dashboard

Temperature Thresholds:
----------------------
< 60°C  : Excellent (idle/light load)
60-70°C : Good (normal operation)
70-80°C : Acceptable (under load)
80-85°C : Warning (reduce load/improve cooling)
> 85°C  : Concerning (thermal throttling begins)
> 95°C  : Critical (emergency shutdown risk)

Warning Signs:
-------------
- Constant fan noise (high speed)
- Frequent thermal throttling
- System slowdowns under normal load
- Hot keyboard/chassis
- Unexpected shutdowns

If Overheating Persists:
------------------------
1. Reduce Docker container limits further
2. Disable CPU boost completely
3. Apply new thermal paste to CPU
4. Limit active services
5. Consider external cooling solutions
6. Use server during cooler hours

Logs to Check:
-------------
Temperature log: tail -f /var/log/temperature.log
System log: journalctl -f
Thermal events: journalctl -u thermald -f
TLP status: tlp-stat --processor
EOF

echo ""
echo "=================================="
echo "Thermal Management Setup Complete!"
echo "=================================="
echo ""
echo "Current Status:"
sensors | head -15
echo ""
echo "Services:"
echo "- TLP: $(systemctl is-active tlp)"
echo "- Thermald: $(systemctl is-active thermald)"
echo "- Thermal Monitor: $(systemctl is-active thermal-monitor)"
echo ""
echo "Battery Charging:"
echo "- Configured to maintain 60-80% when plugged in"
echo "- Helps prevent battery degradation"
echo ""
echo "Useful Commands:"
echo "- check-system          # Quick health check"
echo "- sensors               # View temperatures"
echo "- tlp-stat              # TLP status"
echo "- glances               # System monitor (exit with 'q')"
echo ""
echo "Files Created:"
echo "- ~/cooling-tips.txt           # Cooling optimization guide"
echo "- /var/log/temperature.log     # Temperature log"
echo ""
echo "Recommendations:"
echo "1. Elevate laptop for better airflow"
echo "2. Use cooling pad if available"
echo "3. Clean dust from vents regularly"
echo "4. Monitor temps with: check-system"
echo "5. Keep ambient temperature below 25°C"
echo ""
echo "Next step: Run 05-backup-setup.sh"
echo ""
