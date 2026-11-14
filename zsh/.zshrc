# Run fastfetch before Powerlevel10k instant prompt so output is not captured as an initialization warning
fastfetch

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Oh My Zsh configuration
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="powerlevel10k/powerlevel10k"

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
export PATH="/home/george_santana/.local/bin:$PATH"

# Google Cloud SDK
if [ -f '/home/george_santana/Downloads/google-cloud-sdk/path.zsh.inc' ]; then
  . '/home/george_santana/Downloads/google-cloud-sdk/path.zsh.inc'
fi
if [ -f '/home/george_santana/Downloads/google-cloud-sdk/completion.zsh.inc' ]; then
  . '/home/george_santana/Downloads/google-cloud-sdk/completion.zsh.inc'
fi

export EDITOR="nvim"
export VISUAL="nvim"

alias cat="bat"
alias hibernate="systemctl hibernate"
alias sync-skills='cd ~/.gemini/config/skills && git pull --rebase && git add . && git commit -m "update skills $(date +%F)" && git push && cd -'

# Tailscale shortcuts
alias ts="tailscale"
alias tss="tailscale status"
alias tsup="sudo tailscale up --accept-routes"
alias ts-exit="sudo tailscale set --exit-node=homelab"
alias ts-noexit="sudo tailscale set --exit-node="
alias ts-drop="tailscale file cp"
alias ts-get="tailscale file get ."

# Powerlevel10k configuration
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# Caelestia Dynamic Colors
if [ -f ~/.local/state/caelestia/sequences.txt ]; then
    cat ~/.local/state/caelestia/sequences.txt
fi

# The next line updates PATH for the Google Cloud SDK.
if [ -f '/home/george_santana/Downloads/google-cloud-sdk/path.zsh.inc' ]; then . '/home/george_santana/Downloads/google-cloud-sdk/path.zsh.inc'; fi

# The next line enables shell command completion for gcloud.
if [ -f '/home/george_santana/Downloads/google-cloud-sdk/completion.zsh.inc' ]; then . '/home/george_santana/Downloads/google-cloud-sdk/completion.zsh.inc'; fi
export LIBVIRT_DEFAULT_URI="qemu:///system"
