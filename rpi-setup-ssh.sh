#!/bin/bash

set -e

RPI_IP="${1:-10.1.0.134}"
RPI_USER="nuovyciam"
RPI_HOST="$RPI_USER@$RPI_IP"
SSH_PORT="22"
SSH_KEY_FILE="$HOME/.ssh/rpi_key"

COLOR_RED='\033[0;31m'
COLOR_GREEN='\033[0;32m'
COLOR_YELLOW='\033[1;33m'
COLOR_BLUE='\033[1,34m'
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

info "RPi SSH Security Hardening Script"
info "========================================"
info "Target RPi: $RPI_HOST ($RPI_IP)"
info "SSH Key: $SSH_KEY_FILE"
info ""

info "Step [1/6] Testing initial SSH connectivity..."
if ! ssh -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new "$RPI_HOST" "echo 'Initial connection successful'" > /dev/null 2>&1; then
  error "Cannot connect to $RPI_HOST via SSH. Check network and ensure password auth is available."
fi
success "SSH connection established"

info "Step [2/6] Generating SSH key pair (if not exists)..."
if [ -f "$SSH_KEY_FILE" ]; then
  warning "SSH key already exists at $SSH_KEY_FILE"
else
  mkdir -p "$HOME/.ssh"
  ssh-keygen -t ed25519 -f "$SSH_KEY_FILE" -N "" -C "rpi-deployment-$(date +%s)" || error "Failed to generate SSH key"
  chmod 600 "$SSH_KEY_FILE"
  chmod 644 "$SSH_KEY_FILE.pub"
  success "SSH key pair generated at $SSH_KEY_FILE"
fi

info "Step [3/6] Installing public key on RPi..."
cat "$SSH_KEY_FILE.pub" | ssh -o StrictHostKeyChecking=accept-new "$RPI_HOST" "
  mkdir -p ~/.ssh
  cat >> ~/.ssh/authorized_keys
  chmod 600 ~/.ssh/authorized_keys
  chmod 700 ~/.ssh
" || error "Failed to install public key"
success "Public key installed"

info "Step [4/6] Hardening SSH configuration..."
ssh -i "$SSH_KEY_FILE" "$RPI_HOST" "
  sudo cp /etc/ssh/sshd_config /etc/ssh/sshd_config.backup.$(date +%s)

  sudo sed -i '/^#.*PasswordAuthentication/!b; s/.*/#PasswordAuthentication no/' /etc/ssh/sshd_config
  sudo sed -i '/^PasswordAuthentication/s/yes/no/' /etc/ssh/sshd_config

  if ! grep -q '^PubkeyAuthentication' /etc/ssh/sshd_config; then
    echo 'PubkeyAuthentication yes' | sudo tee -a /etc/ssh/sshd_config > /dev/null
  else
    sudo sed -i '/^PubkeyAuthentication/s/no/yes/' /etc/ssh/sshd_config
  fi

  if ! grep -q '^PermitRootLogin' /etc/ssh/sshd_config; then
    echo 'PermitRootLogin no' | sudo tee -a /etc/ssh/sshd_config > /dev/null
  else
    sudo sed -i '/^PermitRootLogin/s/yes/no/' /etc/ssh/sshd_config
  fi

  if ! grep -q '^X11Forwarding' /etc/ssh/sshd_config; then
    echo 'X11Forwarding no' | sudo tee -a /etc/ssh/sshd_config > /dev/null
  else
    sudo sed -i '/^X11Forwarding/s/yes/no/' /etc/ssh/sshd_config
  fi

  if ! grep -q '^MaxAuthTries' /etc/ssh/sshd_config; then
    echo 'MaxAuthTries 3' | sudo tee -a /etc/ssh/sshd_config > /dev/null
  else
    sudo sed -i '/^MaxAuthTries/s/[0-9]*/3/' /etc/ssh/sshd_config
  fi

  sudo systemctl restart ssh
" || error "SSH hardening failed"
success "SSH hardened (key-only, no password, no root login)"

info "Step [5/6] Installing fail2ban for brute-force protection..."
ssh -i "$SSH_KEY_FILE" "$RPI_HOST" "
  sudo apt-get update && sudo apt-get install -y fail2ban
  sudo systemctl enable fail2ban
  sudo systemctl start fail2ban
" || error "fail2ban installation failed"
success "fail2ban installed and enabled"

info "Step [6/6] Verifying SSH configuration..."
ssh -i "$SSH_KEY_FILE" "$RPI_HOST" "sudo sshd -t" || error "SSH configuration validation failed"
success "SSH configuration validated"

echo ""
echo "=========================================="
success "SSH Security Setup Complete!"
echo "=========================================="
echo ""
echo "SSH Key Information:"
echo "  Private Key: $SSH_KEY_FILE"
echo "  Public Key:  $SSH_KEY_FILE.pub"
echo ""
echo "Connection Info:"
echo "  Local Network: ssh -i $SSH_KEY_FILE $RPI_HOST"
echo "  Port Forwarding: ssh -i $SSH_KEY_FILE -p <forwarded-port> pi@<your-domain>"
echo ""
echo "Useful commands:"
echo "  View SSH logs: ssh -i $SSH_KEY_FILE $RPI_HOST 'sudo journalctl -u ssh -n 50'"
echo "  Check fail2ban: ssh -i $SSH_KEY_FILE $RPI_HOST 'sudo fail2ban-client status'"
echo "  SSH config: ssh -i $SSH_KEY_FILE $RPI_HOST 'cat /etc/ssh/sshd_config'"
echo ""
echo "Next: Deploy your application with ./deploy.sh $RPI_IP"
echo ""
