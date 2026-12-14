#!/bin/bash
# shellcheck disable=SC2034 # the package arrays are read by install.sh
# =============================================================================
# QuickShell Packages - QuickShell Bar/Shell (Debian)
# =============================================================================
# Packages required for QuickShell to work. Debian's quickshell package
# (version 0.3.x) brings the binary; the QML modules it imports are split
# into qt6-declarative's qml6-module-* packages and have to be listed.
# mpvpaper isn't packaged: install.sh builds it from source (pkg_quickshell_extra).
# =============================================================================

QUICKSHELL_PACKAGES=(
    # Qt6 runtime
    "qt6-base-dev" # Arch: qt6-base; the qml modules below are separate here
    "qt6-declarative-dev" # QML runtime and the qml6 modules
    "qt6-wayland"
    "qt6-svg-plugins"          # SVG icons (Arch: qt6-svg)
    "qt6-image-formats-plugins" # JPEG/WebP and friends (Arch: qt6-imageformats)
    "qt6-qpa-plugins"          # Wayland platform plugin
    "qt6-l10n-tools"           # translations the shell's dialogs use

    # The QML modules the shell imports (QtQuick.*, Qt.labs.*)
    "qml6-module-qtquick"
    "qml6-module-qtquick-controls"
    "qml6-module-qtquick-layouts"
    "qml6-module-qtquick-window"
    "qml6-module-qtquick-templates"
    "qml6-module-qtquick-shapes"
    "qml6-module-qtquick-effects"
    "qml6-module-qtquick-dialogs"
    "qml6-module-qtquick-particles"
    "qml6-module-qtqml"
    "qml6-module-qtqml-models"
    "qml6-module-qtqml-workerscript"
    "qml6-module-qt-labs-platform"
    "qml6-module-qt-labs-folderlistmodel"
    "qml6-module-qt-labs-settings"
    "qml6-module-qtnetwork"

    # The shell itself (Arch: quickshell-git)
    "quickshell"

    # Dialogs
    "zenity" # File picker for adding wallpapers

    # Video wallpapers: posters, and scaling large ones down when added
    # (mpvpaper plays them, built by pkg_quickshell_extra)
    "ffmpeg"
    "mpv"

    # Bluetooth pairing agent (scripts/bluetooth-agent.py)
    "python3-dbus"
    "python3-gi"

    # Settings › About / the GPU line
    "pciutils" # lspci

    # System monitor: Mission Center isn't in Debian, Plasma System Monitor
    # is the closest (the System tab opens it)
    "plasma-systemmonitor"

    # Launcher
    "qalc" # Arch: libqalculate; qalc is the command line tool here

    # Dashboard
    "cava"    # Audio visualizer around the cover in the Media tab
    "udisks2" # udisksctl: ejects removable drives in the Storage tab

    # Brightness
    "ddcutil" # External monitor brightness over DDC/CI (needs i2c-dev)

    # Screenshot
    "tesseract-ocr"     # OCR: copies the text in a screenshot selection
    "tesseract-ocr-eng" # English for tesseract
    "tesseract-ocr-por" # Portuguese for tesseract
    "swappy"            # The "edit" screenshot action (satty isn't packaged)

    # Wallpapers: posters of videos, thumbnails
    "libimage-exiftool-perl"
)

# Built from source by pkg_quickshell_extra: mpvpaper (Arch: AUR)
QUICKSHELL_EXTRA_PACKAGES=("mpvpaper")

# mpvpaper from GitHub, when Debian has no package for it. Its build needs
# meson, ninja and libmpv's headers; the binary goes into ~/.local/bin (the
# session's PATH starts with it), so no sudo. Skipped when it's already
# there or Debian grew a package for it.
MPVPAPER_URL="https://github.com/GhostNaN/mpvpaper.git"
MPVPAPER_BUILD_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/lyne/mpvpaper"

pkg_quickshell_extra() {
    if pkg_have_cmd mpvpaper || pkg_installed mpvpaper; then
        log_info "  mpvpaper already installed"
        return 0
    fi
    if [[ -n "${PKG_DRY_RUN:-}" ]]; then
        echo "[dry-run] build mpvpaper from $MPVPAPER_URL into ~/.local/bin"
        return 0
    fi
    log_step "Building mpvpaper from source..."
    local builddeps=(build-essential meson ninja-build git libmpv-dev libwayland-dev
        wayland-protocols libegl-dev libwayland-egl-backend-dev pkg-config)
    # apt-get install only what's missing; a failure only warns
    pkg_install "${builddeps[@]}" || {
        log_warn "  mpvpaper's build dependencies didn't install: video wallpapers show their poster"
        return 0
    }
    rm -rf "$MPVPAPER_BUILD_DIR"
    mkdir -p "$(dirname "$MPVPAPER_BUILD_DIR")" || return 1
    if ! GIT_TERMINAL_PROMPT=0 git clone -q --depth 1 "$MPVPAPER_URL" "$MPVPAPER_BUILD_DIR"; then
        log_warn "  couldn't clone mpvpaper: video wallpapers show their poster"
        return 0
    fi
    if ! (cd "$MPVPAPER_BUILD_DIR" && meson setup build --prefix="$HOME/.local" >/dev/null &&
        ninja -C build >/dev/null && ninja -C build install >/dev/null); then
        log_warn "  mpvpaper didn't build: video wallpapers show their poster"
        return 0
    fi
    log_info "  mpvpaper installed in ~/.local/bin"
    rm -rf "$MPVPAPER_BUILD_DIR"
    return 0
}
