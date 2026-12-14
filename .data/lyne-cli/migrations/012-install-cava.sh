# 012-install-cava.sh - Install cava
#
# The QuickShell dashboard draws an audio visualizer around the cover in its
# Media tab, fed by cava. This installs the missing package for existing users.

source "$DOTS_DIR/.data/lyne-cli/lib/pkg.sh" 2>/dev/null ||
    source "${BASH_SOURCE[0]%/*}/../lib/pkg.sh"

if ! command -v cava &>/dev/null; then
    echo "   Installing cava..."
    pkg_install cava || echo "   cava not found. Please install it manually."
else
    echo "   cava already installed, skipping"
fi
