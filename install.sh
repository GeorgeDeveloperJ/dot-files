#!/bin/sh
# install.sh - Main entry point for dotfiles installation and bootstrap

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/scripts/common.sh"

show_help() {
  cat << EOF
Usage: $(basename "$0") [OPTIONS] [PACKAGES...]

Modular POSIX installer for dotfiles ricing and system bootstrap.

Options:
  -c, --cli        CLI-only setup (Neovim, Zsh, Fastfetch, CLI tools - Termux/Server)
  -d, --desktop    Full desktop setup (Hyprland, Kitty, Ricing apps, CLI)
  -a, --all        Alias for --desktop
  -p, --packages   Install system packages only (add --cli or --desktop)
  -s, --stow       Stow dotfiles into \$HOME (add --cli, --desktop, or package names)
  -z, --zsh        Setup Oh My Zsh, Powerlevel10k theme, and custom plugins
  -h, --help       Show this help message and exit

Examples:
  ./install.sh --cli            # CLI-only bootstrap (ideal for Termux/headless)
  ./install.sh --desktop        # Full GUI desktop ricing bootstrap
  ./install.sh --packages --cli # Only install CLI packages
  ./install.sh --stow --cli     # Only stow CLI dotfiles (nvim, zsh, fastfetch)
  ./install.sh --stow zsh nvim  # Stow only zsh and nvim configs
  ./install.sh --zsh            # Setup Oh My Zsh and plugins
EOF
}

run_packages() {
  log_info "==> Step: Installing System Packages..."
  "$SCRIPT_DIR/scripts/packages.sh" "$@"
}

run_stow() {
  log_info "==> Step: Stowing Configurations..."
  "$SCRIPT_DIR/scripts/stow.sh" "$@"
}

run_zsh() {
  log_info "==> Step: Setting up Zsh & Plugins..."
  "$SCRIPT_DIR/scripts/zsh.sh"
}

run_cli() {
  log_info "Starting CLI-only dotfiles bootstrap (Termux / Server)..."
  run_packages --cli
  run_stow --cli
  run_zsh
  log_success "CLI tools, configs, and Zsh environment setup complete!"
}

run_desktop() {
  log_info "Starting full desktop dotfiles bootstrap..."
  run_packages --desktop
  run_stow --desktop
  run_zsh
  log_success "Desktop ricing installation completed successfully!"
}

interactive_menu() {
  printf "\n"
  printf '%b\n' "${C_BLUE}${C_BOLD}========================================${C_RESET}"
  printf '%b\n' "${C_BLUE}${C_BOLD}      Dotfiles Installer & Ricing       ${C_RESET}"
  printf '%b\n' "${C_BLUE}${C_BOLD}========================================${C_RESET}"
  printf " 1) CLI Only Setup (Neovim, Zsh, Fastfetch - Termux/Server)\n"
  printf " 2) Full Desktop Setup (Hyprland, Kitty, Ricing, CLI)\n"
  printf " 3) Install System Packages\n"
  printf " 4) Stow Configurations\n"
  printf " 5) Setup Zsh & Plugins\n"
  printf " 6) Exit\n"
  printf '%s\n' "----------------------------------------"
  printf "Enter choice [1-6]: "

  read -r choice
  case "$choice" in
    1)
      run_cli
      ;;
    2)
      run_desktop
      ;;
    3)
      printf "Install [1] CLI packages or [2] Desktop packages? [1/2]: "
      read -r pkg_choice
      if [ "$pkg_choice" = "2" ]; then
        run_packages --desktop
      else
        run_packages --cli
      fi
      ;;
    4)
      printf "Stow [1] CLI configs or [2] All desktop configs? [1/2]: "
      read -r stow_choice
      if [ "$stow_choice" = "2" ]; then
        run_stow --desktop
      else
        run_stow --cli
      fi
      ;;
    5)
      run_zsh
      ;;
    6|q|Q)
      log_info "Exiting installer."
      exit 0
      ;;
    *)
      log_error "Invalid selection: $choice"
      exit 1
      ;;
  esac
}

main() {
  if [ $# -eq 0 ]; then
    if [ -t 0 ]; then
      interactive_menu
    else
      show_help
    fi
    exit 0
  fi

  while [ $# -gt 0 ]; do
    case "$1" in
      -c|--cli)
        run_cli
        exit 0
        ;;
      -d|--desktop|-a|--all)
        run_desktop
        exit 0
        ;;
      -p|--packages)
        shift
        run_packages "$@"
        exit 0
        ;;
      -s|--stow)
        shift
        run_stow "$@"
        exit 0
        ;;
      -z|--zsh)
        run_zsh
        exit 0
        ;;
      -h|--help)
        show_help
        exit 0
        ;;
      *)
        log_error "Unknown option: $1"
        show_help
        exit 1
        ;;
    esac
  done
}

main "$@"
