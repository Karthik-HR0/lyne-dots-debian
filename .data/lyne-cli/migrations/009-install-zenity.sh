# 009-install-zenity.sh - Install zenity
#
# The QuickShell wallpaper picker uses zenity as the file picker for the
# "add" button. This installs the missing package for existing users.

source "$DOTS_DIR/.data/lyne-cli/lib/pkg.sh" 2>/dev/null ||
    source "${BASH_SOURCE[0]%/*}/../lib/pkg.sh"

if ! command -v zenity &>/dev/null; then
    echo "   Installing zenity..."
    pkg_install zenity || echo "   zenity not found. Please install it manually."
else
    echo "   zenity already installed, skipping"
fi
