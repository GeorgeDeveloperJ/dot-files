#!/bin/sh
# scripts/stow.sh - Stows dotfiles and safely backs up existing conflicts

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common.sh"

DOTFILES_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DEFAULT_PACKAGES="cava fastfetch hyprland kitty noctalia nvim zsh"

# Ensure stow is available
check_stow() {
  if ! cmd_exists stow; then
    log_warn "GNU Stow is not installed. Attempting to install..."
    distro="$(detect_distro)"
    case "$distro" in
      arch)
        run_privileged pacman -S --needed --noconfirm stow || {
          log_error "Failed to install stow via pacman."
          return 1
        }
        ;;
      debian)
        run_privileged apt-get update -y && run_privileged apt-get install -y stow || {
          log_error "Failed to install stow via apt."
          return 1
        }
        ;;
      *)
        log_error "GNU Stow is required to link dotfiles. Please install stow first."
        return 1
        ;;
    esac
  fi
  return 0
}

TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
BACKUP_DIR="$HOME/.dotfiles_backup/$TIMESTAMP"

# Resolve and backup conflicting target files for a given package
backup_conflicts() {
  pkg="$1"
  pkg_dir="$DOTFILES_DIR/$pkg"

  if [ ! -d "$pkg_dir" ]; then
    log_warn "Package directory '$pkg' not found in $DOTFILES_DIR. Skipping."
    return 0
  fi

  # Find all files inside the package directory
  # Using POSIX find
  find "$pkg_dir" -type f | while IFS= read -r file; do
    # Extract path relative to pkg_dir
    rel_path="${file#$pkg_dir/}"
    target_path="$HOME/$rel_path"

    # Check if target exists or is a symlink (including broken symlinks)
    if [ -e "$target_path" ] || [ -L "$target_path" ]; then
      # Check if it already points to our dotfiles
      is_our_symlink=0
      if [ -L "$target_path" ]; then
        link_dest="$(readlink "$target_path" 2>/dev/null || true)"
        case "$link_dest" in
          *"$DOTFILES_DIR"*|*"$pkg"*)
            is_our_symlink=1
            ;;
        esac
      fi

      if [ "$is_our_symlink" -eq 0 ]; then
        if [ ! -d "$BACKUP_DIR" ]; then
          mkdir -p "$BACKUP_DIR"
          log_warn "Backing up pre-existing configurations to: $BACKUP_DIR"
        fi

        backup_dest="$BACKUP_DIR/$rel_path"
        mkdir -p "$(dirname "$backup_dest")"
        log_info "Backing up: $target_path -> $backup_dest"
        mv "$target_path" "$backup_dest"
      fi
    fi
  done
}

# Stow a specific package
stow_package() {
  pkg="$1"
  pkg_dir="$DOTFILES_DIR/$pkg"

  if [ ! -d "$pkg_dir" ]; then
    log_warn "Package '$pkg' does not exist in $DOTFILES_DIR."
    return 1
  fi

  log_info "Preparing package: $pkg"
  backup_conflicts "$pkg"

  log_info "Stowing package: $pkg"
  if stow -R -d "$DOTFILES_DIR" -t "$HOME" "$pkg"; then
    log_success "Successfully stowed: $pkg"
  else
    log_error "Failed to stow package: $pkg"
    return 1
  fi
}

CLI_PACKAGES="nvim zsh fastfetch"
ALL_PACKAGES="cava fastfetch hyprland kitty noctalia nvim zsh"

main() {
  check_stow || exit 1

  case "$1" in
    --cli|-c)
      packages_to_stow="$CLI_PACKAGES"
      ;;
    --desktop|-d|--all|-a)
      packages_to_stow="$ALL_PACKAGES"
      ;;
    *)
      packages_to_stow="$*"
      ;;
  esac

  if [ -z "$packages_to_stow" ]; then
    packages_to_stow="$ALL_PACKAGES"
  fi

  log_info "Dotfiles directory: $DOTFILES_DIR"
  log_info "Target directory: $HOME"

  # Ensure ~/.config exists so stow links configs into it rather than symlinking the whole .config folder
  mkdir -p "$HOME/.config"

  failed=0
  for pkg in $packages_to_stow; do
    if ! stow_package "$pkg"; then
      failed=1
    fi
  done

  if [ "$failed" -eq 0 ]; then
    log_success "All requested packages stowed successfully."
  else
    log_error "Some packages encountered errors during stowing."
    return 1
  fi
}

main "$@"
