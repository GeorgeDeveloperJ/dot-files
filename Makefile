SHELL := /usr/bin/env bash
.DEFAULT_GOAL := help

REPO_DIR := $(patsubst %/,%,$(dir $(abspath $(lastword $(MAKEFILE_LIST)))))
BACKUP_ROOT := $(or $(XDG_STATE_HOME),$(HOME)/.local/state)/dotfiles-backups
STOW_IGNORE := (current\.lua|overrides\.lua|user\.lua)$$

HOST_RAW := $(shell hostnamectl --static 2>/dev/null || uname -n 2>/dev/null || echo valentina)
HOST_LC := $(shell printf '%s' "$(HOST_RAW)" | tr '[:upper:]' '[:lower:]')

ifeq ($(patsubst laila%,,$(HOST_LC)),)
    DETECTED_PROFILE := laila
else ifeq ($(patsubst sabrina%,,$(HOST_LC)),)
    DETECTED_PROFILE := sabrina
else
    DETECTED_PROFILE := valentina
endif

PROFILE ?= $(DETECTED_PROFILE)

ifeq ($(PROFILE),sabrina)
    STOW_PKGS := hyprland noctalia uwsm kitty zsh nvim git ssh btop fastfetch
else ifeq ($(PROFILE),laila)
    STOW_PKGS := hyprland noctalia uwsm kitty zsh nvim git ssh btop fastfetch cava
else ifeq ($(PROFILE),valentina)
    STOW_PKGS := hyprland noctalia uwsm kitty zsh nvim git ssh btop fastfetch cava
else
    $(error Invalid PROFILE '$(PROFILE)'. Choose: valentina, laila, or sabrina)
endif

.PHONY: help update sync pull stow overrides check reload noctalia-export noctalia-reset-state setup dry-run

help:
	@printf "Dotfiles Makefile (detected profile: %s)\n\n" "$(PROFILE)"
	@printf "Usage:\n"
	@printf "  make update               Pull latest changes, restow, sync overrides, validate & reload\n"
	@printf "  make sync                 Alias for 'make update'\n"
	@printf "  make pull                 Git pull (--rebase --autostash)\n"
	@printf "  make stow                 Restow dotfiles for PROFILE=%s\n" "$(PROFILE)"
	@printf "  make overrides            Sync profiles/%s/overrides.lua -> ~/.config/hypr/overrides.lua\n" "$(PROFILE)"
	@printf "  make check                Validate Hyprland and Noctalia configs\n"
	@printf "  make reload               Reload running Noctalia and Hyprland instances\n"
	@printf "  make noctalia-export      Export merged Noctalia UI config into repo settings.toml\n"
	@printf "  make noctalia-reset-state Back up & clear ~/.local/state/noctalia/settings.toml GUI overrides\n"
	@printf "  make setup                Run full ./setup.sh --profile %s --non-interactive\n" "$(PROFILE)"
	@printf "  make dry-run              Run ./setup.sh --profile %s --dry-run\n\n" "$(PROFILE)"
	@printf "Override profile on any target with PROFILE=<valentina|laila|sabrina>\n"

update: pull stow overrides check reload

sync: update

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
	@mkdir -p "$(HOME)/.config/hypr" "$(HOME)/.config/kitty/themes" 2>/dev/null || true
	@echo ":: Stowing packages for $(PROFILE): $(STOW_PKGS)"
	stow --restow --ignore='$(STOW_IGNORE)' --dir="$(REPO_DIR)" --target="$(HOME)" $(STOW_PKGS)
	@if [[ -d "$(HOME)/.ssh" ]]; then \
		chmod 700 "$(HOME)/.ssh" 2>/dev/null || true; \
		[[ -f "$(HOME)/.ssh/config" ]] && chmod 600 "$(HOME)/.ssh/config" 2>/dev/null || true; \
	fi
	@[[ -e "$(HOME)/.config/hypr/noctalia.lua" ]] || cp "$(REPO_DIR)/profiles/shared/noctalia.lua" "$(HOME)/.config/hypr/noctalia.lua"
	@[[ -e "$(HOME)/.config/kitty/themes/noctalia.conf" ]] || cp "$(REPO_DIR)/profiles/shared/kitty-noctalia.conf" "$(HOME)/.config/kitty/themes/noctalia.conf"

overrides:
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
