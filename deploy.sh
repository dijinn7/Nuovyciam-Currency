#!/bin/bash

set -e

RPI_IP="${1:-10.1.0.134}"
RPI_USER="pi"
RPI_HOST="$RPI_USER@$RPI_IP"
DEPLOY_DIR="/opt/node-app"
APP_NAME="node-starter"
LOG_DIR="/var/log/node-starter"

COLOR_RED='\033[0;31m'
COLOR_GREEN='\033[0;32m'
COLOR_YELLOW='\033[1;33m'
COLOR_NC='\033[0m'

error() {
  echo -e "${COLOR_RED}[ERROR]${COLOR_NC} $1" >&2
  exit 1
}

success() {
  echo -e "${COLOR_GREEN}[OK]${COLOR_NC} $1"
}

warning() {
  echo -e "${COLOR_YELLOW}[WARN]${COLOR_NC} $1"
}

update() {
  echo -e "${COLOR_BLUE}[UPDATE]${COLOR_BLUE} $1"
}

info() {
  echo "[INFO] $1"
}

info "Node Starter Deployment Script"
info "========================================"
info "Target RPi: $RPI_HOST ($RPI_IP)"
info "Deploy Directory: $DEPLOY_DIR"
info ""

info "Step [0/8] Validating local environment..."
[ -f "index.js" ] || error "index.js not found in current directory"
[ -f "package.json" ] || error "package.json not found in current directory"
[ -f ".env" ] || error ".env file not found. Please create .env with required variables"
success "Local files verified"

info "Step [1/8] Testing SSH connectivity..."
if ! ssh -o ConnectTimeout=5 "$RPI_HOST" "echo 'SSH connection successful'" > /dev/null 2>&1; then
  error "Cannot connect to $RPI_HOST via SSH. Check IP address, network connectivity, and SSH keys."
fi
success "SSH connection established"

info "Step [2/8] Checking and installing Node.js (if needed)..."
NODE_CHECK=$(ssh "$RPI_HOST" "command -v node > /dev/null 2>&1 && node --version || echo 'NOT_INSTALLED'")
if [ "$NODE_CHECK" = "NOT_INSTALLED" ]; then
  info "  Installing Node.js LTS..."
  ssh "$RPI_HOST" "curl -fsSL https://deb.nodesource.com/setup_lts.x | sudo -E bash - && sudo apt-get install -y nodejs" || error "Node.js installation failed"
  success "Node.js installed"
else
  success "Node.js already installed: $NODE_CHECK"
fi

info "Step [3/8] Verifying npm..."
NPM_VERSION=$(ssh "$RPI_HOST" "npm --version")
success "npm verified: $NPM_VERSION"

info "Step [4/8] Creating deployment directory with proper permissions..."
ssh "$RPI_HOST" "
  sudo mkdir -p $DEPLOY_DIR || true
  sudo chown $RPI_USER:$RPI_USER $DEPLOY_DIR
  chmod 755 $DEPLOY_DIR
  sudo mkdir -p $LOG_DIR
  sudo chown $RPI_USER:$RPI_USER $LOG_DIR
  chmod 755 $LOG_DIR
" || error "Failed to create/configure deployment directory"
success "Deployment directory ready"

info "Step [5/8] Transferring project files..."
scp -q index.js package.json .env "$RPI_HOST:$DEPLOY_DIR/" 2>/dev/null || error "Failed to transfer core files"
if [ -f "package-lock.json" ]; then
  scp -q package-lock.json "$RPI_HOST:$DEPLOY_DIR/" 2>/dev/null || warning "package-lock.json transfer failed (non-critical)"
fi
success "Project files transferred"

info "Step [6/8] Installing npm dependencies..."
ssh "$RPI_HOST" "cd $DEPLOY_DIR && npm install --production" || error "npm install failed"
success "Dependencies installed"

info "Step [7/8] Creating systemd service..."
ssh "$RPI_HOST" "sudo tee /etc/systemd/system/$APP_NAME.service > /dev/null" << 'SERVICE_EOF'
[Unit]
Description=Node.js Starter Application
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=pi
WorkingDirectory=/opt/node-app
EnvironmentFile=/opt/node-app/.env
ExecStart=/usr/bin/node /opt/node-app/index.js
Restart=on-failure
RestartSec=10
StandardOutput=append:/var/log/node-starter/app.log
StandardError=append:/var/log/node-starter/error.log
SyslogIdentifier=node-starter

[Install]
WantedBy=multi-user.target
SERVICE_EOF
success "Systemd service created"

info "Step [8/8] Enabling and starting service..."
ssh "$RPI_HOST" "sudo systemctl daemon-reload && sudo systemctl enable $APP_NAME" || error "Failed to enable service"
ssh "$RPI_HOST" "sudo systemctl start $APP_NAME" || error "Failed to start service"

sleep 2

info "Verifying service status..."
if ssh "$RPI_HOST" "sudo systemctl is-active --quiet $APP_NAME"; then
  success "Service is running"
else
  warning "Service may not have started properly. Checking logs..."
  ssh "$RPI_HOST" "sudo journalctl -u $APP_NAME -n 20 --no-pager" || true
  error "Service failed to start. Review logs above."
fi

echo ""
echo "=========================================="
success "Deployment Complete!"
echo "=========================================="
echo ""
echo "Service Details:"
echo "  Name: $APP_NAME"
echo "  Location: $DEPLOY_DIR"
echo "  Logs: /var/log/node-starter/app.log"
echo "  Error Log: /var/log/node-starter/error.log"
echo "  Status: $(ssh "$RPI_HOST" "sudo systemctl status $APP_NAME --no-pager | head -3" | tail -1)"
echo ""
echo "Useful commands:"
echo "  View logs:  ssh $RPI_HOST 'sudo tail -f /var/log/node-starter/app.log'"
echo "  Stop service: ssh $RPI_HOST 'sudo systemctl stop $APP_NAME'"
echo "  Restart service: ssh $RPI_HOST 'sudo systemctl restart $APP_NAME'"
echo "  Redeploy: Run this script again"
echo ""
