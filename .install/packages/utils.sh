#!/bin/bash
# shellcheck disable=SC2034 # the package arrays are read by install.sh
# =============================================================================
# Utility Packages - System Utilities & Tools (Debian)
# =============================================================================
# System tools and utilities. Debian split some Arch names: libnotify-bin is
# notify-send, network-manager is NetworkManager, and the Bluetooth tools
# (bluetoothctl) come with bluez, not a separate bluez-utils.
# =============================================================================

UTILS_PACKAGES=(
    # Clipboard
    "wl-clipboard" # Wayland clipboard (wl-copy, wl-paste)
    "cliphist"     # Clipboard history manager

    # Media Control
    "playerctl" # Media player controller

    # JSON Processing
    "jq" # JSON processor

    # Calculator
    "bc" # Calculator (used by scripts)

    # Notifications (Arch: libnotify)
    "libnotify-bin" # notify-send

    # Network
    "network-manager" # Network management

    # Bluetooth: bluetoothctl and friends are in bluez here
    "bluez"

    # Audio
    "pipewire"       # Audio server
    "pipewire-pulse" # PulseAudio compatibility
    "pipewire-alsa"  # ALSA compatibility
    "wireplumber"    # Session manager
    "pavucontrol"    # Volume control

    # Brightness
    "brightnessctl" # Brightness control

    # Screenshot
    "grim"  # Screenshot utility
    "slurp" # Region selection

    # Image Processing
    "imagemagick" # Image manipulation

    # Flatpak
    "flatpak" # Flatpak

    # Polkit (the agent in core talks to it) and the user D-Bus session
    # the shell's services live on
    "polkitd"
    "dbus-user-session"

    # i2c: what ddcutil needs to reach external monitors (Arch: part of
    # systemd/hwdata)
    "i2c-tools"
)

UTILS_EXTRA_PACKAGES=()
