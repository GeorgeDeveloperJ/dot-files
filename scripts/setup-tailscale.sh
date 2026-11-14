#!/usr/bin/env bash
# Setup and configure Tailscale on Arch Linux.
# Integrates with systemd, NetworkManager, and firewalld.

set -euo pipefail

if (( EUID == 0 )); then
    echo "Please run this script as your normal user (it will invoke sudo when needed)." >&2
    exit 1
fi

echo "==> Requesting sudo privileges..."
sudo -v

echo "==> Ensuring tailscale is installed..."
sudo pacman -S --needed --noconfirm tailscale

echo "==> Enabling and starting tailscaled service..."
sudo systemctl enable --now tailscaled

# If tailscaled was updated while running, restart it to match client version
sudo systemctl restart tailscaled

# Check if already authenticated or needs login
if tailscale status &>/dev/null; then
    echo "==> Tailscale is active. Ensuring --accept-routes is enabled..."
    sudo tailscale set --accept-routes=true
else
    echo "==> Authenticating Tailscale..."
    sudo tailscale up --accept-routes
fi

# Ensure firewalld trusts tailscale0 if firewalld is active
if systemctl is-active --quiet firewalld; then
    echo "==> Ensuring tailscale0 interface is trusted in firewalld..."
    sudo firewall-cmd --permanent --zone=trusted --add-interface=tailscale0 || true
    sudo firewall-cmd --reload
fi

echo ""
echo "=== Tailscale Status ==="
tailscale status
