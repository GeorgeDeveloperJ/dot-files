#!/usr/bin/env bash
# Modular, interactive dotfiles and system setup across:
# - valentina (Arch Linux Hyprland + Noctalia workstation)
# - server    (Debian / Ubuntu servers & VMs: homelab, sabrina, dev-agents)
# - proxmox   (Proxmox VE hypervisor: laila-pve)

set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_ROOT="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles-backups"
STOW_IGNORE='(current\.lua|overrides\.lua|user\.lua)$'

DRY_RUN=false
NON_INTERACTIVE=false
PROFILE=""
PKG_MGR=""
APT_UPDATED=false

# ---------------------------------------------------------------------------
# UI / logging helpers (uses gum when available, plain ANSI fallback otherwise)
# ---------------------------------------------------------------------------

HAS_GUM=false
refresh_gum() {
    if command -v gum >/dev/null 2>&1; then
        HAS_GUM=true
    else
        HAS_GUM=false
    fi
}

header() {
    local title="$1"
    if $HAS_GUM && ! $NON_INTERACTIVE; then
        gum style --border rounded --padding "0 2" --border-foreground 212 --bold "$title"
    else
        printf '\n=== %s ===\n' "$title"
    fi
}

info() {
    if $HAS_GUM; then
        gum style --foreground 39 ":: $*"
    else
        printf ':: %s\n' "$*"
    fi
}

warn() {
    if $HAS_GUM; then
        gum style --foreground 214 "!! $*" >&2
    else
        printf '!! %s\n' "$*" >&2
    fi
}

die() {
    if $HAS_GUM; then
        gum style --foreground 196 --bold "ERROR: $*" >&2
    else
        printf 'ERROR: %s\n' "$*" >&2
    fi
    exit 1
}

confirm_action() {
    local prompt="$1"
    if $NON_INTERACTIVE; then
        return 0
    fi
    if $HAS_GUM; then
        gum confirm "$prompt"
        return $?
    fi
    local reply
    read -r -p "$prompt [Y/n] " reply
    [[ -z "$reply" || "$reply" =~ ^[Yy]$ ]]
}

confirm_action_default_no() {
    local prompt="$1"
    if $NON_INTERACTIVE; then
        return 1
    fi
    if $HAS_GUM; then
        gum confirm --default=false "$prompt"
        return $?
    fi
    local reply
    read -r -p "$prompt [y/N] " reply
    [[ "$reply" =~ ^[Yy]$ ]]
}

as_root() {
    if ((EUID == 0)); then
        "$@"
    else
        command -v sudo >/dev/null 2>&1 || die "sudo is required when running as a non-root user."
        sudo "$@"
    fi
}

run_cmd() {
    if $DRY_RUN; then
        printf '[dry-run] %s\n' "$*"
        return 0
    fi
    "$@"
}

# ---------------------------------------------------------------------------
# CLI argument parsing
# ---------------------------------------------------------------------------

usage() {
    cat <<'EOF'
Usage: ./setup.sh [options]

Interactive modular dotfiles setup across Arch Linux (valentina), Debian/Ubuntu
servers (server), and Proxmox VE (proxmox).

Options:
  --profile <name>      Preselect profile: valentina, server, proxmox, or custom
  --dry-run             Print planned actions without modifying the system or files
  --non-interactive     Apply profile defaults without interactive prompts (requires --profile)
  -h, --help            Show this help message
EOF
}

parse_args() {
    while (($#)); do
        case "$1" in
            --dry-run)
                DRY_RUN=true
                shift
                ;;
            --non-interactive|--yes|-y)
                NON_INTERACTIVE=true
                shift
                ;;
            --profile)
                (($# >= 2)) || die "--profile requires an argument"
                PROFILE="$2"
                shift 2
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            *)
                die "Unknown option: $1 (see --help)"
                ;;
        esac
    done

    if [[ -n "$PROFILE" ]]; then
        case "$PROFILE" in
            zbook) PROFILE="valentina" ;;
            valentina|server|proxmox|custom) ;;
            *) die "Invalid profile '$PROFILE'. Choose: valentina, server, proxmox, or custom." ;;
        esac
    fi

    if $NON_INTERACTIVE && [[ -z "$PROFILE" || "$PROFILE" == "custom" ]]; then
        die "--non-interactive requires --profile <valentina|server|proxmox>"
    fi
}

# ---------------------------------------------------------------------------
# Environment & bootstrap checks
# ---------------------------------------------------------------------------

detect_pkg_mgr() {
    if command -v pacman >/dev/null 2>&1; then
        PKG_MGR="pacman"
    elif command -v apt-get >/dev/null 2>&1; then
        PKG_MGR="apt"
    else
        die "Unsupported distribution: neither pacman nor apt-get found."
    fi
}

detect_default_profile() {
    local host
    host="$(hostnamectl --static 2>/dev/null || uname -n 2>/dev/null || true)"
    if [[ -d /etc/pve || "${host,,}" == laila* ]]; then
        echo "proxmox"
    elif [[ "${host,,}" == valentina* ]]; then
        echo "valentina"
    elif [[ "$PKG_MGR" == "apt" ]] || command -v apt-get >/dev/null 2>&1; then
        echo "server"
    elif [[ "$PKG_MGR" == "pacman" ]] || command -v pacman >/dev/null 2>&1; then
        echo "valentina"
    else
        echo "server"
    fi
}

apt_is_installed() {
    dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q "install ok installed"
}

apt_in_repo() {
    apt-cache show "$1" >/dev/null 2>&1
}

apt_update_once() {
    if ! $APT_UPDATED; then
        info "Updating apt package index..."
        run_cmd as_root apt-get update
        APT_UPDATED=true
    fi
}

bootstrap_prereqs() {
    local missing=()
    command -v git >/dev/null 2>&1 || missing+=(git)
    command -v stow >/dev/null 2>&1 || missing+=(stow)
    command -v make >/dev/null 2>&1 || missing+=(make)

    if ! $NON_INTERACTIVE && ! command -v gum >/dev/null 2>&1; then
        if [[ "$PKG_MGR" == "pacman" ]] || apt_in_repo gum; then
            missing+=(gum)
        fi
    fi

    if ((${#missing[@]} > 0)); then
        info "Missing core CLI prerequisites: ${missing[*]}"
        if $DRY_RUN; then
            if [[ "$PKG_MGR" == "pacman" ]]; then
                printf '[dry-run] %s pacman -S --needed --noconfirm %s\n' \
                    "$( ((EUID == 0)) && echo "" || echo "sudo" )" "${missing[*]}" | sed 's/^ //'
            else
                apt_update_once
                printf '[dry-run] %s DEBIAN_FRONTEND=noninteractive apt-get install -y %s\n' \
                    "$( ((EUID == 0)) && echo "" || echo "sudo" )" "${missing[*]}" | sed 's/^ //'
            fi
        elif confirm_action "Install prerequisite packages (${missing[*]}) via $PKG_MGR?"; then
            if [[ "$PKG_MGR" == "pacman" ]]; then
                as_root pacman -S --needed --noconfirm "${missing[@]}"
            else
                apt_update_once
                as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y "${missing[@]}"
            fi
        else
            command -v stow >/dev/null 2>&1 || die "stow is required to link dotfiles."
            command -v git >/dev/null 2>&1 || die "git is required to bootstrap zsh plugins."
        fi
    fi

    refresh_gum
}

detect_aur_helper() {
    if command -v yay >/dev/null 2>&1; then
        echo "yay"
    elif command -v paru >/dev/null 2>&1; then
        echo "paru"
    else
        echo ""
    fi
}

ensure_aur_helper() {
    local helper
    helper="$(detect_aur_helper)"
    if [[ -n "$helper" ]]; then
        echo "$helper"
        return 0
    fi

    if $DRY_RUN; then
        printf '[dry-run] Install yay-bin from AUR\n' >&2
        echo "yay"
        return 0
    fi

    if ! confirm_action "No AUR helper found (yay/paru). Bootstrap yay-bin now?"; then
        return 1
    fi

    as_root pacman -S --needed --noconfirm base-devel git
    local tmpdir
    tmpdir="$(mktemp -d)"
    trap 'rm -rf "$tmpdir"' RETURN
    git clone https://aur.archlinux.org/yay-bin.git "$tmpdir/yay-bin"
    (cd "$tmpdir/yay-bin" && makepkg -si --noconfirm)
    echo "yay"
}

# ---------------------------------------------------------------------------
# Module definitions & presets
# ---------------------------------------------------------------------------

ALL_MODULES=(
    "core-desktop"
    "shell-core"
    "neovim-dev"
    "ssh-client"
    "system-monitors"
    "audio-visuals"
    "screen-recording"
    "network-security"
    "virtualization"
    "workstation-apps"
)

APT_MODULES=(
    "shell-core"
    "neovim-dev"
    "ssh-client"
    "system-monitors"
)

available_modules() {
    if [[ "$PKG_MGR" == "pacman" ]]; then
        printf '%s\n' "${ALL_MODULES[@]}"
    else
        printf '%s\n' "${APT_MODULES[@]}"
    fi
}

module_label() {
    case "$1" in
        core-desktop)     echo "core-desktop      | Hyprland + Noctalia + UWSM + Kitty + SDDM + imv/mpv/zathura" ;;
        shell-core)       echo "shell-core        | Zsh + Oh My Zsh/p10k + Git + tmux + bat" ;;
        neovim-dev)       echo "neovim-dev        | Neovim (LazyVim) + ripgrep + fd + dev CLI tools" ;;
        ssh-client)       echo "ssh-client        | OpenSSH client + ~/.ssh/config (homelab/laila-pve/sabrina/dev-agents)" ;;
        system-monitors)  echo "system-monitors   | btop + fastfetch (or fastfetch-server on headless hosts)" ;;
        audio-visuals)    echo "audio-visuals     | cava + pavucontrol + waywallen (wallpaper daemon)" ;;
        screen-recording) echo "screen-recording  | gpu-screen-recorder + slurp" ;;
        network-security) echo "network-security  | firewalld + Tailscale setup (Arch)" ;;
        virtualization)   echo "virtualization    | QEMU/KVM + libvirt + virt-manager + FreeRDP (Arch)" ;;
        workstation-apps) echo "workstation-apps  | Bitwarden + Thunar + OnlyOffice + Antigravity" ;;
    esac
}

preset_modules() {
    case "$1" in
        valentina)
            echo "core-desktop shell-core neovim-dev ssh-client system-monitors audio-visuals screen-recording network-security workstation-apps"
            ;;
        server)
            echo "shell-core neovim-dev ssh-client system-monitors"
            ;;
        proxmox)
            echo "shell-core system-monitors"
            ;;
        custom)
            if [[ "$PKG_MGR" == "pacman" ]]; then
                echo "core-desktop shell-core"
            else
                echo "shell-core"
            fi
            ;;
    esac
}

select_profile() {
    if [[ -n "$PROFILE" ]]; then
        return 0
    fi

    local detected
    detected="$(detect_default_profile)"

    local choices=()
    if [[ "$PKG_MGR" == "pacman" ]]; then
        choices+=(
            "valentina - Arch Workstation (Hyprland + Noctalia, full desktop FX & apps)"
            "server    - Headless Server CLI (zsh + tmux + nvim + ssh + btop + fastfetch-server)"
            "proxmox   - Hypervisor Lean CLI (zsh + tmux + btop + fastfetch-server)"
            "custom    - Choose modules manually"
        )
    else
        choices+=(
            "server    - Debian/Ubuntu Server & VM (zsh + tmux + nvim + ssh + btop + fastfetch-server)"
            "proxmox   - Proxmox VE Hypervisor (lean CLI: zsh + tmux + btop + fastfetch-server)"
            "custom    - Choose modules manually"
        )
    fi

    header "Select Machine Profile ($PKG_MGR detected; suggested: $detected)"
    local picked=""
    if $HAS_GUM; then
        # Put detected profile first so pressing Enter selects it quickly
        local ordered=()
        local item
        for item in "${choices[@]}"; do
            if [[ "${item%% *}" == "$detected" ]]; then
                ordered=("$item" "${ordered[@]}")
            else
                ordered+=("$item")
            fi
        done
        picked="$(printf '%s\n' "${ordered[@]}" | gum choose --header "Pick a machine preset:")"
    else
        local i=1
        for item in "${choices[@]}"; do
            printf '  %d) %s\n' "$i" "$item"
            ((i++))
        done
        local idx
        read -r -p "Choose [1-${#choices[@]}] (default: $detected): " idx
        if [[ -z "$idx" ]]; then
            picked="$detected"
        elif [[ "$idx" =~ ^[0-9]+$ ]] && ((idx >= 1 && idx <= ${#choices[@]})); then
            picked="${choices[$((idx - 1))]}"
        else
            die "Invalid selection: $idx"
        fi
    fi

    PROFILE="${picked%% *}"
}

select_modules() {
    local defaults
    defaults="$(preset_modules "$PROFILE")"

    if $NON_INTERACTIVE; then
        read -r -a SELECTED_MODULES <<<"$defaults"
        return 0
    fi

    header "Select Modules for Profile: $PROFILE"

    local avail_mods=()
    while IFS= read -r mod; do
        avail_mods+=("$mod")
    done < <(available_modules)

    if $HAS_GUM; then
        local options=()
        local selected_args=()
        local mod lbl
        for mod in "${avail_mods[@]}"; do
            lbl="$(module_label "$mod")"
            options+=("$lbl")
            if [[ " $defaults " == *" $mod "* ]]; then
                selected_args+=(--selected "$lbl")
            fi
        done

        local raw
        raw="$(printf '%s\n' "${options[@]}" | gum choose --no-limit "${selected_args[@]}" --header "Space to toggle, Enter to confirm:")"
        SELECTED_MODULES=()
        while IFS= read -r line; do
            [[ -n "$line" ]] && SELECTED_MODULES+=("${line%% *}")
        done <<<"$raw"
    else
        SELECTED_MODULES=()
        local mod default_ans reply
        for mod in "${avail_mods[@]}"; do
            if [[ " $defaults " == *" $mod "* ]]; then
                default_ans="Y/n"
                read -r -p "Include $(module_label "$mod")? [$default_ans] " reply
                [[ -z "$reply" || "$reply" =~ ^[Yy]$ ]] && SELECTED_MODULES+=("$mod")
            else
                default_ans="y/N"
                read -r -p "Include $(module_label "$mod")? [$default_ans] " reply
                [[ "$reply" =~ ^[Yy]$ ]] && SELECTED_MODULES+=("$mod")
            fi
        done
    fi

    ((${#SELECTED_MODULES[@]} > 0)) || die "No modules selected; nothing to do."
}

has_module() {
    local target="$1"
    local m
    for m in "${SELECTED_MODULES[@]}"; do
        [[ "$m" == "$target" ]] && return 0
    done
    return 1
}

validate_environment_safety() {
    if ((EUID == 0)); then
        if [[ "$PROFILE" == "valentina" ]]; then
            die "Profile 'valentina' cannot be run as root. Run as your normal user."
        fi
        local mod
        for mod in core-desktop audio-visuals screen-recording workstation-apps; do
            if has_module "$mod"; then
                die "Desktop module '$mod' cannot be installed as root. Run as your normal user."
            fi
        done
    fi

    if [[ "$PKG_MGR" != "pacman" ]]; then
        local mod
        for mod in core-desktop audio-visuals screen-recording network-security virtualization workstation-apps; do
            if has_module "$mod"; then
                die "Module '$mod' is only supported on Arch Linux (pacman)."
            fi
        done
    fi
}

# ---------------------------------------------------------------------------
# Package & stow resolution for chosen modules
# ---------------------------------------------------------------------------

build_plan() {
    PACMAN_PKGS=()
    APT_PKGS=()
    AUR_PKGS=()
    STOW_PKGS=()

    if has_module "core-desktop"; then
        PACMAN_PKGS+=(hyprland noctalia uwsm kitty wl-clipboard sddm breeze gnome-keyring trash-cli hyprpicker ydotool bluez-utils imv mpv zathura zathura-pdf-mupdf)
        STOW_PKGS+=(hyprland noctalia uwsm kitty)
    fi
    if has_module "shell-core"; then
        STOW_PKGS+=(zsh git tmux)
        if [[ "$PKG_MGR" == "pacman" ]]; then
            PACMAN_PKGS+=(zsh git tmux bat)
        else
            APT_PKGS+=(zsh git tmux bat curl ca-certificates kitty-terminfo)
        fi
    fi
    if has_module "neovim-dev"; then
        STOW_PKGS+=(nvim)
        if [[ "$PKG_MGR" == "pacman" ]]; then
            PACMAN_PKGS+=(neovim ripgrep fd yazi xdg-user-dirs pacman-contrib reflector)
        else
            APT_PKGS+=(neovim ripgrep fd-find unzip gcc)
        fi
    fi
    if has_module "ssh-client"; then
        if ((EUID == 0)) && [[ -d /etc/pve ]]; then
            warn "Skipping stow of 'ssh' as root on Proxmox VE (/etc/pve detected) to keep cluster /root/.ssh intact."
        else
            STOW_PKGS+=(ssh)
        fi
        if [[ "$PKG_MGR" == "pacman" ]]; then
            PACMAN_PKGS+=(openssh)
        else
            APT_PKGS+=(openssh-client)
        fi
    fi
    if has_module "system-monitors"; then
        if has_module "core-desktop"; then
            STOW_PKGS+=(btop bottom fastfetch)
        else
            STOW_PKGS+=(btop fastfetch-server)
        fi
        if [[ "$PKG_MGR" == "pacman" ]]; then
            PACMAN_PKGS+=(btop bottom fastfetch)
        else
            APT_PKGS+=(btop fastfetch)
        fi
    fi
    if has_module "audio-visuals"; then
        PACMAN_PKGS+=(cava pavucontrol)
        AUR_PKGS+=(waywallen)
        STOW_PKGS+=(cava)
    fi
    if has_module "screen-recording"; then
        PACMAN_PKGS+=(gpu-screen-recorder slurp python)
    fi
    if has_module "virtualization"; then
        PACMAN_PKGS+=(qemu-desktop libvirt virt-manager dnsmasq freerdp)
    fi
    if has_module "workstation-apps"; then
        PACMAN_PKGS+=(bitwarden thunar tumbler thunar-archive-plugin file-roller)
        AUR_PKGS+=(onlyoffice-bin antigravity)
    fi
}

install_packages() {
    if [[ "$PKG_MGR" == "pacman" ]]; then
        if ((${#PACMAN_PKGS[@]} > 0)); then
            local missing_pacman=()
            local pkg
            for pkg in "${PACMAN_PKGS[@]}"; do
                pacman -Q "$pkg" >/dev/null 2>&1 || missing_pacman+=("$pkg")
            done
            if ((${#missing_pacman[@]} > 0)); then
                info "Installing official Arch packages: ${missing_pacman[*]}"
                run_cmd as_root pacman -S --needed --noconfirm "${missing_pacman[@]}"
            else
                info "All selected official Arch packages are already installed."
            fi
        fi

        if ((${#AUR_PKGS[@]} > 0)); then
            local missing_aur=()
            local pkg
            for pkg in "${AUR_PKGS[@]}"; do
                pacman -Q "$pkg" >/dev/null 2>&1 || missing_aur+=("$pkg")
            done
            if ((${#missing_aur[@]} > 0)); then
                local helper
                if helper="$(ensure_aur_helper)"; then
                    info "Installing AUR packages via $helper: ${missing_aur[*]}"
                    run_cmd "$helper" -S --needed --noconfirm "${missing_aur[@]}"
                else
                    warn "Skipping AUR packages (no AUR helper installed): ${missing_aur[*]}"
                fi
            else
                info "All selected AUR packages are already installed."
            fi
        fi
    else
        if ((${#APT_PKGS[@]} > 0)); then
            local not_installed=()
            local pkg
            for pkg in "${APT_PKGS[@]}"; do
                apt_is_installed "$pkg" || not_installed+=("$pkg")
            done
            if ((${#not_installed[@]} > 0)); then
                if ! $DRY_RUN; then
                    apt_update_once
                fi
                local missing_apt=()
                for pkg in "${not_installed[@]}"; do
                    if apt_in_repo "$pkg"; then
                        missing_apt+=("$pkg")
                    else
                        warn "Package '$pkg' is not available in apt repositories; skipping."
                    fi
                done
                if ((${#missing_apt[@]} > 0)); then
                    if $DRY_RUN; then
                        apt_update_once
                    fi
                    info "Installing apt packages: ${missing_apt[*]}"
                    run_cmd as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y "${missing_apt[@]}"
                else
                    info "No installable missing apt packages remain."
                fi
            else
                info "All selected apt packages are already installed."
            fi
        fi
    fi
}

# ---------------------------------------------------------------------------
# Stow with safe backup of conflicting real files in $HOME
# ---------------------------------------------------------------------------

backup_stow_conflicts() {
    local backup_dir="$BACKUP_ROOT/$(date +%Y%m%d-%H%M%S)"
    local backed_up=false

    local pkg
    for pkg in "${STOW_PKGS[@]}"; do
        [[ -d "$REPO_DIR/$pkg" ]] || continue
        while IFS= read -r -d '' src; do
            local rel="${src#"$REPO_DIR/$pkg/"}"
            # Skip stow-ignored files
            if [[ "$rel" =~ (current\.lua|overrides\.lua|user\.lua)$ ]]; then
                continue
            fi
            local dst="$HOME/$rel"
            if [[ -e "$dst" || -L "$dst" ]]; then
                local resolved
                resolved="$(readlink -f -- "$dst" 2>/dev/null || true)"
                # Already stowed directly or via a folded parent directory symlink
                [[ "$resolved" == "$REPO_DIR/$pkg/$rel" ]] && continue

                if ! $backed_up; then
                    info "Backing up conflicting files to $backup_dir"
                    backed_up=true
                fi
                if $DRY_RUN; then
                    printf '[dry-run] mv %s -> %s/%s\n' "$dst" "$backup_dir" "$rel"
                else
                    mkdir -p "$(dirname -- "$backup_dir/$rel")"
                    mv "$dst" "$backup_dir/$rel"
                fi
            fi
        done < <(find "$REPO_DIR/$pkg" -mindepth 1 \( -type f -o -type l \) -print0)
    done
}

stow_packages() {
    ((${#STOW_PKGS[@]} > 0)) || return 0
    backup_stow_conflicts

    info "Stowing packages: ${STOW_PKGS[*]}"
    if $DRY_RUN; then
        printf '[dry-run] stow --restow --ignore=%q --dir=%q --target=%q %s\n' \
            "$STOW_IGNORE" "$REPO_DIR" "$HOME" "${STOW_PKGS[*]}"
        return 0
    fi

    if has_module "core-desktop"; then
        mkdir -p "$HOME/.config/hypr" "$HOME/.config/kitty/themes" "$HOME/.config/cava/themes"
    fi

    stow --restow --ignore="$STOW_IGNORE" --dir="$REPO_DIR" --target="$HOME" "${STOW_PKGS[@]}"

    if [[ " ${STOW_PKGS[*]} " == *" ssh "* ]] && [[ -d "$HOME/.ssh" ]]; then
        chmod 700 "$HOME/.ssh"
        [[ -f "$HOME/.ssh/config" ]] && chmod 600 "$HOME/.ssh/config"
    fi
}

# ---------------------------------------------------------------------------
# Per-module post-stow configuration
# ---------------------------------------------------------------------------

ensure_debian_bin_links() {
    [[ "$PKG_MGR" == "apt" ]] || return 0

    local bin_dir="$HOME/.local/bin"
    local -A link_map=(
        [bat]="batcat"
        [fd]="fdfind"
    )

    local short_name target_name target_bin dst
    for short_name in "${!link_map[@]}"; do
        target_name="${link_map[$short_name]}"
        target_bin="$(command -v "$target_name" 2>/dev/null || true)"
        if [[ -z "$target_bin" ]]; then
            # In dry-run, show planned link if the Debian package is about to be installed
            if $DRY_RUN && { { [[ "$short_name" == "bat" ]] && has_module "shell-core"; } || { [[ "$short_name" == "fd" ]] && has_module "neovim-dev"; }; }; then
                if ! command -v "$short_name" >/dev/null 2>&1 && [[ ! -e "$bin_dir/$short_name" ]]; then
                    printf '[dry-run] ln -s /usr/bin/%s %s/%s (if installed by apt)\n' "$target_name" "$bin_dir" "$short_name"
                fi
            fi
            continue
        fi
        if command -v "$short_name" >/dev/null 2>&1; then
            continue
        fi
        dst="$bin_dir/$short_name"
        if [[ ! -e "$dst" && ! -L "$dst" ]]; then
            info "Linking $dst -> $target_bin"
            run_cmd mkdir -p "$bin_dir"
            run_cmd ln -s "$target_bin" "$dst"
        fi
    done
}

configure_hyprland_profile() {
    has_module "core-desktop" || return 0

    local host_profile="$PROFILE"
    [[ "$host_profile" == "custom" ]] && host_profile="$(detect_default_profile)"
    local src_override="$REPO_DIR/profiles/$host_profile/overrides.lua"
    local dst_override="$HOME/.config/hypr/overrides.lua"
    local dst_user="$HOME/.config/hypr/user.lua"

    if [[ -f "$src_override" ]]; then
        if [[ -L "$dst_override" ]]; then
            info "Replacing symlinked overrides.lua with machine-local copy ($host_profile)"
            if $DRY_RUN; then
                printf '[dry-run] rm %s && cp %s %s\n' "$dst_override" "$src_override" "$dst_override"
            else
                rm -f "$dst_override"
                cp "$src_override" "$dst_override"
            fi
        elif [[ -f "$dst_override" ]]; then
            if ! cmp -s "$src_override" "$dst_override"; then
                if $NON_INTERACTIVE || confirm_action "Update $dst_override with '$host_profile' template (existing file will be backed up)?"; then
                    local bdir="$BACKUP_ROOT/overrides-$(date +%Y%m%d-%H%M%S)"
                    if $DRY_RUN; then
                        printf '[dry-run] cp %s %s/overrides.lua && cp %s %s\n' "$dst_override" "$bdir" "$src_override" "$dst_override"
                    else
                        mkdir -p "$bdir"
                        cp "$dst_override" "$bdir/overrides.lua"
                        cp "$src_override" "$dst_override"
                    fi
                else
                    info "Keeping existing $dst_override."
                fi
            fi
        else
            info "Installing Hyprland profile overrides ($host_profile) -> $dst_override"
            run_cmd mkdir -p "$HOME/.config/hypr"
            run_cmd cp "$src_override" "$dst_override"
        fi
    fi

    if [[ -L "$dst_user" ]]; then
        run_cmd rm -f "$dst_user"
    fi
    if [[ ! -e "$dst_user" ]]; then
        if $DRY_RUN; then
            printf '[dry-run] touch %s\n' "$dst_user"
        else
            mkdir -p "$HOME/.config/hypr"
            touch "$dst_user"
        fi
    fi

    # Seed default Noctalia color templates if not yet generated locally
    local seed_hypr_theme="$REPO_DIR/profiles/shared/noctalia.lua"
    local dst_hypr_theme="$HOME/.config/hypr/noctalia.lua"
    if [[ -f "$seed_hypr_theme" && ! -e "$dst_hypr_theme" ]]; then
        info "Seeding default Noctalia Hyprland theme -> $dst_hypr_theme"
        run_cmd mkdir -p "$HOME/.config/hypr"
        run_cmd cp "$seed_hypr_theme" "$dst_hypr_theme"
    fi

    local seed_kitty_theme="$REPO_DIR/profiles/shared/kitty-noctalia.conf"
    local dst_kitty_theme="$HOME/.config/kitty/themes/noctalia.conf"
    if [[ -f "$seed_kitty_theme" && ! -e "$dst_kitty_theme" ]]; then
        info "Seeding default Noctalia Kitty theme -> $dst_kitty_theme"
        run_cmd mkdir -p "$HOME/.config/kitty/themes"
        run_cmd cp "$seed_kitty_theme" "$dst_kitty_theme"
    fi

    local seed_cava_theme="$REPO_DIR/profiles/shared/cava-noctalia"
    local dst_cava_theme="$HOME/.config/cava/themes/noctalia"
    if [[ -f "$seed_cava_theme" && ! -e "$dst_cava_theme" ]]; then
        info "Seeding default Noctalia Cava theme -> $dst_cava_theme"
        run_cmd mkdir -p "$HOME/.config/cava/themes"
        run_cmd cp "$seed_cava_theme" "$dst_cava_theme"
    fi
}

bootstrap_zsh() {
    has_module "shell-core" || return 0

    local omz_dir="$HOME/.oh-my-zsh"
    local custom_dir="${ZSH_CUSTOM:-$omz_dir/custom}"

    if [[ ! -d "$omz_dir" ]]; then
        info "Installing Oh My Zsh (unattended, preserving stowed .zshrc)..."
        if $DRY_RUN; then
            printf '[dry-run] git clone https://github.com/ohmyzsh/ohmyzsh.git %s\n' "$omz_dir"
        else
            git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git "$omz_dir"
        fi
    fi

    local -A repos=(
        ["$custom_dir/themes/powerlevel10k"]="https://github.com/romkatv/powerlevel10k.git"
        ["$custom_dir/plugins/zsh-autosuggestions"]="https://github.com/zsh-users/zsh-autosuggestions.git"
        ["$custom_dir/plugins/zsh-syntax-highlighting"]="https://github.com/zsh-users/zsh-syntax-highlighting.git"
        ["$custom_dir/plugins/you-should-use"]="https://github.com/MichaelAquilina/zsh-you-should-use.git"
    )

    local dest url
    for dest in "${!repos[@]}"; do
        url="${repos[$dest]}"
        if [[ ! -d "$dest" ]]; then
            info "Cloning $(basename -- "$dest")..."
            if $DRY_RUN; then
                printf '[dry-run] git clone --depth=1 %s %s\n' "$url" "$dest"
            else
                mkdir -p "$(dirname -- "$dest")"
                git clone --depth=1 "$url" "$dest"
            fi
        fi
    done
}

configure_default_shell() {
    has_module "shell-core" || return 0

    local zsh_path
    zsh_path="$(command -v zsh 2>/dev/null || true)"
    if [[ -z "$zsh_path" ]]; then
        $DRY_RUN || return 0
        zsh_path="/usr/bin/zsh"
    fi

    local target_user="${USER:-$(id -un)}"
    local current_shell
    current_shell="$(getent passwd "$target_user" 2>/dev/null | cut -d: -f7 || echo "${SHELL:-}")"

    if [[ "$current_shell" == */zsh ]]; then
        info "Default login shell for $target_user is already $current_shell."
        return 0
    fi

    if ((EUID == 0)); then
        if $NON_INTERACTIVE; then
            info "Running as root in non-interactive mode; keeping root login shell ($current_shell). Run 'chsh -s $zsh_path root' manually if desired."
        elif confirm_action_default_no "Change root login shell from '$current_shell' to '$zsh_path'?"; then
            run_cmd chsh -s "$zsh_path" root
        else
            info "Keeping root login shell ($current_shell)."
        fi
    else
        if $NON_INTERACTIVE || confirm_action "Set $zsh_path as default login shell for $target_user?"; then
            run_cmd as_root chsh -s "$zsh_path" "$target_user"
        else
            info "Keeping login shell ($current_shell)."
        fi
    fi
}

configure_system_modules() {
    if has_module "network-security"; then
        header "Network & Security (firewalld + Tailscale)"
        if $DRY_RUN; then
            printf '[dry-run] bash %s/scripts/setup-firewalld.sh\n' "$REPO_DIR"
            printf '[dry-run] bash %s/scripts/setup-tailscale.sh\n' "$REPO_DIR"
        else
            bash "$REPO_DIR/scripts/setup-firewalld.sh"
            bash "$REPO_DIR/scripts/setup-tailscale.sh"
        fi
    fi

    if has_module "virtualization"; then
        header "Virtualization (libvirtd)"
        local target_user="${USER:-$(id -un)}"
        if $DRY_RUN; then
            printf '[dry-run] as_root systemctl enable --now libvirtd\n'
            printf '[dry-run] as_root usermod -aG libvirt %s\n' "$target_user"
        else
            as_root systemctl enable --now libvirtd
            if ! id -nG "$target_user" | grep -qw libvirt; then
                as_root usermod -aG libvirt "$target_user"
                info "Added $target_user to libvirt group (re-login to take effect)."
            fi
        fi
    fi
}

verify_setup() {
    $DRY_RUN && return 0
    has_module "core-desktop" || return 0

    header "Verifying Configuration"
    if command -v Hyprland >/dev/null 2>&1 && [[ -f "$HOME/.config/hypr/hyprland.lua" ]]; then
        Hyprland --verify-config -c "$HOME/.config/hypr/hyprland.lua"
    fi
    if command -v noctalia >/dev/null 2>&1 && [[ -f "$HOME/.config/noctalia/settings.toml" ]]; then
        noctalia config validate "$HOME/.config/noctalia/settings.toml"
    fi
}

print_summary() {
    header "Setup Plan"
    printf '  OS / Pkg Mgr:    %s\n' "$PKG_MGR"
    printf '  Profile:         %s\n' "$PROFILE"
    printf '  Modules:         %s\n' "${SELECTED_MODULES[*]}"
    printf '  Stow packages:   %s\n' "${STOW_PKGS[*]:-(none)}"
    if [[ "$PKG_MGR" == "pacman" ]]; then
        printf '  Pacman packages: %s\n' "${PACMAN_PKGS[*]:-(none)}"
        printf '  AUR packages:    %s\n' "${AUR_PKGS[*]:-(none)}"
    else
        printf '  Apt packages:    %s\n' "${APT_PKGS[*]:-(none)}"
    fi
    printf '  Dry run:         %s\n\n' "$DRY_RUN"
}

main() {
    parse_args "$@"
    detect_pkg_mgr
    bootstrap_prereqs
    select_profile
    select_modules
    validate_environment_safety
    build_plan
    print_summary

    if ! $DRY_RUN && ! $NON_INTERACTIVE; then
        confirm_action "Proceed with this setup?" || exit 0
    fi

    install_packages
    stow_packages
    ensure_debian_bin_links
    configure_hyprland_profile
    bootstrap_zsh
    configure_default_shell
    configure_system_modules
    verify_setup

    header "Done"
    if $DRY_RUN; then
        info "Dry-run complete. Re-run without --dry-run to apply."
    else
        info "Setup complete! Backups (if any) are in $BACKUP_ROOT."
    fi
}

main "$@"
