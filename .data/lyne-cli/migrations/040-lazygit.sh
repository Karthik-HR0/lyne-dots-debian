# 040-lazygit.sh - lazygit with the editor packages
#
# Neovim's <leader>lg / <leader>gl (Snacks' lazygit) and tmux's prefix + G
# open lazygit, which no package list installed. It comes with the editor
# category now: installed when Neovim is (that category's main package) and
# lazygit is missing.

source "$DOTS_DIR/.data/lyne-cli/lib/pkg.sh" 2>/dev/null ||
    source "${BASH_SOURCE[0]%/*}/../lib/pkg.sh"

if pkg_installed neovim; then
    if pkg_installed lazygit; then
        echo "   lazygit already installed, skipping"
    else
        echo "   Installing lazygit..."
        pkg_install lazygit
    fi
elif { pkg_installed neovim || command -v nvim &>/dev/null; } && ! command -v lazygit &>/dev/null; then
    echo "   lazygit not found. Please install it manually (Neovim's <leader>lg and tmux's prefix + G open it)."
fi
