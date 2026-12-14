#!/bin/bash
# shellcheck disable=SC2034 # the package arrays are read by install.sh
# =============================================================================
# Core Packages - Window Manager & Session (Debian)
# =============================================================================
# Essential packages for the Hyprland environment to work. Every name is a
# Debian/Ubuntu/Kali one (apt); the Arch name it replaces is in the comment
# when the two differ.
# =============================================================================

CORE_PACKAGES=(
    # Window Manager
    "hyprland" # Tiling Wayland compositor

    # Session Management
    "uwsm" # Universal Wayland Session Manager

    # Polkit agent (password prompts; started by hypr/conf/autostart.lua)
    # (Arch: polkit-kde-agent)
    "polkit-kde-agent-1"
    # KDE apps' service cache (kbuildsycoca6, the autostart entry)
    "libkf6service-bin"

    # Default terminal (Super+Enter, Settings › System › Apps); its config
    # comes with the terminal category
    "kitty"

    # XDG & Portal
    "xdg-desktop-portal-hyprland" # Portal for Hyprland
    "xdg-desktop-portal-gtk"      # Portal for Gtk
    "xdg-user-dirs-gtk"           # For default files
    "xdg-user-dirs"               # Finds the Pictures folder
    "xdg-utils"                   # XDG utilities

    # XWayland, so X11 apps (Spotify, games) open
    "xwayland"

    # Qt platforms the shell and its apps sit on
    "qt6-wayland"
    "qtwayland5"

    # Hyprland's blue light filter
    "hyprsunset"
)

# Packages with no Debian package, installed by pkg_core_extra below:
#   awww  - the Wayland wallpaper daemon the shell draws the wallpaper with
#           (WallpaperService, scripts/wallpaper-set.sh, wallpaper-boot.sh);
#           Arch has it in the AUR, Debian doesn't package it at all
CORE_EXTRA_PACKAGES=("awww")

# awww (Arch: awww, from the AUR) is the fork of swww that lives on Codeberg.
# Built from source with cargo into ~/.local/bin, which the session's PATH
# starts with: no sudo and no packaged Rust. Skipped when it's already there
# (a past build, a package of the user's).
AWWW_REPO="https://codeberg.org/LGFae/awww.git"
AWWW_BUILD_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/lyne/awww"

pkg_core_extra() {
    if pkg_have_cmd awww && pkg_have_cmd awww-daemon; then
        log_info "  awww already installed"
        return 0
    fi
    if [[ -n "${PKG_DRY_RUN:-}" ]]; then
        echo "[dry-run] build awww from $AWWW_REPO into ~/.local/bin"
        return 0
    fi
    log_step "Building awww (the wallpaper daemon) from source..."
    # Rust and the Wayland/LZ4 headers its build needs; a failure only warns
    pkg_install build-essential cargo pkg-config liblz4-dev libwayland-dev \
        libxkbcommon-dev clang || {
        log_warn "  awww's build dependencies didn't install: install awww later (https://codeberg.org/LGFae/awww)"
        return 0
    }
    rm -rf "$AWWW_BUILD_DIR"
    mkdir -p "$(dirname "$AWWW_BUILD_DIR")" || return 1
    if ! GIT_TERMINAL_PROMPT=0 timeout 300 git clone -q --depth 1 "$AWWW_REPO" "$AWWW_BUILD_DIR"; then
        log_warn "  couldn't clone awww: install it later (https://codeberg.org/LGFae/awww)"
        return 0
    fi
    # A distro cargo may be older than awww's MSRV (1.89): the build says so
    if ! (cd "$AWWW_BUILD_DIR" && cargo build --release --locked); then
        log_warn "  awww didn't build (a Rust toolchain older than 1.89?): install it later (https://codeberg.org/LGFae/awww)"
        rm -rf "$AWWW_BUILD_DIR"
        return 0
    fi
    mkdir -p "$HOME/.local/bin" || return 1
    install -m 0755 "$AWWW_BUILD_DIR/target/release/awww" \
        "$AWWW_BUILD_DIR/target/release/awww-daemon" "$HOME/.local/bin/" ||
        {
            log_warn "  couldn't install awww into ~/.local/bin"
            return 0
        }
    log_info "  awww installed in ~/.local/bin"
    rm -rf "$AWWW_BUILD_DIR"
    return 0
}
