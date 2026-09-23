#!/bin/sh
# scripts/zsh.sh - Sets up Oh My Zsh, Powerlevel10k, and required plugins

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/common.sh"

setup_oh_my_zsh() {
  if [ -d "$HOME/.oh-my-zsh" ]; then
    log_info "Oh My Zsh is already installed at $HOME/.oh-my-zsh."
  else
    if ! cmd_exists curl && ! cmd_exists wget; then
      log_error "curl or wget is required to install Oh My Zsh."
      return 1
    fi

    log_info "Installing Oh My Zsh unattended..."
    if cmd_exists curl; then
      RUNZSH=no CHSH=no KEEP_ZSHRC=yes \
        sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended || {
        log_error "Failed to install Oh My Zsh."
        return 1
      }
    else
      RUNZSH=no CHSH=no KEEP_ZSHRC=yes \
        sh -c "$(wget -O- https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended || {
        log_error "Failed to install Oh My Zsh."
        return 1
      }
    fi
    log_success "Oh My Zsh installed successfully."
  fi
}

clone_or_update_repo() {
  repo_url="$1"
  dest_dir="$2"
  name="$3"

  if [ -d "$dest_dir" ]; then
    log_info "$name is already installed at: $dest_dir"
  else
    log_info "Cloning $name..."
    if git clone --depth=1 "$repo_url" "$dest_dir"; then
      log_success "Cloned $name successfully."
    else
      log_error "Failed to clone $name from $repo_url."
      return 1
    fi
  fi
}

setup_plugins_and_theme() {
  ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"

  # Powerlevel10k theme
  clone_or_update_repo \
    "https://github.com/romkatv/powerlevel10k.git" \
    "$ZSH_CUSTOM/themes/powerlevel10k" \
    "Powerlevel10k Theme"

  # Custom plugins referenced in .zshrc
  clone_or_update_repo \
    "https://github.com/zsh-users/zsh-autosuggestions" \
    "$ZSH_CUSTOM/plugins/zsh-autosuggestions" \
    "zsh-autosuggestions"

  clone_or_update_repo \
    "https://github.com/zsh-users/zsh-syntax-highlighting.git" \
    "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting" \
    "zsh-syntax-highlighting"

  clone_or_update_repo \
    "https://github.com/MichaelAquilina/zsh-you-should-use.git" \
    "$ZSH_CUSTOM/plugins/you-should-use" \
    "you-should-use"
}

set_default_shell() {
  if ! cmd_exists zsh; then
    log_warn "zsh binary not found in PATH. Skipping default shell change."
    return 0
  fi

  zsh_path="$(command -v zsh)"
  current_shell="${SHELL:-}"

  case "$current_shell" in
    *zsh)
      log_info "Zsh is already the default shell ($current_shell)."
      return 0
      ;;
  esac

  log_info "Current shell is $current_shell. Changing default shell to $zsh_path..."
  if [ -t 0 ]; then
    printf "Do you want to change your default shell to %s? [y/N]: " "$zsh_path"
    read -r response
    case "$response" in
      [yY]|[yY][eE][sS])
        chsh -s "$zsh_path" || log_warn "Could not change default shell automatically. You can run 'chsh -s $zsh_path' manually."
        ;;
      *)
        log_info "Skipping default shell change."
        ;;
    esac
  else
    log_info "Non-interactive session. To set Zsh as your default shell, run: chsh -s $zsh_path"
  fi
}

main() {
  if ! cmd_exists git; then
    log_error "git is required for Zsh setup."
    return 1
  fi

  setup_oh_my_zsh || return 1
  setup_plugins_and_theme || return 1
  set_default_shell

  log_success "Zsh environment and plugins setup complete."
}

main "$@"
