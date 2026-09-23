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
  -a, --all        Run the complete setup (Packages -> Stow -> Zsh)
  -p, --packages   Install system packages and dependencies (Arch / Debian)
  -s, --stow       Stow dotfiles into \$HOME (with collision backup)
  -z, --zsh        Setup Oh My Zsh, Powerlevel10k theme, and custom plugins
  -h, --help       Show this help message and exit

Examples:
  ./install.sh --all            # Complete setup
  ./install.sh --packages       # Only install distro packages
  ./install.sh --stow           # Stow all configuration packages
  ./install.sh --stow zsh kitty # Stow only zsh and kitty configs
  ./install.sh --zsh            # Setup Oh My Zsh and plugins
EOF
}

run_packages() {
  log_info "==> Step: Installing System Packages..."
  "$SCRIPT_DIR/scripts/packages.sh"
}

run_stow() {
  log_info "==> Step: Stowing Configurations..."
  "$SCRIPT_DIR/scripts/stow.sh" "$@"
}

run_zsh() {
  log_info "==> Step: Setting up Zsh & Plugins..."
  "$SCRIPT_DIR/scripts/zsh.sh"
}

run_all() {
  log_info "Starting full dotfiles bootstrap..."
  run_packages
  run_stow
  run_zsh
  log_success "Dotfiles installation completed successfully!"
}

interactive_menu() {
  printf "\n"
  printf "${C_BLUE}${C_BOLD}========================================${C_RESET}\n"
  printf "${C_BLUE}${C_BOLD}      Dotfiles Ricing Installer        ${C_RESET}\n"
  printf "${C_BLUE}${C_BOLD}========================================${C_RESET}\n"
  printf " 1) Full Setup (Packages, Stow, Zsh)\n"
  printf " 2) Install Packages (Arch / Debian)\n"
  printf " 3) Stow Configurations\n"
  printf " 4) Setup Zsh & Plugins\n"
  printf " 5) Exit\n"
  printf '%s\n' "----------------------------------------"
  printf "Enter choice [1-5]: "

  read -r choice
  case "$choice" in
    1)
      run_all
      ;;
    2)
      run_packages
      ;;
    3)
      run_stow
      ;;
    4)
      run_zsh
      ;;
    5|q|Q)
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
      -a|--all)
        run_all
        exit 0
        ;;
      -p|--packages)
        run_packages
        exit 0
        ;;
      -s|--stow)
        shift
        # Pass any remaining arguments as package names to stow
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
