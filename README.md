# Dotfiles & Multi-Machine Fleet Setup

Modular dotfiles and interactive bootstrap system designed to keep a shared core environment across an Arch Linux workstation (`valentina`), Debian/Ubuntu headless servers and VMs (`homelab`, `sabrina`, `dev-agents`), and a Proxmox VE hypervisor (`laila-pve`) while tailoring packages and configs to each host's OS and role.

## Goals & Philosophy

- **One repository, workstation + servers:** Keep shared CLI configs (`zsh`, `git`, `tmux`, `nvim`, `ssh`, `btop`) unified on `main` alongside `valentina`'s Hyprland/Noctalia desktop environment.
- **Cross-distro bootstrap (`pacman` & `apt`):** `setup.sh` auto-detects Arch (`pacman`) vs Debian/Ubuntu/Proxmox (`apt`), skips optional packages absent from older server repos, and symlinks `batcat`/`fdfind` into `~/.local/bin` as `bat`/`fd`.
- **Safe on Proxmox & minimal servers:** `proxmox` omits LazyVim/`nvim` and skips stowing `ssh` when run as `root` on `/etc/pve` hosts so `/root/.ssh` cluster keys remain untouched.
- **Machine-local overrides stay clean:** Hyprland overrides live in `~/.config/hypr/overrides.lua` (seeded from `profiles/valentina/overrides.lua`), and host-specific shell tweaks live in `~/.zshrc.local` (sourced automatically if present).
- **Safe and repeatable:** Supports `--dry-run`, backs up conflicting files in `$HOME` to `~/.local/state/dotfiles-backups/` before stowing, and validates Hyprland and Noctalia configs on `valentina`.

## Machine Profiles

| Profile | Hosts | OS / Pkg Mgr | Role & Tailoring |
| --- | --- | --- | --- |
| `valentina` | HP ZBook 14 (Main Laptop) | Arch Linux (`pacman`) | Full Hyprland + Noctalia, dual-monitor routing (`HDMI-A-1` + `eDP-1`), `waywallen`, `gpu-screen-recorder`, Tailscale/firewalld, workstation apps, full CLI |
| `server` | `homelab`, `sabrina`, `dev-agents` (VMs & servers) | Debian 13 / Ubuntu Server (`apt`) | Headless CLI stack: `zsh`, `git`, `tmux`, `nvim` (LazyVim), `ssh`, `btop`, `fastfetch-server` (auto distro logo + server telemetry) |
| `proxmox` | `laila-pve` (Proxmox VE hypervisor) | Debian / Proxmox VE (`apt`) | Lean hypervisor-safe CLI: `zsh`, `git`, `tmux`, `btop`, `fastfetch-server` (no `nvim`/compilers, never touches `/root/.ssh`) |

## Quickstart

```sh
git clone https://github.com/GeorgeDeveloperJ/dot-files.git ~/.dotfiles
cd ~/.dotfiles

# Preview what the auto-detected profile will install and stow (no changes made)
./setup.sh --dry-run

# Launch interactive profile & module selector
./setup.sh
```

> On servers running as `root` (such as Proxmox `laila-pve`), `setup.sh` runs `apt-get` directly without `sudo` and keeps `root`'s login shell unchanged unless you explicitly confirm `chsh` interactively.

### CLI Options

- `./setup.sh` — Auto-detects OS (`pacman`/`apt`) and profile (`valentina`, `server`, `proxmox`) and opens the interactive checklist (`gum` when available, plain ANSI fallback otherwise).
- `./setup.sh --profile <valentina|server|proxmox|custom>` — Preselects a preset.
- `./setup.sh --dry-run` — Prints planned `pacman`/`apt`, AUR, `stow`, backup, symlink, and `chsh` actions without modifying anything.
- `./setup.sh --profile <name> --non-interactive` — Applies a preset without prompts.

### Daily Sync & Makefile Shortcuts

Run `make` inside `~/.dotfiles` to view all targets for the auto-detected host profile (or pass `PROFILE=<valentina|server|proxmox>`):

- `make update` (alias `make sync`) — Runs `pull` + `stow` on `server`/`proxmox`, and `pull` + `stow` + `overrides` + `check` + `reload` on `valentina`.
- `make sync-servers` — Runs `make update` over SSH across `SERVERS="homelab sabrina laila-pve dev-agents"` (skipping hosts without `~/.dotfiles`).
- `make stow` — Restows the profile's Stow packages while preserving machine-local `current.lua`, `overrides.lua`, and `user.lua`.
- `make overrides` — Syncs `profiles/valentina/overrides.lua` into `~/.config/hypr/overrides.lua` (`valentina` only; no-op on servers).
- `make noctalia-export` — Exports merged Noctalia UI config into `noctalia/.config/noctalia/settings.toml` and validates it.
- `make setup` — Runs `./setup.sh --profile <profile> --non-interactive` to also install any newly added packages.

## Modular Packages & Groups

| Module | Stow Packages | Key Software |
| --- | --- | --- |
| `shell-core` | `zsh`, `git`, `tmux` | Zsh (Oh My Zsh + Powerlevel10k + plugins), Git, zero-dependency `tmux` (`Ctrl-a`, clipboard enabled), `bat` (`batcat` symlinked as `bat` on Debian/Ubuntu), `xclip` + `xauth` on `apt` hosts |
| `neovim-dev` | `nvim` | Neovim (LazyVim), `ripgrep`, `fd` (`fdfind` symlinked as `fd` on Debian/Ubuntu), plus `yazi`/`reflector` on Arch or `unzip`/`gcc` on `apt` |
| `ssh-client` | `ssh` | OpenSSH client, `xorg-xauth` (Arch), and `~/.ssh/config` with X11 clipboard forwarding (`ForwardX11` / `ForwardX11Trusted`, not for `laila-pve`), skipped as `root` on Proxmox `/etc/pve` |
| `system-monitors` | `btop`, `fastfetch` / `fastfetch-server` | `btop`, `fastfetch` (`fastfetch-server` auto-detects distro logo and shows CPU/RAM/disk/IP on headless hosts) |
| `core-desktop` *(Arch)* | `hyprland`, `noctalia`, `uwsm`, `kitty` | Hyprland, Noctalia, UWSM, Kitty, SDDM, `wl-clipboard`, `gnome-keyring`, `trash-cli`, `hyprpicker`, `ydotool`, `bluez-utils`, `imv`, `mpv`, `zathura` |
| `audio-visuals` *(Arch)* | `cava` | `cava`, `pavucontrol`, `waywallen` (AUR) |
| `screen-recording` *(Arch)* | — | `gpu-screen-recorder`, `slurp` (recording hotkey script lives in `hyprland/.config/hypr/scripts/record.sh`) |
| `network-security` *(Arch)* | — | Runs [setup-firewalld.sh](scripts/setup-firewalld.sh) and [setup-tailscale.sh](scripts/setup-tailscale.sh) |
| `virtualization` *(Arch)* | — | `qemu-desktop`, `libvirt`, `virt-manager`, `freerdp`, enables `libvirtd` |
| `workstation-apps` *(Arch)* | — | `bitwarden`, `thunar`, `tumbler`, `thunar-archive-plugin`, `file-roller`, `onlyoffice-bin` (AUR), `antigravity` (AUR) |

## Hyprland Per-Host Overrides (`valentina`)

Shared defaults live in [variables.lua](hyprland/.config/hypr/variables.lua) and [hyprland.lua](hyprland/.config/hypr/hyprland.lua). Machine-local customization lives in `~/.config/hypr/overrides.lua` (copied from `profiles/valentina/overrides.lua` on setup):

- `enableAnimations`, `blurEnabled`, `shadowEnabled` — Toggle compositor effects.
- `enableWaywallen`, `enableBitwarden` — Toggle background startup daemons.
- `enableLaptopDisplayToggle` — Enables `SUPER+F7` / `XF86Display` `eDP-1` toggle on laptops.
- `monitors` & `workspaceMonitors` — Monitor layout and workspace pinning for `valentina`.

Additional documentation for scripts, shortcuts, firewall zones, and Tailscale helpers is in [scripts/README.md](scripts/README.md).
