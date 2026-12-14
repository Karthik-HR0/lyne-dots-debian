# Setup matugen, switch GTK to adw-gtk3-dark, configure Qt color scheme path

source "$DOTS_DIR/.data/lyne-cli/lib/pkg.sh" 2>/dev/null ||
    source "${BASH_SOURCE[0]%/*}/../lib/pkg.sh"

fail() {
    echo -e "\e[1;31m   Error: $1\e[0m"
    exit 1
}
# Install packages if missing
if ! command -v matugen &>/dev/null; then
    echo "   Installing matugen..."
    pkg_install matugen || fail "failed to install matugen"
fi

# adw-gtk3 has no Debian package: the theming category downloads its release
# (pkg_theming_extra). Here, the release is unpacked straight into the user's
# themes folder
if [[ ! -d /usr/share/themes/adw-gtk3-dark && ! -d "$HOME/.local/share/themes/adw-gtk3-dark" ]]; then
    echo "   Installing adw-gtk3..."
    source "$DOTS_DIR/.install/packages/theming.sh"
    PKG_DRY_RUN= pkg_theming_extra || fail "failed to install adw-gtk3"
fi

# Create required directories
mkdir -p "$HOME/.cache/matugen"
mkdir -p "$HOME/.local/share/color-schemes"
mkdir -p "$HOME/.config/matugen"

# Symlink matugen config
ln -sf "$DOTS_DIR/.data/matugen/config.toml" "$HOME/.config/matugen/config.toml"

# Update GTK theme via gsettings
gsettings set org.gnome.desktop.interface gtk-theme "adw-gtk3-dark" 2>/dev/null || true

# Re-stow theming to pick up new files (gtk.css, updated settings.ini)
cd "$DOTS_DIR" && stow -R theming

# Sync state.json to pick up new theme.mode default
source "$DOTS_DIR/.data/lyne-cli/lib/sync-state.sh"

echo "   Matugen + GTK/Qt dynamic theming configured"
