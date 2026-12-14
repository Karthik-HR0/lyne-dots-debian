# 044-qt5ct-bibata.sh - Plain qt5ct, and the Bibata cursor a new install missed
#
# qt5ct-kde needs KF5's qqc2-desktop-style5 and kirigami2, which left the
# Arch repos and no longer build from the AUR: on a new Arch install the
# theming packages' AUR batch stopped there and took bibata-cursor-theme down
# with it. On Debian both are apt packages and the theming category installs
# them; this only fills them in where the theming packages are (qt6ct) and
# they're missing.

source "$DOTS_DIR/.data/lyne-cli/lib/pkg.sh" 2>/dev/null ||
    source "${BASH_SOURCE[0]%/*}/../lib/pkg.sh"

# qt5ct and bibata-cursor-theme are both Debian packages: install what the
# theming category would have (qt5ct and the cursor), nothing more
if pkg_installed qt6ct; then
    if pkg_installed qt5ct; then
        echo "   qt5ct already installed, skipping"
    else
        echo "   Installing qt5ct..."
        pkg_install qt5ct
    fi

    if pkg_installed bibata-cursor-theme; then
        echo "   bibata-cursor-theme already installed, skipping"
    else
        echo "   Installing bibata-cursor-theme..."
        pkg_install bibata-cursor-theme ||
            echo "   Bibata didn't install: pick a cursor in Settings > Cursor"
    fi
fi
