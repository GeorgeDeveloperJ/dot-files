# Hyprland + Noctalia

Hyprland and UWSM use the `hyprland` and `uwsm` Stow packages. Noctalia v5 uses
`noctalia/.config/noctalia/settings.toml`; UI changes can also be stored by
Noctalia in its state directory. Export those changes back into the repo with
`make noctalia-export` (or manually):

```sh
noctalia config export merged > ~/.dotfiles/noctalia/.config/noctalia/settings.toml
```

Link and sync the desktop config via `make update`, [setup.sh](../setup.sh), or manually while preserving machine-local files:

```sh
cd ~/.dotfiles
stow --ignore='(current\.lua|overrides\.lua|user\.lua)$' --target="$HOME" hyprland uwsm noctalia
```

Desktop shortcuts:

- Super+D: launcher; Super+Grave: dropdown scratchpad terminal
- Super+Return: terminal; Super+Shift+Return: Neovim; Super+Shift+1–0: move window to workspace
- Super+C: Claude Desktop (focus or launch); Super+Alt+C: new chat; Ctrl+Super+C: new Code session
- Super+H/J/K/L & arrows: focus window (+Shift to move)
- Super+R: Obsidian notes scratchpad; Super+Y: toggle bar; Super+N: control center
- Super+I: Noctalia settings; Super+M: floating Cava strip; Ctrl+Shift+Escape: system monitor (`btm`)
- Super+Escape: lock (+Shift sleep, +Alt restore lock); Ctrl+Alt+Delete: session menu
- Super+Shift+Q: force kill window; Super+V: clipboard; Super+Period: emoji search
- Print: screenshot; Super+Shift+S: annotate; Super+Shift+Alt+S: region
- Ctrl+Alt+R: toggle recording; Super+Alt+R: recording with desktop audio
- Super+Shift+Alt+R: toggle region recording
- Ctrl+Super+Alt+R: reload Noctalia config

Recordings go to the XDG Videos directory under `Recordings`. Press a recording
shortcut again to stop. Errors are logged to `$XDG_RUNTIME_DIR/dotfiles-record/log`.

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

- **SSH Hosts**: Pre-configured for `homelab`, `sabrina`, `dev-agents` (`george_santana`), and `laila-pve` / `laila` (`root`).
- **Shell shortcuts (`ts`)**:
  - `tss`: View peers and connection status (`tailscale status`)
  - `ts-exit`: Route traffic through home exit node (`tailscale set --exit-node=homelab`)
  - `ts-noexit`: Turn off exit node
  - `ts-drop` / `ts-get`: Peer-to-peer file transfer (`taildrop`)


