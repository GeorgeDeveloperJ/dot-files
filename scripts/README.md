# Hyprland + Noctalia

Hyprland and UWSM use the `hyprland` and `uwsm` Stow packages. Noctalia v5 uses
`noctalia/.config/noctalia/settings.toml`; UI changes can also be stored by
Noctalia in its state directory. Export those changes back into the repo with:

```sh
noctalia config export merged > ~/.dotfiles/noctalia/.config/noctalia/settings.toml
```

Link the desktop config via [setup.sh](../setup.sh) or manually while preserving machine-local files:

```sh
cd ~/.dotfiles
stow --ignore='(current\.lua|overrides\.lua|user\.lua)$' --target="$HOME" hyprland uwsm noctalia
```

To remove Niri, Caelestia, and the Plasma desktop, run as your normal user:

```sh
bash ~/.dotfiles/scripts/migrate-to-noctalia.sh
```

This script previews and validates the removal, asks for sudo, saves config and
package-list backups under `~/.local/state/dotfiles-backups/`, changes SDDM's
Caelestia theme to Breeze, selects Hyprland with UWSM as the saved session, and
removes the named desktop packages. Pacman checks dependencies; shared KDE
libraries and other applications remain installed. The current desktop is not
stopped. Save your work and log out when ready, then select **Hyprland (uwsm)**.

Desktop shortcuts:

- Super+D: launcher; Super+Shift+D: communication workspace
- Super+Return: terminal; Super+Shift+1–0: move window to workspace
- Super+N: control center; Ctrl+Alt+Delete: session menu
- Super+L: lock; Super+V: clipboard; Super+Period: emoji search
- Print: screenshot; Super+Shift+S: annotate; Super+Shift+Alt+S: region
- Ctrl+Alt+R: toggle recording; Super+Alt+R: recording with desktop audio
- Super+Shift+Alt+R: toggle region recording
- Ctrl+Super+Alt+R: reload Noctalia config

Recordings go to the XDG Videos directory under `Recordings`. Press a recording
shortcut again to stop. Errors are logged to `$XDG_RUNTIME_DIR/dotfiles-record/log`.

Pre-migration dotfiles and the original uncommitted diff were preserved in
`~/.local/state/dotfiles-backups/pre-noctalia/`. Historical Caelestia configuration
in the repo is retained for reference and is no longer loaded by Hyprland.

# Firewall Setup (firewalld)

A minimal, secure firewall setup designed for laptops with NetworkManager, Tailscale, Docker, and SSH:

```sh
bash ~/.dotfiles/scripts/setup-firewalld.sh
```

- **Default (`public`)**: Denies incoming SSH and unsolicited incoming traffic on untrusted Wi-Fi.
- **Trusted**: Automatically places `tailscale0` (encrypted mesh SSH) and `docker0` in the trusted zone.
- **Home**: Permits SSH for local connections when assigned to the `home` zone:
  ```sh
  nmcli connection modify "<Home-WiFi-SSID>" connection.zone home
  ```

# Tailscale & SSH Setup

Tailscale client helpers and OpenSSH configurations are managed through dotfiles:

```sh
# Setup/verify Tailscale system service and route acceptance
bash ~/.dotfiles/scripts/setup-tailscale.sh

# Link SSH config to ~/.ssh/config via Stow
stow --target="$HOME" ssh
```

- **SSH Hosts**: Pre-configured for `homelab`, `laila`, `sabrina`, and `laila-rdp` (RDP tunnel).
- **Shell shortcuts (`ts`)**:
  - `tss`: View peers and connection status (`tailscale status`)
  - `ts-exit`: Route traffic through home exit node (`tailscale set --exit-node=homelab`)
  - `ts-noexit`: Turn off exit node
  - `ts-drop` / `ts-get`: Peer-to-peer file transfer (`taildrop`)


