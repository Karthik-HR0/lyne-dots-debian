#!/bin/bash
# shellcheck disable=SC2034 # the package arrays are read by install.sh
# =============================================================================
# Application Packages - Desktop Applications (Debian)
# =============================================================================
# Daily-use applications. The Arch-only names are swapped for what Debian
# ships: plasma-discover is the Flatpak store, zen-browser-bin and spotify
# come from their own apt repos (added below), qview is qimgv.
# =============================================================================

APPS_PACKAGES=(
    # File Manager
    "dolphin"                  # KDE file manager
    "dolphin-plugins"          # Dolphin plugins
    "ark"                      # Archive manager (Dolphin integration)
    "ffmpegthumbs"             # Video thumbnails for Dolphin
    "kdegraphics-thumbnailers" # Image/PDF thumbnails

    # Multimedia
    "mpv"

    # WhatsApp Web app (WhatsApp special workspace)
    "chromium"

    # Flatpak Store
    "plasma-discover" # Arch: discover

    # KDE Integration
    "breeze"        # KDE theme (for Dolphin icons)
    "kio-admin"     # KIO for root access in Dolphin
    "kde-cli-tools" # kioclient: Dolphin's "Open with" helpers (Arch: kio)
    "libkf6service-bin" # kbuildsycoca6
    "xdg-desktop-portal-kde" # KDE's own portal (file dialogs in Dolphin and Dolphin-likes)

    # Image viewer (Arch: qview)
    "qimgv"
)

# zen-browser and spotify aren't in Debian's repos. They're installed by
# install.sh from their apt repositories (both publish one), and left out
# with the "apps" category skipped.
APPS_EXTRA_PACKAGES=(
    "zen-browser"
    "spotify-client"
)

# pkg_apps_extra: Zen Browser's and Spotify's apt repositories, then their
# packages. Each is best effort: a failure only warns, the rest of the
# install goes on (the WhatsApp Web special uses Chromium, not Spotify).
pkg_apps_extra() {
    local missing=()
    pkg_installed zen-browser || missing+=(zen-browser)
    pkg_installed spotify-client || missing+=(spotify-client)
    ((${#missing[@]})) || return 0

    if [[ -n "${PKG_DRY_RUN:-}" ]]; then
        printf '[dry-run] add the Zen Browser and Spotify apt repositories, install %s\n' "${missing[*]}"
        return 0
    fi

    if pkg_missing zen-browser | grep -qx zen-browser; then
        log_step "Adding Zen Browser's apt repository..."
        sudo install -d -m 0755 /etc/apt/keyrings
        curl -fsSL https://packages.mozilla.org/apt/repo-signing-key.gpg |
            sudo tee /etc/apt/keyrings/packages.mozilla.org.asc >/dev/null &&
            echo "deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.asc] https://packages.mozilla.org/apt mozilla main" |
            sudo tee /etc/apt/sources.list.d/mozilla.list >/dev/null &&
            printf 'Package: *\nPin: origin packages.mozilla.org\nPin-Priority: 1000\n' |
            sudo tee /etc/apt/preferences.d/mozilla >/dev/null
        # zen-browser itself is not in Mozilla's repo: it comes from the
        # community one, so try both, the first that has it wins
        pkg_update
        if ! pkg_install zen-browser; then
            log_warn "zen-browser isn't in the configured repositories: install it from https://zen-browser.app later"
        fi
    fi

    if pkg_missing spotify-client | grep -qx spotify-client; then
        log_step "Adding Spotify's apt repository..."
        sudo install -d -m 0755 /etc/apt/keyrings
        curl -fsSL https://download.spotify.com/debian/pubkey_C85668DF69375001.gpg |
            sudo tee /etc/apt/keyrings/spotify.gpg >/dev/null &&
            echo "deb [signed-by=/etc/apt/keyrings/spotify.gpg] https://repository.spotify.com stable non-free" |
            sudo tee /etc/apt/sources.list.d/spotify.list >/dev/null
        pkg_update
        pkg_install spotify-client || log_warn "spotify-client didn't install: check https://www.spotify.com/download/linux/"
    fi
}
