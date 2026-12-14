# 014-install-xdg-user-dirs.sh - Install xdg-user-dirs
#
# QuickShell saves screenshots to <Pictures>/Screenshots and asks
# xdg-user-dir where the Pictures folder is (without it, ~/Pictures).

source "$DOTS_DIR/.data/lyne-cli/lib/pkg.sh" 2>/dev/null ||
    source "${BASH_SOURCE[0]%/*}/../lib/pkg.sh"

if ! command -v xdg-user-dir &>/dev/null; then
    echo "   Installing xdg-user-dirs..."
    pkg_install xdg-user-dirs || echo "   xdg-user-dirs not found. Please install it manually."
else
    echo "   xdg-user-dirs already installed, skipping"
fi
