#!/bin/bash
# shellcheck disable=SC2034 # the package arrays are read by install.sh
# =============================================================================
# Font Packages (Debian)
# =============================================================================
# Fonts required by the system. Debian doesn't package the Nerd Fonts
# patched fonts (ttf-cascadia-code-nerd and ttf-nerd-fonts-symbols in Arch),
# only the symbols-only fallback (fonts-nerd-symbols). The patched
# CaskaydiaCove and the full Nerd Fonts set are installed by install.sh from
# their releases (pkg_fonts_extra): the shell, kitty and Neovim use
# "CaskaydiaCove Nerd Font" by name.
# =============================================================================

FONTS_PACKAGES=(
    # Base Fonts
    "fonts-noto-core"        # Noto Sans/Serif (fallback; Arch: noto-fonts)
    "fonts-noto-cjk"         # CJK support
    "fonts-noto-color-emoji" # Emoji support

    # Nerd Fonts symbols (the patched fonts come from pkg_fonts_extra)
    "fonts-nerd-symbols"

    # Distro font the terminal configs assume
    "fonts-dejavu-core"
)

FONTS_EXTRA_PACKAGES=()

# The patched Nerd Fonts Debian doesn't ship: CaskaydiaCove (the shell's
# default font) and the general Nerd Fonts archive. Installed per user into
# ~/.local/share/fonts, which fontconfig reads, so no sudo and no package:
# the install only downloads when `fc-list` doesn't know the family yet.
FONTS_NERD_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/CascadiaCode.zip"
FONTS_NERD_FAMILY="CaskaydiaCove Nerd Font"

pkg_fonts_extra() {
    local dir="$HOME/.local/share/fonts/NerdFonts"
    if fc-list 2>/dev/null | grep -qi "$FONTS_NERD_FAMILY"; then
        log_info "  $FONTS_NERD_FAMILY already installed"
        return 0
    fi
    if [[ -n "${PKG_DRY_RUN:-}" ]]; then
        echo "[dry-run] download $FONTS_NERD_FAMILY into $dir"
        return 0
    fi
    command -v unzip >/dev/null || return 0
    log_step "Downloading $FONTS_NERD_FAMILY..."
    mkdir -p "$dir" || return 1
    local tmp
    tmp="$(mktemp -d)" || return 1
    if curl -fsSL "$FONTS_NERD_URL" -o "$tmp/nerd.zip" &&
        unzip -qo "$tmp/nerd.zip" -d "$dir"; then
        fc-cache -f "$dir" >/dev/null 2>&1 || true
        log_info "  $FONTS_NERD_FAMILY installed in ${dir/#$HOME/~}"
    else
        log_warn "  Couldn't download $FONTS_NERD_FAMILY: the shell falls back to the default font (Settings › Appearance)"
    fi
    rm -rf "$tmp"
    return 0
}
