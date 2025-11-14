# Raspberry Pi OS Deployment Guide

Complete guide for deploying the Node.js Starter application to a fresh Raspberry Pi OS installation.

## Table of Contents

- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Detailed Setup Process](#detailed-setup-process)
- [Troubleshooting](#troubleshooting)
- [Management](#management)
- [Security Considerations](#security-considerations)

## Prerequisites

### On Your Local Machine

- SSH client (built-in on macOS/Linux, use PuTTY or WSL on Windows)
- Bash shell
- Network connectivity to your Raspberry Pi

### On Your Raspberry Pi

- Raspberry Pi OS (Bookworm or Bullseye recommended)
- Default username: `pi`, password: `raspberry` (or your configured password)
- Static IP address or DHCP reservation configured
- SSH enabled on the Raspberry Pi
- Connected to the same network as your local machine

### Initial RPi OS Setup (First Time Only)

1. Flash Raspberry Pi OS using [Raspberry Pi Imager](https://www.raspberrypi.com/software/)
2. Enable SSH during setup (Advanced Options > SSH)
3. Set static IP or configure DHCP reservation on your router
4. Boot the Raspberry Pi and note its IP address

## Quick Start

Run these three commands in order:

```bash
# 1. Prepare the RPi OS environment (updates, dependencies)
./setup-rpi-os.sh 10.1.0.134

# 2. Harden SSH and set up key-based authentication
./rpi-setup-ssh.sh 10.1.0.134

# 3. Deploy the application
./deploy.sh 10.1.0.134
```

Replace `10.1.0.134` with your Raspberry Pi's IP address.

**Expected Duration:** 15-20 minutes

## Detailed Setup Process

### Step 1: Initial RPi OS Configuration

```bash
./setup-rpi-os.sh [RPI_IP]
```

**What it does:**

- Updates all system packages
- Installs required utilities (curl, git, build-essential)
- Configures firewall (ufw) with sensible defaults
- Enables SSH service
- Opens ports 22 (SSH) and 3000 (default app port)

**Output:**

```
[INFO] Raspberry Pi OS Initial Setup Script
[INFO] ========================================
[INFO] Target RPi: pi@10.1.0.134 (10.1.0.134)
[OK] SSH connection established
[OK] System packages updated
[OK] System utilities installed
[OK] Firewall configured
[OK] SSH enabled and running
```

### Step 2: SSH Security Hardening

```bash
./rpi-setup-ssh.sh [RPI_IP]
```

**What it does:**

- Generates SSH key pair (if not exists)
- Installs your public key on the RPi
- Disables password authentication
- Disables root login
- Limits authentication attempts
- Installs fail2ban for brute-force protection

**Output:**

```
[INFO] RPi SSH Security Hardening Script
[OK] SSH connection established
[OK] SSH key pair generated at ~/.ssh/rpi_key
[OK] Public key installed
[OK] SSH hardened
[OK] fail2ban installed and enabled
[OK] SSH configuration validated
```

**Important:** Save the SSH key file location. You'll need it for future connections.

### Step 3: Application Deployment

```bash
./deploy.sh [RPI_IP]
```

**What it does:**

- Validates local project files
- Checks/installs Node.js and npm on the RPi
- Creates deployment directories with proper permissions
- Transfers project files (index.js, package.json, .env)
- Installs npm dependencies
- Creates systemd service for automatic startup
- Starts the application as a background service

**Output:**

```
[INFO] Node Starter Deployment Script
[OK] Local files verified
[OK] SSH connection established
[OK] Node.js already installed: v18.17.0
[OK] npm verified: 9.6.7
[OK] Deployment directory ready
[OK] Project files transferred
[OK] Dependencies installed
[OK] Systemd service created
[OK] Service is running
========================================
[OK] Deployment Complete!
```

## Troubleshooting

### SSH Connection Fails

**Problem:** "Cannot connect to $RPI_HOST via SSH"

**Solutions:**

1. Verify the IP address is correct:
   ```bash
   ping 10.1.0.134
   ```

2. Verify SSH is enabled on the RPi:
   ```bash
   ssh pi@10.1.0.134 "echo 'SSH works'"
   # May prompt for password (default: raspberry)
   ```

3. Check SSH is listening on port 22:
   ```bash
   nmap -p 22 10.1.0.134
   ```

4. If RPi is not on network, connect via HDMI and:
   - Open terminal
   - Run `hostname -I` to find IP address

### Node.js Installation Fails

**Problem:** Script fails at "Installing Node.js LTS"

**Solution:** Connect directly and install manually:

```bash
ssh pi@10.1.0.134
sudo apt-get update
curl -fsSL https://deb.nodesource.com/setup_lts.x | sudo -E bash -
sudo apt-get install -y nodejs
node --version
```

### Service Won't Start

**Problem:** "Service failed to start" after deployment

**Solutions:**

1. Check service status and logs:
   ```bash
   ssh -i ~/.ssh/rpi_key pi@10.1.0.134
   sudo systemctl status node-starter
   sudo journalctl -u node-starter -n 50
   ```

2. Verify .env file was transferred:
   ```bash
   ssh -i ~/.ssh/rpi_key pi@10.1.0.134
   cat /opt/node-app/.env
   ```

3. Check directory permissions:
   ```bash
   ssh -i ~/.ssh/rpi_key pi@10.1.0.134
   ls -la /opt/node-app/
   ```

4. Verify Node.js path:
   ```bash
   ssh -i ~/.ssh/rpi_key pi@10.1.0.134
   which node
   ```

### Dependencies Installation Fails

**Problem:** npm install fails with permission errors

**Solutions:**

1. Check directory ownership:
   ```bash
   ssh -i ~/.ssh/rpi_key pi@10.1.0.134
   ls -la /opt/node-app/
   # Should show: pi pi (not root root)
   ```

2. If owned by root, fix permissions:
   ```bash
   ssh -i ~/.ssh/rpi_key pi@10.1.0.134
   sudo chown -R pi:pi /opt/node-app
   ```

3. Try npm install manually:
   ```bash
   ssh -i ~/.ssh/rpi_key pi@10.1.0.134
   cd /opt/node-app
   npm install --production
   ```

## Management

### View Application Logs

```bash
# Real-time logs
ssh -i ~/.ssh/rpi_key pi@10.1.0.134 'sudo tail -f /var/log/node-starter/app.log'

# Error logs
ssh -i ~/.ssh/rpi_key pi@10.1.0.134 'sudo tail -f /var/log/node-starter/error.log'

# Recent systemd logs
ssh -i ~/.ssh/rpi_key pi@10.1.0.134 'sudo journalctl -u node-starter -n 50'

# Follow systemd logs
ssh -i ~/.ssh/rpi_key pi@10.1.0.134 'sudo journalctl -u node-starter -f'
```

### Start/Stop/Restart Service

```bash
# Stop the service
ssh -i ~/.ssh/rpi_key pi@10.1.0.134 'sudo systemctl stop node-starter'

# Start the service
ssh -i ~/.ssh/rpi_key pi@10.1.0.134 'sudo systemctl start node-starter'

# Restart the service
ssh -i ~/.ssh/rpi_key pi@10.1.0.134 'sudo systemctl restart node-starter'

# Check status
ssh -i ~/.ssh/rpi_key pi@10.1.0.134 'sudo systemctl status node-starter'
```

### Update the Application

1. Make changes locally
2. Run deployment script again:
   ```bash
   ./deploy.sh 10.1.0.134
   ```

The script will:
- Stop the old service
- Transfer new files
- Reinstall dependencies
- Restart the service

### Reboot the Raspberry Pi

```bash
ssh -i ~/.ssh/rpi_key pi@10.1.0.134 'sudo reboot'
```

The application will automatically start after reboot (systemd service is enabled).

### Check System Resources

```bash
ssh -i ~/.ssh/rpi_key pi@10.1.0.134 'free -h'  # Memory
ssh -i ~/.ssh/rpi_key pi@10.1.0.134 'df -h'    # Disk space
ssh -i ~/.ssh/rpi_key pi@10.1.0.134 'top -bn1' # CPU usage
```

## Security Considerations

### SSH Key Management

- **Private Key Location:** `~/.ssh/rpi_key` (keep this secret!)
- **File Permissions:** Should be `600` (readable only by owner)
- **Backup:** Store a secure backup of your private key in case of loss

```bash
# Check permissions
ls -la ~/.ssh/rpi_key

# Backup (store securely outside this directory)
cp ~/.ssh/rpi_key ~/backups/rpi_key.backup
chmod 600 ~/backups/rpi_key.backup
```

### Network Security

- The deployment enables UFW firewall with restrictive defaults
- Only ports 22 (SSH) and 3000 (app) are open
- Modify firewall rules if your app uses different ports:

```bash
ssh -i ~/.ssh/rpi_key pi@10.1.0.134
sudo ufw allow 8080/tcp  # Example: open port 8080
sudo ufw status
```

### Environment Variables

- `.env` file is transferred to the RPi and kept in `/opt/node-app/.env`
- File permissions are restricted to prevent unauthorized access
- Variables are loaded by systemd service from this file

```bash
# View environment variables loaded by service
ssh -i ~/.ssh/rpi_key pi@10.1.0.134
cat /opt/node-app/.env
```

### Fail2Ban Protection

fail2ban is automatically installed and protects against brute-force attacks:

```bash
# Check fail2ban status
ssh -i ~/.ssh/rpi_key pi@10.1.0.134 'sudo fail2ban-client status'

# View banned IPs
ssh -i ~/.ssh/rpi_key pi@10.1.0.134 'sudo fail2ban-client status sshd'
```

### Remote Access (Port Forwarding)

To access your app from outside your local network:

1. **Router Port Forwarding:**
   - Access your router's admin panel
   - Forward external port (e.g., 8080) to `10.1.0.134:3000`

2. **Dynamic DNS (for changing home IP):**
   - Use Cloudflare, DuckDNS, or similar
   - Install ddclient on RPi or use router's built-in support
   - Check your provider's documentation

3. **SSH Access from Outside Network:**
   - If you forwarded port 2222 to 22 on your router:
     ```bash
     ssh -i ~/.ssh/rpi_key -p 2222 pi@your-dynamic-domain.com
     ```

## Configuration Variables

### deploy.sh

```bash
RPI_IP="10.1.0.134"        # Change to your RPi's IP
RPI_USER="nuovyciam"              # Default RPi OS user
DEPLOY_DIR="/opt/node-app" # Application installation directory
APP_NAME="node-starter"    # Systemd service name
```

### setup-rpi-os.sh

```bash
# Automatically installs and enables:
# - curl, wget, git
# - build-essential
# - python3-dev
# - ufw firewall
```

### rpi-setup-ssh.sh

```bash
SSH_KEY_FILE="$HOME/.ssh/rpi_key" # Where to store SSH key
SSH_PORT="22"                      # Default SSH port
```

## Support and Next Steps

### Logs for Debugging

If something goes wrong, collect these logs:

```bash
ssh -i ~/.ssh/rpi_key pi@10.1.0.134 <<'EOF'
echo "=== System Info ==="
uname -a
node --version
npm --version

echo ""
echo "=== Deployment Directory ==="
ls -la /opt/node-app/

echo ""
echo "=== Service Status ==="
systemctl status node-starter

echo ""
echo "=== Recent Logs ==="
journalctl -u node-starter -n 20

echo ""
echo "=== Free Space ==="
df -h
EOF
```

### Further Customization

To modify the systemd service configuration:

```bash
ssh -i ~/.ssh/rpi_key pi@10.1.0.134
sudo nano /etc/systemd/system/node-starter.service
# Make changes, save (Ctrl+X, Y, Enter)
sudo systemctl daemon-reload
sudo systemctl restart node-starter
```

To open different ports:

```bash
ssh -i ~/.ssh/rpi_key pi@10.1.0.134
sudo ufw allow 8080/tcp
sudo ufw status
```

