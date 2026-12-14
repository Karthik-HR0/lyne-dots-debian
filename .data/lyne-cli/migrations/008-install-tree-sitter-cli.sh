# 008-install-tree-sitter-cli.sh - Install tree-sitter-cli
#
# nvim-treesitter now shells out to the `tree-sitter` CLI binary to build
# parsers ("tree-sitter build"). The `tree-sitter` pacman package only ships
# the runtime library, not the CLI, so this installs the missing package
# for existing users.

source "$DOTS_DIR/.data/lyne-cli/lib/pkg.sh" 2>/dev/null ||
    source "${BASH_SOURCE[0]%/*}/../lib/pkg.sh"

if ! command -v tree-sitter &>/dev/null; then
    echo "   Installing tree-sitter-cli..."
    pkg_install tree-sitter-cli || echo "   tree-sitter-cli not found. Please install it manually."
else
    echo "   tree-sitter already installed, skipping"
fi
