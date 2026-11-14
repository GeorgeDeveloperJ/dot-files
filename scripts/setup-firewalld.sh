#!/usr/bin/env bash
# Setup and configure a minimal, secure firewalld instance for Arch Linux.
# Compatible with NetworkManager, Tailscale, Docker, and libvirt.

set -euo pipefail

if (( EUID == 0 )); then
    echo "Please run this script as your normal user (it will invoke sudo when needed)." >&2
    exit 1
fi

echo "==> Requesting sudo privileges..."
sudo -v

echo "==> Installing firewalld..."
sudo pacman -S --needed --noconfirm firewalld

echo "==> Enabling and starting firewalld..."
sudo systemctl enable --now firewalld

echo "==> Applying minimal, secure firewall rules..."

# 1. Tailscale: allow seamless peer-to-peer traffic and SSH across your tailnet
if ip link show tailscale0 &>/dev/null || systemctl is-active --quiet tailscaled; then
    echo " -> Adding tailscale0 interface to 'trusted' zone..."
    sudo firewall-cmd --permanent --zone=trusted --add-interface=tailscale0 || true
fi

# 2. Docker: ensure container bridge traffic is trusted
if ip link show docker0 &>/dev/null || systemctl is-active --quiet docker; then
    echo " -> Adding docker0 interface to 'trusted' zone..."
    sudo firewall-cmd --permanent --zone=trusted --add-interface=docker0 || true
fi

# 3. Public zone (default for untrusted Wi-Fi): remove SSH port
echo " -> Closing SSH on default 'public' zone..."
sudo firewall-cmd --permanent --zone=public --remove-service=ssh || true

# 4. Home zone: ensure SSH is allowed for trusted local networks
echo " -> Allowing SSH on 'home' zone..."
sudo firewall-cmd --permanent --zone=home --add-service=ssh

# Reload rules to apply
echo "==> Reloading firewalld..."
sudo firewall-cmd --reload

# Restart docker if active so it cleanly attaches its firewall chains
if systemctl is-active --quiet docker; then
    echo "==> Restarting Docker service to register firewall chains..."
    sudo systemctl restart docker
fi

echo ""
echo "=== Firewalld Setup Complete ==="
echo "Active zones status:"
sudo firewall-cmd --get-active-zones
