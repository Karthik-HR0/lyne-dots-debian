#!/bin/bash
# shellcheck disable=SC2034 # the package arrays are read by install.sh
# =============================================================================
# Theming Packages - Qt/GTK Theming (Debian)
# =============================================================================
# Packages for Qt and GTK theme configuration. Debian's names:
#   qt6ct-kde -> qt6ct (the KDE colors come with qt6ct here)
#   adw-gtk-theme -> adw-gtk3 (installed by pkg_theming_extra, from source:
#                    Debian has no package, and the shell sets the GTK theme
#                    by that name)
#   bibata-cursor-theme is in Debian's repos, so it stays in the list
# =============================================================================

THEMING_PACKAGES=(
    # GTK Theming
    "nwg-look" # GTK theme configuration for Wayland

    # Qt theme configuration (Arch: qt5ct + qt6ct-kde)
    "qt5ct" # Qt5 theme configuration
    "qt6ct" # Qt6 theme configuration

    # Themes
    "breeze"    # KDE Breeze theme
    "breeze-gtk-theme" # Arch: breeze-gtk

    # Material You color generation
    "matugen" # Generate Material You colors from wallpapers

    # Theme creation in Settings: accent colors from a wallpaper and the
    # lyne-dots wallpapers of a new theme (.data/wallpapers/generator)
    "python3-numpy"  # Wallpaper generator
    "python3-pil"    # Wallpaper generator, wallpaper color extraction
    "librsvg2-bin"   # rsvg-convert, rasterizes the generator's shapes

    # Dependencies for installing Tela from git (the default icon theme;
    # more in Settings > Icons)
    "gtk-update-icon-cache" # For updating icon cache
    "git"                   # For cloning repository

    # The default mouse cursor (Arch: AUR)
    "bibata-cursor-theme"

    # GTK apps' settings, read/written by gsettings(1)
    "libglib2.0-bin"
)

# Installed by pkg_theming_extra: adw-gtk3 (GTK3 port of libadwaita) from
# its source, since Debian has no adw-gtk-theme package. The shell sets
# "adw-gtk3" / "adw-gtk3-dark" as the GTK theme (ThemeService).
THEMING_EXTRA_PACKAGES=("adw-gtk3")

# The release asset is named adw-gtk3vX.Y.tar.xz, so the URL is looked up in
# GitHub's API (the "latest" alias only works for a fixed file name)
ADW_GTK3_API="https://api.github.com/repos/lassekongo83/adw-gtk3/releases/latest"

pkg_theming_extra() {
    # Kali ships adw-gtk3-kali (same theme folders); Debian has no package
    if pkg_installed adw-gtk3-kali ||
        [[ -d /usr/share/themes/adw-gtk3-dark || -d "$HOME/.local/share/themes/adw-gtk3-dark" ]]; then
        log_info "  adw-gtk3 already installed"
        return 0
    fi
    if [[ -n "${PKG_DRY_RUN:-}" ]]; then
        echo "[dry-run] install adw-gtk3 from its GitHub release"
        return 0
    fi
    log_step "Installing adw-gtk3 (the GTK theme the shell sets)..."
    local url themes_dir="$HOME/.local/share/themes" tmp
    url="$(curl -fsSL "$ADW_GTK3_API" 2>/dev/null | jq -r '.assets[]?.browser_download_url' 2>/dev/null | grep -m1 'adw-gtk3.*\.tar\.xz$')"
    if [[ -z "$url" ]]; then
        log_warn "  adw-gtk3's release couldn't be looked up: pick a GTK theme in nwg-look"
        return 0
    fi
    tmp="$(mktemp -d)" || return 1
    if curl -fsSL "$url" -o "$tmp/adw-gtk3.tar.xz" &&
        tar -xJf "$tmp/adw-gtk3.tar.xz" -C "$tmp" &&
        mkdir -p "$themes_dir" &&
        cp -R "$tmp"/adw-gtk3* "$themes_dir/"; then
        log_info "  adw-gtk3 installed in ${themes_dir/#$HOME/~}"
    else
        log_warn "  adw-gtk3 didn't install: pick another GTK theme in nwg-look"
    fi
    rm -rf "$tmp"
    return 0
}

# =============================================================================
# Tela Icon Theme installation via Git
# =============================================================================
install_tela_icons() {
    local TEMP_DIR
    TEMP_DIR=$(mktemp -d) || return 1
    local ICON_COLOR="blue" # Color to install (generates Tela-blue, -dark and -light)

    log_step "Installing Tela Icon Theme (${ICON_COLOR}) from Git..."

    if ! git clone --depth=1 https://github.com/vinceliuice/Tela-icon-theme.git "$TEMP_DIR/tela"; then
        log_error "Failed to clone Tela icon theme"
        rm -rf "$TEMP_DIR"
        return 1
    fi

    # Install only the blue color (generates Tela-blue, -dark and -light;
    # the shell picks -dark or -light by the theme's mode, IconService).
    # In a subshell: a failed cd must not run ./install.sh from here
    if (cd "$TEMP_DIR/tela" && ./install.sh "$ICON_COLOR"); then
        log_info "Tela-${ICON_COLOR} icon themes installed successfully!"
    else
        log_error "Failed to install Tela icon theme"
        rm -rf "$TEMP_DIR"
        return 1
    fi

    rm -rf "$TEMP_DIR"
    return 0
}

# =============================================================================
# Setup - Apply theme settings
# =============================================================================
setup_theming() {
    log_step "Applying GTK theme settings..."
    gsettings set org.gnome.desktop.interface gtk-theme "adw-gtk3-dark"
    gsettings set org.gnome.desktop.interface font-name "CaskaydiaCove Nerd Font 10"
    gsettings set org.gnome.desktop.interface color-scheme "prefer-dark"
    gsettings set org.gnome.desktop.interface icon-theme "Tela-blue-dark"
    log_info "GTK theme applied!"

    # GSettings, the default theme apps without a setting inherit and, inside
    # Hyprland, the running cursor (lyne cursor; Settings > Cursor)
    log_step "Applying the cursor theme..."
    source "$DOTFILES_DIR/.data/lyne-cli/lib/cursor.sh"
    if cursor_apply "$CURSOR_DEFAULT_THEME" "$CURSOR_DEFAULT_SIZE"; then
        log_info "Cursor: $CURSOR_DEFAULT_THEME, size $CURSOR_DEFAULT_SIZE"
    else
        log_warn "Cursor theme not applied: pick one in Settings > Cursor"
    fi

    # The default icon theme's dark version (the install starts dark) in
    # GSettings, qt6ct/qt5ct, kdeglobals and the GTK settings.ini (lyne
    # icons; Settings > Icons)
    log_step "Applying the icon theme..."
    source "$DOTFILES_DIR/.data/lyne-cli/lib/icons.sh"
    local icons
    if icons="$(icons_variant "$ICONS_DEFAULT_THEME" dark)" && icons_apply "$icons" >/dev/null; then
        log_info "Icons: $icons"
    else
        log_warn "Icon theme not applied: pick one in Settings > Icons"
    fi

    log_step "Setting up matugen..."
    mkdir -p "$HOME/.cache/matugen"
    mkdir -p "$HOME/.local/share/color-schemes"
    mkdir -p "$HOME/.config/matugen"
    ln -sf "$DOTFILES_DIR/.data/matugen/config.toml" "$HOME/.config/matugen/config.toml"
    log_info "Matugen configured!"
}
