#!/bin/bash
# shellcheck disable=SC2034 # the package arrays are read by install.sh
# =============================================================================
# Editor Packages - Text Editors & Development Tools (Debian)
# =============================================================================
# Packages for text editing and development. Names are the Debian ones:
# fd-find installs the `fdfind` command (a link to `fd` is made by the
# installer, the Neovim config expects `fd`), and tree-sitter-cli is the
# Debian package (Arch: tree-sitter-cli too).
# =============================================================================

EDITOR_PACKAGES=(
    # Editor
    "neovim" # Modern Vim-based text editor

    # Build tools (for Neovim plugins)
    "build-essential" # gcc, make and the headers
    "unzip"
    "unrar-free" # Arch: unrar
    "ripgrep"    # Fast grep (for Telescope)
    "fd-find"    # Fast find, as fdfind (for Telescope)
    "ffmpeg"     # Multimedia framework
    "tree-sitter-cli" # Required by nvim-treesitter to build parsers
    "lazygit"    # Git TUI (Neovim's <leader>lg, tmux's prefix + G)

    # Node.js (for LSPs)
    "nodejs"
    "npm"
)

EDITOR_EXTRA_PACKAGES=()
