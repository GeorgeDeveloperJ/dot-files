# Dotfiles & Multi-Machine Arch Setup

Modular Arch Linux dotfiles and interactive bootstrap system designed to keep a shared core environment across `valentina`, `laila`, and `sabrina` while tailoring visual effects, daemons, and packages to each system's hardware and role.

## Goals & Philosophy

- **One repository, multiple hardware tiers:** Keep shared configs (`hyprland`, `noctalia`, `uwsm`, `kitty`, `zsh`, `nvim`, `git`, `ssh`) unified on `main` instead of diverging per-machine branches.
- **Interactive setup, not blind cloning:** Choose a machine preset (or toggle individual modules via `gum`) so low-power hardware gets a fast, minimal desktop while primary machines get the full suite.
- **Machine-local overrides stay clean:** Hardware-specific Hyprland settings (monitors, animations, blur, startup daemons) live in `~/.config/hypr/overrides.lua` (seeded from `profiles/<host>/overrides.lua` and ignored by Git/Stow), so `git pull` never clobbers local monitor layouts.
- **Safe and repeatable:** Supports `--dry-run`, backs up conflicting files in `$HOME` to `~/.local/state/dotfiles-backups/` before stowing, and validates Hyprland and Noctalia configs afterward.

## Machine Profiles

| Profile | Machine | Specs | Role & Tailoring |
| --- | --- | --- | --- |
| `valentina` | HP ZBook 14 (Main Laptop) | Intel i5-1135G7, 16 GB RAM, Iris Xe | Full Hyprland + Noctalia, dual-monitor routing (`HDMI-A-1` + `eDP-1`), `waywallen`, `gpu-screen-recorder`, Tailscale/firewalld, workstation apps |
| `laila` | Dell OptiPlex (Secondary) | Intel i5-8400, 24 GB RAM, UHD 630 | Full desktop FX + `waywallen`, QEMU/KVM + `libvirt` + `virt-manager` + FreeRDP for Windows VM (`laila-rdp`), Tailscale/firewalld |
| `sabrina` | Old ASUS (Lite) | AMD A6-9225 (2C), 12 GB RAM, Radeon R4 | Lightweight Hyprland + Noctalia (`enableAnimations = false`, `blurEnabled = false`, `shadowEnabled = false`, no `waywallen` or screen recording), core shell/monitors only |

## Quickstart

```sh
git clone git@github.com:GeorgeDeveloperJ/dot-files.git ~/.dotfiles
cd ~/.dotfiles

# Preview what a profile will install and stow (no changes made)
./setup.sh --profile valentina --dry-run

# Launch interactive profile & module selector
./setup.sh
```

### CLI Options

- `./setup.sh` — Auto-detects host (`valentina`, `laila`, `sabrina`) and opens the interactive `gum` checklist.
- `./setup.sh --profile <valentina|laila|sabrina|custom>` — Preselects a preset.
- `./setup.sh --dry-run` — Prints planned `pacman`, AUR, `stow`, backup, and system actions without modifying anything.
- `./setup.sh --profile <name> --non-interactive` — Applies a preset without prompts.

### Daily Sync & Makefile Shortcuts

Run `make` inside `~/.dotfiles` to view all targets for the auto-detected host profile (or pass `PROFILE=<valentina|laila|sabrina>`):

- `make update` (alias `make sync`) — Runs `pull`, `stow`, `overrides`, `check`, and `reload` in one step.
- `make stow` — Restows the profile's packages while preserving machine-local `current.lua`, `overrides.lua`, and `user.lua`.
- `make overrides` — Syncs `profiles/<profile>/overrides.lua` into `~/.config/hypr/overrides.lua` (backing up any local changes first).
- `make noctalia-export` — Exports merged Noctalia UI config into `noctalia/.config/noctalia/settings.toml` and validates it.
- `make setup` — Runs `./setup.sh --profile <profile> --non-interactive` to also install any newly added packages.

## Modular Packages & Groups

| Module | Stow Packages | Key Software |
| --- | --- | --- |
| `core-desktop` | `hyprland`, `noctalia`, `uwsm`, `kitty` | Hyprland, Noctalia, UWSM, Kitty, SDDM, `wl-clipboard`, `gnome-keyring`, `trash-cli`, `hyprpicker`, `ydotool`, `bluez-utils`, `imv`, `mpv`, `zathura`, `zathura-pdf-mupdf` |
| `shell-dev` | `zsh`, `nvim`, `git`, `ssh` | Zsh (Oh My Zsh + Powerlevel10k + plugins), Neovim (LazyVim), OpenSSH, `bat`, `yazi`, `tmux`, `pacman-contrib`, `reflector` |
| `system-monitors` | `btop`, `fastfetch` | `btop`, `fastfetch` |
| `audio-visuals` | `cava` | `cava`, `pavucontrol`, `waywallen` (AUR) |
| `screen-recording` | — | `gpu-screen-recorder`, `slurp` (recording hotkey script lives in `hyprland/.config/hypr/scripts/record.sh`) |
| `network-security` | — | Runs [setup-firewalld.sh](scripts/setup-firewalld.sh) and [setup-tailscale.sh](scripts/setup-tailscale.sh) |
| `virtualization` | — | `qemu-desktop`, `libvirt`, `virt-manager`, `freerdp`, enables `libvirtd` |
| `workstation-apps` | — | `bitwarden`, `thunar`, `tumbler`, `thunar-archive-plugin`, `file-roller`, `onlyoffice-bin` (AUR), `antigravity` (AUR) |

## Hyprland Per-Host Overrides

Shared defaults live in [variables.lua](hyprland/.config/hypr/variables.lua) and [hyprland.lua](hyprland/.config/hypr/hyprland.lua). Per-machine customization lives in `~/.config/hypr/overrides.lua` (copied from `profiles/<host>/overrides.lua` on setup):

- `enableAnimations`, `blurEnabled`, `shadowEnabled` — Toggle compositor effects (disabled on `sabrina`).
- `enableWaywallen`, `enableBitwarden` — Toggle background startup daemons.
- `enableLaptopDisplayToggle` — Enables `SUPER+F7` / `XF86Display` `eDP-1` toggle on laptops.
- `monitors` & `workspaceMonitors` — Optional monitor layout and workspace pinning (used by `valentina`; omitted on `laila`/`sabrina` to use the generic preferred/auto fallback).

Additional documentation for scripts, shortcuts, firewall zones, and Tailscale helpers is in [scripts/README.md](scripts/README.md).
