#!/bin/bash
# shellcheck disable=SC2034 # the package arrays are read by install.sh
# =============================================================================
# NVIDIA Packages - NVIDIA GPU Support (OPTIONAL, Debian)
# =============================================================================
# The driver depends on the kernel and the card: on Debian the current
# nvidia-driver stack (proprietary, non-free) covers Turing and newer, and
# nvidia-legacy-* branches cover older cards. .data/lyne-cli/lib/nvidia.sh
# picks and installs it; the installer's Graphics question, `./install.sh
# --packages nvidia` and `lyne nvidia install` all use it.
#
# Debian needs "contrib non-free non-free-firmware" enabled in
# /etc/apt/sources.list (they are on Kali and on Debian's installer's
# default); the helper enables them when missing, warns when it can't.
# =============================================================================

NVIDIA_PACKAGES=()
NVIDIA_EXTRA_PACKAGES=()
