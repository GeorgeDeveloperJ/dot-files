#!/bin/sh
# scripts/packages.sh - Installs system packages for Arch and Debian (CLI or Desktop)

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common.sh"

install_arch_packages() {
  mode="${1:-desktop}"
  log_info "Detected Arch Linux ecosystem (mode: $mode)."

  # Core CLI packages
  CLI_PKGS="stow git curl zsh neovim bat fastfetch"
  GUI_PKGS="kitty thunar cava"

  if [ "$mode" = "cli" ]; then
    PACKAGES="$CLI_PKGS"
  else
    PACKAGES="$CLI_PKGS $GUI_PKGS"
  fi

  log_info "Installing official packages via pacman: $PACKAGES"
  # shellcheck disable=SC2086
  run_privileged pacman -S --needed --noconfirm $PACKAGES || {
    log_error "Failed to install some official Arch packages."
    return 1
  }
  log_success "Pacman packages installed."

  if [ "$mode" != "cli" ]; then
    AUR_HELPER=""
    if cmd_exists yay; then
      AUR_HELPER="yay"
    elif cmd_exists paru; then
      AUR_HELPER="paru"
    fi

    if [ -n "$AUR_HELPER" ]; then
      log_info "Found AUR helper: $AUR_HELPER"
      AUR_PKGS="waywallen noctalia"
      log_info "Checking AUR packages: $AUR_PKGS"
      for pkg in $AUR_PKGS; do
        if ! "$AUR_HELPER" -Qi "$pkg" >/dev/null 2>&1; then
          log_info "Attempting to install $pkg from AUR..."
          "$AUR_HELPER" -S --needed --noconfirm "$pkg" || log_warn "Could not install $pkg from AUR. You can install it manually."
        else
          log_info "AUR package $pkg is already installed."
        fi
      done
    else
      log_warn "No AUR helper (yay or paru) detected. Skipping AUR packages (waywallen, noctalia)."
    fi
  else
    log_info "CLI mode: skipping GUI and AUR packages."
  fi

  return 0
}

install_debian_packages() {
  mode="${1:-desktop}"
  log_info "Detected Debian / Ubuntu ecosystem (mode: $mode)."
  log_info "Updating apt package index..."
  run_privileged apt-get update -y || {
    log_error "apt-get update failed."
    return 1
  }

  CLI_PKGS="stow git curl zsh neovim"
  GUI_PKGS="kitty thunar"

  if [ "$mode" = "cli" ]; then
    DEB_PKGS="$CLI_PKGS"
  else
    DEB_PKGS="$CLI_PKGS $GUI_PKGS"
  fi

  log_info "Installing core packages: $DEB_PKGS"
  # shellcheck disable=SC2086
  run_privileged apt-get install -y $DEB_PKGS || {
    log_error "Failed to install some core Debian packages."
    return 1
  }

  OPTIONAL="bat fastfetch"
  if [ "$mode" != "cli" ]; then
    OPTIONAL="$OPTIONAL cava"
  fi

  for optional_pkg in $OPTIONAL; do
    if run_privileged apt-get install -y "$optional_pkg" >/dev/null 2>&1; then
      log_success "Installed $optional_pkg."
    else
      log_warn "Package '$optional_pkg' was not found or failed in apt repositories. Skipping."
    fi
  done

  if cmd_exists batcat && ! cmd_exists bat; then
    log_info "Symlinking batcat to ~/.local/bin/bat for compatibility with .zshrc..."
    mkdir -p "$HOME/.local/bin"
    ln -sf "$(command -v batcat)" "$HOME/.local/bin/bat"
  fi

  if [ "$mode" != "cli" ]; then
    log_warn "Note: Hyprland Lua, Noctalia, and Waywallen are Wayland/Arch specific and require manual build on Debian."
  fi
  return 0
}

main() {
  mode="desktop"
  for arg in "$@"; do
    case "$arg" in
      --cli|-c)
        mode="cli"
        ;;
      --desktop|-d)
        mode="desktop"
        ;;
    esac
  done

  distro="$(detect_distro)"
  case "$distro" in
    arch)
      install_arch_packages "$mode"
      ;;
    debian)
      install_debian_packages "$mode"
      ;;
    *)
      log_error "Unsupported or undetected distribution. Only Arch and Debian are supported in this script."
      return 1
      ;;
  esac
}

main "$@"
