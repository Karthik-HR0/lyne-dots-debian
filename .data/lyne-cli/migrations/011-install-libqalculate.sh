# 011-install-libqalculate.sh - Install libqalculate
#
# The QuickShell launcher has a calculator mode ("=" prefix) that runs qalc.
# This installs the missing package for existing users.

source "$DOTS_DIR/.data/lyne-cli/lib/pkg.sh" 2>/dev/null ||
    source "${BASH_SOURCE[0]%/*}/../lib/pkg.sh"

if ! command -v qalc &>/dev/null; then
    echo "   Installing qalc..."
    pkg_install qalc || echo "   qalc not found. Please install it manually."
else
    echo "   qalc already installed, skipping"
fi
