#!/usr/bin/env bash
# Modular, interactive dotfiles and system setup for Arch Linux across
# valentina (main laptop), laila (OptiPlex + VM host), and sabrina (ASUS lite).

set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_ROOT="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles-backups"
STOW_IGNORE='(current\.lua|overrides\.lua|user\.lua)$'

DRY_RUN=false
NON_INTERACTIVE=false
PROFILE=""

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

Interactive modular setup for Arch Linux dotfiles across valentina, laila, and sabrina.

Options:
  --profile <name>      Preselect machine profile: valentina, laila, sabrina, or custom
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
            valentina|laila|sabrina|custom) ;;
            *) die "Invalid profile '$PROFILE'. Choose: valentina, laila, sabrina, or custom." ;;
        esac
    fi

    if $NON_INTERACTIVE && [[ -z "$PROFILE" || "$PROFILE" == "custom" ]]; then
        die "--non-interactive requires --profile <valentina|laila|sabrina>"
    fi
}

# ---------------------------------------------------------------------------
# Environment & bootstrap checks
# ---------------------------------------------------------------------------

detect_default_profile() {
    local host
    host="$(hostnamectl --static 2>/dev/null || uname -n || true)"
    case "${host,,}" in
        laila*) echo "laila" ;;
        sabrina*) echo "sabrina" ;;
        *) echo "valentina" ;;
    esac
}

bootstrap_prereqs() {
    command -v pacman >/dev/null 2>&1 || die "pacman not found — this setup targets Arch Linux."

    local missing=()
    command -v git >/dev/null 2>&1 || missing+=(git)
    command -v stow >/dev/null 2>&1 || missing+=(stow)
    command -v make >/dev/null 2>&1 || missing+=(make)
    if ! $NON_INTERACTIVE && ! command -v gum >/dev/null 2>&1; then
        missing+=(gum)
    fi

    if ((${#missing[@]} > 0)); then
        info "Missing core CLI prerequisites: ${missing[*]}"
        if $DRY_RUN; then
            printf '[dry-run] sudo pacman -S --needed --noconfirm %s\n' "${missing[*]}"
        elif confirm_action "Install prerequisite packages (${missing[*]}) via pacman?"; then
            sudo pacman -S --needed --noconfirm "${missing[@]}"
        else
            command -v stow >/dev/null 2>&1 || die "stow is required to link dotfiles."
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

    sudo pacman -S --needed --noconfirm base-devel git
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
    "shell-dev"
    "system-monitors"
    "audio-visuals"
    "screen-recording"
    "network-security"
    "virtualization"
    "workstation-apps"
)

module_label() {
    case "$1" in
        core-desktop)     echo "core-desktop      | Hyprland + Noctalia + UWSM + Kitty + SDDM + imv/mpv/zathura" ;;
        shell-dev)        echo "shell-dev         | Zsh + Oh My Zsh/p10k + Neovim + Git + SSH + yazi + tmux" ;;
        system-monitors)  echo "system-monitors   | btop + fastfetch" ;;
        audio-visuals)    echo "audio-visuals     | cava + pavucontrol + waywallen (wallpaper daemon)" ;;
        screen-recording) echo "screen-recording  | gpu-screen-recorder + slurp" ;;
        network-security) echo "network-security  | firewalld + Tailscale setup" ;;
        virtualization)   echo "virtualization    | QEMU/KVM + libvirt + virt-manager + FreeRDP" ;;
        workstation-apps) echo "workstation-apps  | Bitwarden + Thunar (with archive/thumbnail plugins) + OnlyOffice + Antigravity" ;;
    esac
}

preset_modules() {
    case "$1" in
        valentina)
            echo "core-desktop shell-dev system-monitors audio-visuals screen-recording network-security workstation-apps"
            ;;
        laila)
            echo "core-desktop shell-dev system-monitors audio-visuals network-security virtualization workstation-apps"
            ;;
        sabrina)
            echo "core-desktop shell-dev system-monitors"
            ;;
        custom)
            echo "core-desktop shell-dev"
            ;;
    esac
}

select_profile() {
    if [[ -n "$PROFILE" ]]; then
        return 0
    fi

    local detected
    detected="$(detect_default_profile)"

    local choices=(
        "valentina - Main Laptop (i5-1135G7, 16GB, dual monitor, full FX & apps)"
        "laila     - OptiPlex Secondary (i5-8400, 24GB, Windows VM host)"
        "sabrina   - Old ASUS Lite (AMD A6-9225, 12GB, no animations/blur/daemons)"
        "custom    - Choose modules manually"
    )

    header "Select Machine Profile (detected host suggests: $detected)"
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
        elif [[ "$idx" =~ ^[1-4]$ ]]; then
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

    if $HAS_GUM; then
        local options=()
        local selected_args=()
        local mod lbl
        for mod in "${ALL_MODULES[@]}"; do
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
        for mod in "${ALL_MODULES[@]}"; do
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

# ---------------------------------------------------------------------------
# Package & stow resolution for chosen modules
# ---------------------------------------------------------------------------

build_plan() {
    PACMAN_PKGS=()
    AUR_PKGS=()
    STOW_PKGS=()

    if has_module "core-desktop"; then
        PACMAN_PKGS+=(hyprland noctalia uwsm kitty wl-clipboard sddm breeze gnome-keyring trash-cli hyprpicker ydotool bluez-utils imv mpv zathura zathura-pdf-mupdf)
        STOW_PKGS+=(hyprland noctalia uwsm kitty)
    fi
    if has_module "shell-dev"; then
        PACMAN_PKGS+=(zsh neovim git openssh bat xdg-user-dirs yazi tmux pacman-contrib reflector)
        STOW_PKGS+=(zsh nvim git ssh)
    fi
    if has_module "system-monitors"; then
        PACMAN_PKGS+=(btop fastfetch)
        STOW_PKGS+=(btop fastfetch)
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
    if ((${#PACMAN_PKGS[@]} > 0)); then
        local missing_pacman=()
        local pkg
        for pkg in "${PACMAN_PKGS[@]}"; do
            pacman -Q "$pkg" >/dev/null 2>&1 || missing_pacman+=("$pkg")
        done
        if ((${#missing_pacman[@]} > 0)); then
            info "Installing official Arch packages: ${missing_pacman[*]}"
            run_cmd sudo pacman -S --needed --noconfirm "${missing_pacman[@]}"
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
        mkdir -p "$HOME/.config/hypr" "$HOME/.config/kitty/themes"
    fi

    stow --restow --ignore="$STOW_IGNORE" --dir="$REPO_DIR" --target="$HOME" "${STOW_PKGS[@]}"

    if has_module "shell-dev" && [[ -d "$HOME/.ssh" ]]; then
        chmod 700 "$HOME/.ssh"
        [[ -f "$HOME/.ssh/config" ]] && chmod 600 "$HOME/.ssh/config"
    fi
}

# ---------------------------------------------------------------------------
# Per-module post-stow configuration
# ---------------------------------------------------------------------------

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
}

bootstrap_zsh() {
    has_module "shell-dev" || return 0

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
        if $DRY_RUN; then
            printf '[dry-run] sudo systemctl enable --now libvirtd\n'
            printf '[dry-run] sudo usermod -aG libvirt %s\n' "$USER"
        else
            sudo systemctl enable --now libvirtd
            if ! id -nG "$USER" | grep -qw libvirt; then
                sudo usermod -aG libvirt "$USER"
                info "Added $USER to libvirt group (re-login to take effect)."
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
    printf '  Profile:         %s\n' "$PROFILE"
    printf '  Modules:         %s\n' "${SELECTED_MODULES[*]}"
    printf '  Stow packages:   %s\n' "${STOW_PKGS[*]:-(none)}"
    printf '  Pacman packages: %s\n' "${PACMAN_PKGS[*]:-(none)}"
    printf '  AUR packages:    %s\n' "${AUR_PKGS[*]:-(none)}"
    printf '  Dry run:         %s\n\n' "$DRY_RUN"
}

main() {
    ((EUID != 0)) || die "Run ./setup.sh as your normal user (it invokes sudo only when needed)."
    parse_args "$@"
    bootstrap_prereqs
    select_profile
    select_modules
    build_plan
    print_summary

    if ! $DRY_RUN && ! $NON_INTERACTIVE; then
        confirm_action "Proceed with this setup?" || exit 0
    fi

    install_packages
    stow_packages
    configure_hyprland_profile
    bootstrap_zsh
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
