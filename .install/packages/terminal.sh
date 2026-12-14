#!/bin/bash
# shellcheck disable=SC2034 # the package arrays are read by install.sh
# =============================================================================
# Terminal Packages - Terminal Emulators & Shells (Debian)
# =============================================================================
# Packages for terminal, shells and multiplexers. Kitty itself is in core
# (the default terminal); its config is linked with this category.
# =============================================================================

TERMINAL_PACKAGES=(
    # Shell
    "zsh" # Z Shell

    # Multiplexer
    "tmux" # Terminal multiplexer

    # System Info
    "fastfetch" # Fast system info display
)

TERMINAL_EXTRA_PACKAGES=()
