SHELL := /usr/bin/env bash
.DEFAULT_GOAL := help

REPO_DIR := $(patsubst %/,%,$(dir $(abspath $(lastword $(MAKEFILE_LIST)))))
BACKUP_ROOT := $(or $(XDG_STATE_HOME),$(HOME)/.local/state)/dotfiles-backups
STOW_IGNORE := (current\.lua|overrides\.lua|user\.lua)$$

HOST_RAW := $(shell hostnamectl --static 2>/dev/null || uname -n 2>/dev/null || echo server)
HOST_LC := $(shell printf '%s' "$(HOST_RAW)" | tr '[:upper:]' '[:lower:]')
IS_PVE := $(shell test -d /etc/pve && echo 1 || echo 0)
HAS_APT := $(shell command -v apt-get >/dev/null 2>&1 && echo 1 || echo 0)
HAS_PACMAN := $(shell command -v pacman >/dev/null 2>&1 && echo 1 || echo 0)

ifeq ($(IS_PVE),1)
    DETECTED_PROFILE := proxmox
else ifeq ($(patsubst laila%,,$(HOST_LC)),)
    DETECTED_PROFILE := proxmox
else ifeq ($(patsubst valentina%,,$(HOST_LC)),)
    DETECTED_PROFILE := valentina
else ifeq ($(HAS_APT),1)
    DETECTED_PROFILE := server
else ifeq ($(HAS_PACMAN),1)
    DETECTED_PROFILE := valentina
else
    DETECTED_PROFILE := server
endif

PROFILE ?= $(DETECTED_PROFILE)
SERVERS ?= homelab sabrina laila-pve dev-agents kraken-apps

ifeq ($(PROFILE),valentina)
    STOW_PKGS := hyprland noctalia uwsm kitty zsh git tmux nvim ssh btop bottom fastfetch cava
    UPDATE_DEPS := pull stow overrides check reload
else ifeq ($(PROFILE),server)
    STOW_PKGS := zsh git tmux nvim ssh btop fastfetch-server
    UPDATE_DEPS := pull stow
else ifeq ($(PROFILE),proxmox)
    STOW_PKGS := zsh git tmux btop fastfetch-server
    UPDATE_DEPS := pull stow
else
    $(error Invalid PROFILE '$(PROFILE)'. Choose: valentina, server, or proxmox)
endif

.PHONY: help update sync sync-servers pull stow overrides check reload noctalia-export noctalia-reset-state setup dry-run

help:
	@printf "Dotfiles Makefile (detected profile: %s)\n\n" "$(PROFILE)"
	@printf "Usage:\n"
	@printf "  make update               Update this host (%s)\n" "$(UPDATE_DEPS)"
	@printf "  make sync                 Alias for 'make update'\n"
	@printf "  make sync-servers         Run 'make update' across SERVERS=\"%s\"\n" "$(SERVERS)"
	@printf "  make pull                 Git pull (--rebase --autostash)\n"
	@printf "  make stow                 Restow dotfiles for PROFILE=%s (%s)\n" "$(PROFILE)" "$(STOW_PKGS)"
	@printf "  make overrides            Sync profiles/valentina/overrides.lua (valentina only)\n"
	@printf "  make check                Validate Hyprland and Noctalia configs\n"
	@printf "  make reload               Reload running Noctalia and Hyprland instances\n"
	@printf "  make noctalia-export      Export merged Noctalia UI config into repo settings.toml\n"
	@printf "  make noctalia-reset-state Back up & clear ~/.local/state/noctalia/settings.toml GUI overrides\n"
	@printf "  make setup                Run full ./setup.sh --profile %s --non-interactive\n" "$(PROFILE)"
	@printf "  make dry-run              Run ./setup.sh --profile %s --dry-run\n\n" "$(PROFILE)"
	@printf "Override profile on any target with PROFILE=<valentina|server|proxmox>\n"

update: $(UPDATE_DEPS)

sync: update

sync-servers:
	@failed=(); \
	for host in $(SERVERS); do \
		echo ""; \
		echo "=== Syncing $$host ==="; \
		if [[ "$(HOST_LC)" == "$$host" || "$(HOST_LC)" == "$$host."* ]]; then \
			if ! $(MAKE) --no-print-directory update; then \
				failed+=("$$host"); \
			fi; \
		else \
			if ! ssh -o ConnectTimeout=5 -o BatchMode=yes "$$host" \
				'if [ -d "$$HOME/.dotfiles" ]; then make -C "$$HOME/.dotfiles" update; else echo ":: Skipping ($$HOME/.dotfiles not found on '"$$host"')"; fi'; then \
				failed+=("$$host"); \
			fi; \
		fi; \
	done; \
	echo ""; \
	if (( $${#failed[@]} > 0 )); then \
		echo "!! Sync finished with failures on: $${failed[*]}" >&2; \
		exit 1; \
	else \
		echo ":: All servers synced successfully."; \
	fi

pull:
	@if ! git -C "$(REPO_DIR)" diff --quiet -- noctalia/.config/noctalia/settings.toml 2>/dev/null \
	   && git -C "$(REPO_DIR)" diff --cached --quiet -- noctalia/.config/noctalia/settings.toml 2>/dev/null; then \
		echo ":: Resetting local Noctalia runtime drift in settings.toml before pull"; \
		git -C "$(REPO_DIR)" checkout -- noctalia/.config/noctalia/settings.toml; \
	fi
	git -C "$(REPO_DIR)" pull --rebase --autostash

stow:
	@backup_dir="$(BACKUP_ROOT)/$$(date +%Y%m%d-%H%M%S)"; \
	backed_up=false; \
	for pkg in $(STOW_PKGS); do \
		[[ -d "$(REPO_DIR)/$$pkg" ]] || continue; \
		while IFS= read -r -d '' src; do \
			rel="$${src#"$(REPO_DIR)/$$pkg/"}"; \
			[[ "$$rel" =~ (current\.lua|overrides\.lua|user\.lua)$$ ]] && continue; \
			dst="$(HOME)/$$rel"; \
			if [[ -e "$$dst" || -L "$$dst" ]]; then \
				resolved="$$(readlink -f -- "$$dst" 2>/dev/null || true)"; \
				[[ "$$resolved" == "$(REPO_DIR)/$$pkg/$$rel" ]] && continue; \
				if ! $$backed_up; then \
					echo ":: Backing up conflicting files to $$backup_dir"; \
					backed_up=true; \
				fi; \
				mkdir -p "$$(dirname -- "$$backup_dir/$$rel")"; \
				mv "$$dst" "$$backup_dir/$$rel"; \
			fi; \
		done < <(find "$(REPO_DIR)/$$pkg" -mindepth 1 \( -type f -o -type l \) -print0); \
	done
ifeq ($(PROFILE),valentina)
	@mkdir -p "$(HOME)/.config/hypr" "$(HOME)/.config/kitty/themes" "$(HOME)/.config/cava/themes" 2>/dev/null || true
endif
	@echo ":: Stowing packages for $(PROFILE): $(STOW_PKGS)"
	stow --restow --ignore='$(STOW_IGNORE)' --dir="$(REPO_DIR)" --target="$(HOME)" $(STOW_PKGS)
ifneq ($(filter ssh,$(STOW_PKGS)),)
	@if [[ -d "$(HOME)/.ssh" ]]; then \
		chmod 700 "$(HOME)/.ssh" 2>/dev/null || true; \
		[[ -f "$(HOME)/.ssh/config" ]] && chmod 600 "$(HOME)/.ssh/config" 2>/dev/null || true; \
	fi
endif
ifeq ($(PROFILE),valentina)
	@[[ -e "$(HOME)/.config/hypr/noctalia.lua" ]] || cp "$(REPO_DIR)/profiles/shared/noctalia.lua" "$(HOME)/.config/hypr/noctalia.lua"
	@[[ -e "$(HOME)/.config/kitty/themes/noctalia.conf" ]] || cp "$(REPO_DIR)/profiles/shared/kitty-noctalia.conf" "$(HOME)/.config/kitty/themes/noctalia.conf"
	@[[ -e "$(HOME)/.config/cava/themes/noctalia" ]] || cp "$(REPO_DIR)/profiles/shared/cava-noctalia" "$(HOME)/.config/cava/themes/noctalia"
endif

overrides:
ifneq ($(PROFILE),valentina)
	@echo ":: Skipping Hyprland overrides (not used for PROFILE=$(PROFILE))."
else
	@src="$(REPO_DIR)/profiles/$(PROFILE)/overrides.lua"; \
	dst="$(HOME)/.config/hypr/overrides.lua"; \
	[[ -d "$(HOME)/.config/hypr" ]] || mkdir -p "$(HOME)/.config/hypr"; \
	if [[ -L "$$dst" ]]; then \
		rm -f "$$dst"; \
		cp "$$src" "$$dst"; \
		echo ":: Replaced symlinked overrides.lua with $(PROFILE) copy."; \
	elif [[ -f "$$dst" ]]; then \
		if ! cmp -s "$$src" "$$dst"; then \
			bdir="$(BACKUP_ROOT)/overrides-$$(date +%Y%m%d-%H%M%S)"; \
			mkdir -p "$$bdir"; \
			cp "$$dst" "$$bdir/overrides.lua"; \
			cp "$$src" "$$dst"; \
			echo ":: Updated $$dst from $(PROFILE) profile (backup in $$bdir/overrides.lua)."; \
		else \
			echo ":: $$dst is already up to date with $(PROFILE) profile."; \
		fi; \
	else \
		cp "$$src" "$$dst"; \
		echo ":: Installed $$dst from $(PROFILE) profile."; \
	fi; \
	[[ -L "$(HOME)/.config/hypr/user.lua" ]] && rm -f "$(HOME)/.config/hypr/user.lua" || true; \
	[[ -e "$(HOME)/.config/hypr/user.lua" ]] || touch "$(HOME)/.config/hypr/user.lua"
endif

check:
	@if command -v Hyprland >/dev/null 2>&1 && [[ -f "$(HOME)/.config/hypr/hyprland.lua" ]]; then \
		Hyprland --verify-config -c "$(HOME)/.config/hypr/hyprland.lua"; \
	fi
	@if command -v noctalia >/dev/null 2>&1 && [[ -f "$(REPO_DIR)/noctalia/.config/noctalia/settings.toml" ]]; then \
		noctalia config validate "$(REPO_DIR)/noctalia/.config/noctalia/settings.toml"; \
	fi

reload:
	@if command -v noctalia >/dev/null 2>&1; then \
		noctalia msg config-reload >/dev/null 2>&1 && echo ":: Reloaded Noctalia config." || echo ":: Noctalia IPC not reachable (file watcher reloads automatically if running)."; \
	fi
	@if command -v hyprctl >/dev/null 2>&1; then \
		hyprctl reload >/dev/null 2>&1 && echo ":: Reloaded Hyprland config." || true; \
	fi

noctalia-export:
	noctalia config export merged --credentials omit > "$(REPO_DIR)/noctalia/.config/noctalia/settings.toml"
	noctalia config validate "$(REPO_DIR)/noctalia/.config/noctalia/settings.toml"

noctalia-reset-state:
	@state_file="$${XDG_STATE_HOME:-$(HOME)/.local/state}/noctalia/settings.toml"; \
	if [[ -f "$$state_file" ]]; then \
		bdir="$(BACKUP_ROOT)/noctalia-state-$$(date +%Y%m%d-%H%M%S)"; \
		mkdir -p "$$bdir"; \
		mv "$$state_file" "$$bdir/settings.toml"; \
		echo ":: Moved Noctalia state overrides to $$bdir/settings.toml."; \
	else \
		echo ":: No Noctalia state overrides found at $$state_file."; \
	fi
	@$(MAKE) --no-print-directory reload

setup:
	"$(REPO_DIR)/setup.sh" --profile "$(PROFILE)" --non-interactive

dry-run:
	"$(REPO_DIR)/setup.sh" --profile "$(PROFILE)" --non-interactive --dry-run
