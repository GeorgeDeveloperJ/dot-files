# Fall back to xterm-256color if remote host lacks terminfo for the current $TERM (e.g. xterm-kitty)
if [[ -n "${TERM:-}" ]] && command -v infocmp >/dev/null 2>&1; then
  infocmp "$TERM" >/dev/null 2>&1 || export TERM=xterm-256color
fi

# Run fastfetch before Powerlevel10k instant prompt so output is not captured as an initialization warning
command -v fastfetch >/dev/null 2>&1 && fastfetch

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Oh My Zsh configuration
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="powerlevel10k/powerlevel10k"
# Disable url-quote-magic/bracketed-paste-magic (avoids escaped URLs and slow pastes with autosuggestions/syntax-highlighting)
DISABLE_MAGIC_FUNCTIONS="true"

# Plugins
plugins=(
  z
  git
  npm
  docker
  kubectl
  python
  pip
  sudo
  you-should-use
  colored-man-pages
  zsh-autosuggestions
  zsh-syntax-highlighting
  command-not-found
)

source $ZSH/oh-my-zsh.sh

# User environment & PATH
export PATH="$HOME/.local/bin:$PATH"

# Google Cloud SDK
if [ -f "$HOME/Downloads/google-cloud-sdk/path.zsh.inc" ]; then
  . "$HOME/Downloads/google-cloud-sdk/path.zsh.inc"
fi
if [ -f "$HOME/Downloads/google-cloud-sdk/completion.zsh.inc" ]; then
  . "$HOME/Downloads/google-cloud-sdk/completion.zsh.inc"
fi

# Preferred editor (fallback chain for minimal servers like Proxmox)
for _editor in nvim vim nano vi; do
  if command -v "$_editor" >/dev/null 2>&1; then
    export EDITOR="$_editor"
    export VISUAL="$_editor"
    break
  fi
done
unset _editor

if command -v virsh >/dev/null 2>&1; then
  export LIBVIRT_DEFAULT_URI="qemu:///system"
fi

if command -v bat >/dev/null 2>&1; then
  alias cat="bat"
elif command -v batcat >/dev/null 2>&1; then
  alias cat="batcat"
fi

if [[ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]]; then
  alias hibernate="systemctl hibernate"
fi

if [[ -d "$HOME/.gemini/config/skills" ]]; then
  alias sync-skills='cd ~/.gemini/config/skills && git pull --rebase && git add . && git commit -m "update skills $(date +%F)" && git push && cd -'
fi

# Server package update shortcuts (Debian/Ubuntu/Proxmox)
if command -v apt >/dev/null 2>&1; then
  _apt_sudo=""
  (( EUID != 0 )) && _apt_sudo="sudo "
  alias update="${_apt_sudo}apt update && ${_apt_sudo}apt upgrade"
  alias update-y="${_apt_sudo}apt update && ${_apt_sudo}apt upgrade -y"
  alias update-full="${_apt_sudo}apt update && ${_apt_sudo}apt full-upgrade"
  alias autoremove="${_apt_sudo}apt autoremove -y && ${_apt_sudo}apt autoclean"
  unset _apt_sudo
fi

# Tailscale shortcuts
if command -v tailscale >/dev/null 2>&1; then
  _ts_sudo=""
  (( EUID != 0 )) && _ts_sudo="sudo "
  alias ts="tailscale"
  alias tss="tailscale status"
  alias tsup="${_ts_sudo}tailscale up --accept-routes"
  alias ts-exit="${_ts_sudo}tailscale set --exit-node=homelab"
  alias ts-noexit="${_ts_sudo}tailscale set --exit-node="
  alias ts-drop="tailscale file cp"
  alias ts-get="tailscale file get ."
  unset _ts_sudo
fi

# Powerlevel10k configuration
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# Machine-local overrides
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local
