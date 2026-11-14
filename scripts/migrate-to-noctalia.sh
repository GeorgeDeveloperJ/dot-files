#!/usr/bin/env bash
# Run as your normal user. Only package and login-manager changes use sudo.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
repo=$PWD
if (( EUID == 0 )); then
    echo 'Run this script as your normal user, without sudo.' >&2
    exit 1
fi
for package in hyprland noctalia sddm breeze polkit-gnome; do
    pacman -Q "$package" >/dev/null
done
Hyprland --verify-config -c "$repo/hyprland/.config/hypr/hyprland.lua"
noctalia config validate "$repo/noctalia/.config/noctalia/settings.toml"
packages=(
    niri caelestia-shell caelestia-cli caelestia-sddm-minimalistv2-git caelestia-firefox-theme
    plasma-meta plasma-desktop plasma-workspace kdeplasma-addons plasma-browser-integration
    plasma-login-manager plasma-nm plasma-pa plasma-vault plasma-welcome plasma-integration
    powerdevil xdg-desktop-portal-kde plasma-disks plasma-firewall plasma-keyboard
    plasma-systemmonitor plasma-thunderbolt bluedevil discover drkonqi flatpak-kcm
    kactivitymanagerd kde-cli-tools kde-gtk-config kinfocenter kmenuedit knighttime krdp
    kscreen kscreenlocker ksshaskpass ksystemstats kup kwin kwrited milou polkit-kde-agent
    print-manager spectacle systemsettings union
)
installed=()
for package in "${packages[@]}"; do
    if pacman -Q "$package" &>/dev/null; then installed+=("$package"); fi
done
if ((${#installed[@]})); then
    echo 'Packages selected for removal:'
    pacman -R --print "${installed[@]}"
fi
# Check links before changing any system files.
stow --ignore='current\.lua$' --simulate --verbose --target="$HOME" hyprland uwsm noctalia
sudo -v
backup="$HOME/.local/state/dotfiles-backups/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$backup"
for directory in hypr uwsm noctalia niri caelestia; do
    if [[ -d "$HOME/.config/$directory" ]]; then
        cp -aL "$HOME/.config/$directory" "$backup/$directory"
    fi
done
pacman -Q > "$backup/packages.txt"
pacman -Qqe > "$backup/explicit-packages.txt"
for path in /etc/sddm.conf /etc/sddm.conf.d /var/lib/sddm/state.conf; do
    if sudo test -e "$path"; then
        sudo cp -a --parents "$path" "$backup/"
    fi
done
stow --ignore='current\.lua$' --verbose --target="$HOME" hyprland uwsm noctalia
# Change existing Caelestia theme references, including in the main config,
# which takes precedence over drop-ins. Breeze is retained for SDDM.
sudo python3 - <<'PY'
from pathlib import Path
import re
paths = [Path('/etc/sddm.conf'), *Path('/etc/sddm.conf.d').glob('*.conf')]
for path in paths:
    if path.is_file():
        text = path.read_text()
        updated = re.sub(r'(?m)^(\s*Current\s*=\s*)caelestia\s*$', r'\1breeze', text)
        if updated != text:
            path.write_text(updated)
state = Path('/var/lib/sddm/state.conf')
if state.exists():
    text = state.read_text()
    text = re.sub(r'(?m)^Session=.*$', 'Session=/usr/share/wayland-sessions/hyprland-uwsm.desktop', text)
    state.write_text(text)
PY
if ((${#installed[@]})); then
    # No dependency cascade or blanket orphan cleanup: preserve other apps.
    sudo pacman -R --noconfirm "${installed[@]}"
fi
# The Caelestia package removes its own SDDM drop-in during uninstall.
# Write our independent theme selection after that package hook has run.
sudo install -d -m 755 /etc/sddm.conf.d
printf '[Theme]\nCurrent=breeze\n' | sudo tee /etc/sddm.conf.d/90-dotfiles-theme.conf >/dev/null
printf '\nBackup: %s\n' "$backup"
printf '%s\n' 'Migration complete. Save your work, log out, and select Hyprland (uwsm) in SDDM.'
printf '%s\n' 'Your running session has not been stopped.'
