#!/bin/sh
# scripts/packages.sh - Installs system packages for Arch and Debian

# Resolve script directory and source common helpers
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common.sh"

install_arch_packages() {
  log_info "Detected Arch Linux ecosystem."

  # Base packages in official Arch repositories
  ARCH_PKGS="stow git curl zsh kitty fastfetch cava thunar neovim bat"

  log_info "Installing core official packages via pacman..."
  # shellcheck disable=SC2086
  run_privileged pacman -S --needed --noconfirm $ARCH_PKGS || {
    log_error "Failed to install some official Arch packages."
    return 1
  }
  log_success "Core pacman packages installed."

  # Check for AUR helpers
  AUR_HELPER=""
  if cmd_exists yay; then
    AUR_HELPER="yay"
  elif cmd_exists paru; then
    AUR_HELPER="paru"
  fi

  if [ -n "$AUR_HELPER" ]; then
    log_info "Found AUR helper: $AUR_HELPER"
    # Optional/ricing packages from AUR often used with this setup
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

  return 0
}

install_debian_packages() {
  log_info "Detected Debian / Ubuntu ecosystem."
  log_info "Updating apt package index..."
  run_privileged apt-get update -y || {
    log_error "apt-get update failed."
    return 1
  }

  # List of primary packages for Debian/Ubuntu
  DEB_PKGS="stow git curl zsh kitty thunar neovim"

  log_info "Installing core packages: $DEB_PKGS"
  # shellcheck disable=SC2086
  run_privileged apt-get install -y $DEB_PKGS || {
    log_error "Failed to install some core Debian packages."
    return 1
  }

  # Optional packages that may have differing names or availability
  for optional_pkg in bat fastfetch cava; do
    if run_privileged apt-get install -y "$optional_pkg" >/dev/null 2>&1; then
      log_success "Installed $optional_pkg."
    else
      log_warn "Package '$optional_pkg' was not found or failed in apt repositories. Skipping."
    fi
  done

  # On Debian/Ubuntu bat is often installed as batcat
  if cmd_exists batcat && ! cmd_exists bat; then
    log_info "Symlinking batcat to ~/.local/bin/bat for compatibility with .zshrc..."
    mkdir -p "$HOME/.local/bin"
    ln -sf "$(command -v batcat)" "$HOME/.local/bin/bat"
  fi

  log_warn "Note: Hyprland Lua, Noctalia, and Waywallen are Wayland/Arch specific and require manual build on Debian."
  return 0
}

main() {
  distro="$(detect_distro)"
  case "$distro" in
    arch)
      install_arch_packages
      ;;
    debian)
      install_debian_packages
      ;;
    *)
      log_error "Unsupported or undetected distribution. Only Arch and Debian are supported in this script."
      return 1
      ;;
  esac
}

main "$@"
