#!/bin/bash

set -e

RPI_IP="${1:-10.1.0.134}"
RPI_USER="nuovyciam"
RPI_HOST="$RPI_USER@$RPI_IP"

COLOR_RED='\033[0;31m'
COLOR_GREEN='\033[0;32m'
COLOR_YELLOW='\033[1;33m'
COLOR_BLUE='\033[1;34m'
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

info "Raspberry Pi OS Initial Setup Script"
info "========================================"
info "Target RPi: $RPI_HOST ($RPI_IP)"
info ""
info "This script prepares a fresh Raspberry Pi OS installation for Node.js deployment."
info ""

info "Step [1/5] Testing SSH connectivity..."
if ! ssh -o ConnectTimeout=5 "$RPI_HOST" "echo 'SSH connection successful'" > /dev/null 2>&1; then
  error "Cannot connect to $RPI_HOST via SSH. Ensure RPi is on network and SSH is enabled."
fi
success "SSH connection established"

info "Step [2/5] Updating system packages..."
ssh "$RPI_HOST" "
  sudo apt-get update
  sudo apt-get upgrade -y
" || error "Package update failed"
success "System packages updated"

info "Step [3/5] Installing required system utilities..."
ssh "$RPI_HOST" "
  sudo apt-get install -y \
    curl \
    wget \
    git \
    build-essential \
    python3-dev \
    ufw
" || error "System utilities installation failed"
success "System utilities installed"

info "Step [4/5] Configuring firewall (ufw)..."
ssh "$RPI_HOST" "
  sudo ufw default deny incoming
  sudo ufw default allow outgoing
  sudo ufw allow 22/tcp
  sudo ufw allow 3000/tcp
  sudo ufw --force enable
  sudo ufw status
" || warning "Firewall configuration incomplete (non-critical)"
success "Firewall configured"

info "Step [5/5] Enabling SSH at boot..."
ssh "$RPI_HOST" "sudo systemctl enable ssh && sudo systemctl start ssh" || error "SSH enablement failed"
success "SSH enabled and running"

echo ""
echo "=========================================="
success "RPi OS Setup Complete!"
echo "=========================================="
echo ""
echo "Next steps:"
echo "  1. Run SSH hardening: ./rpi-setup-ssh.sh $RPI_IP"
echo "  2. Deploy application: ./deploy.sh $RPI_IP"
echo ""
echo "Or run both in sequence:"
echo "  ./rpi-setup-ssh.sh $RPI_IP && ./deploy.sh $RPI_IP"
echo ""
