#!/bin/sh
# scripts/common.sh - Shared utility functions for dotfiles installer

# Prevent multiple inclusions
if [ -n "${_COMMON_SH_LOADED:-}" ]; then
  return 0 2>/dev/null || exit 0
fi
_COMMON_SH_LOADED=1

# Color codes (if stdout is a terminal)
if [ -t 1 ]; then
  C_RESET="\033[0m"
  C_RED="\033[0;31m"
  C_GREEN="\033[0;32m"
  C_YELLOW="\033[0;33m"
  C_BLUE="\033[0;34m"
  C_BOLD="\033[1m"
else
  C_RESET=""
  C_RED=""
  C_GREEN=""
  C_YELLOW=""
  C_BLUE=""
  C_BOLD=""
fi

log_info() {
  printf "${C_BLUE}${C_BOLD}[INFO]${C_RESET} %s\n" "$*"
}

log_success() {
  printf "${C_GREEN}${C_BOLD}[SUCCESS]${C_RESET} %s\n" "$*"
}

log_warn() {
  printf "${C_YELLOW}${C_BOLD}[WARN]${C_RESET} %s\n" "$*"
}

log_error() {
  printf "${C_RED}${C_BOLD}[ERROR]${C_RESET} %s\n" "$*" >&2
}

# Determine if a command exists in PATH
cmd_exists() {
  command -v "$1" >/dev/null 2>&1
}

# Run a command with sudo if needed and available
run_privileged() {
  if [ "$(id -u)" -eq 0 ]; then
    "$@"
  elif cmd_exists sudo; then
    sudo "$@"
  elif cmd_exists doas; then
    doas "$@"
  else
    log_error "Root privileges required for '$*', but neither sudo nor doas is available."
    return 1
  fi
}

# Detect operating system / distribution
# Returns: "arch", "debian", or "unknown"
detect_distro() {
  if [ -f /etc/os-release ]; then
    distro_id=""
    distro_like=""
    while IFS='=' read -r key val || [ -n "$key" ]; do
      case "$key" in
        ID)
          distro_id=$(printf '%s' "$val" | tr -d '"' | tr -d "'")
          ;;
        ID_LIKE)
          distro_like=$(printf '%s' "$val" | tr -d '"' | tr -d "'")
          ;;
      esac
    done < /etc/os-release

    case "$distro_id" in
      arch|manjaro|endeavouros|artix|garuda)
        echo "arch"
        return 0
        ;;
      debian|ubuntu|pop|linuxmint|kali|raspbian)
        echo "debian"
        return 0
        ;;
    esac

    # Check ID_LIKE fallback
    case "$distro_like" in
      *arch*)
        echo "arch"
        return 0
        ;;
      *debian*|*ubuntu*)
        echo "debian"
        return 0
        ;;
    esac
  fi

  echo "unknown"
  return 1
}
