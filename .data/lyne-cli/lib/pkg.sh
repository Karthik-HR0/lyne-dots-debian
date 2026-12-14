#!/bin/bash
# =============================================================================
# pkg.sh - Packages on a Debian-based system (apt, dpkg)
# =============================================================================
# The Arch version of lyne-dots talks to pacman (and an AUR helper) in a
# dozen places. This fork keeps those places, but every one of them goes
# through the helpers below, so the package manager lives in one file:
#
#   pkg_installed NAME...     0 when every one is installed (dpkg knows it)
#   pkg_missing NAME...       the ones that aren't, one per line
#   pkg_install NAME...       apt-get install -y, only what's missing
#   pkg_update                apt-get update
#   pkg_upgrade               apt-get upgrade -y (a plain upgrade, no new deps)
#   pkg_full_upgrade          apt-get full-upgrade -y (dist-upgrade)
#   pkg_remove NAME...        apt-get remove -y
#   pkg_owner PATH            the package that owns PATH ("" when none)
#   pkg_count                 how many packages are installed
#   pkg_is_debian             0 on a Debian-based system (/etc/debian_version)
#   pkg_arch                  amd64, arm64... (what multiarch cares about)
#
# The sudo is asked for once by the installer (a background keepalive) and
# by the lyne CLI before a command that installs; every helper here just
# runs apt-get, so those caches do the asking.
#
# Usage: source this file. PKG_APT_OPTS adds options to every apt-get call
# (the tests and the dry run use it), PKG_DRY_RUN=1 only prints.
# =============================================================================

PKG_APT_OPTS=${PKG_APT_OPTS:-}
# Never a debconf prompt behind a progress screen
PKG_ENV="DEBIAN_FRONTEND=noninteractive"

pkg_is_debian() {
    [[ -f /etc/debian_version ]]
}

pkg_arch() {
    dpkg --print-architecture 2>/dev/null
}

# One name per call: dpkg-query is cheap, and a virtual package that is
# satisfied shows as installed through its provider (apt-cache policy would
# say (none) for the meta name)
pkg_installed() {
    local name status
    for name in "$@"; do
        status="$(dpkg-query -W -f='${Status}' "$name" 2>/dev/null)" || return 1
        [[ "$status" == *"install ok installed"* ]] || return 1
    done
    return 0
}

pkg_missing() {
    local name
    for name in "$@"; do
        pkg_installed "$name" || printf '%s\n' "$name"
    done
}

# pkg_install NAME...: apt-get update once per run, then only what's missing
# (Recorded in PKG_UPDATED so a category after another doesn't sync again)
pkg_install() {
    (($#)) || return 0
    local -a missing
    mapfile -t missing < <(pkg_missing "$@")
    ((${#missing[@]})) || return 0
    if [[ -z "${PKG_UPDATED:-}" ]]; then
        pkg_update || return 1
    fi
    if [[ -n "${PKG_DRY_RUN:-}" ]]; then
        printf '[dry-run] apt-get install -y %s\n' "${missing[*]}"
        return 0
    fi
    # shellcheck disable=SC2086 # PKG_APT_OPTS is a list of options
    sudo env $PKG_ENV apt-get install -y $PKG_APT_OPTS "${missing[@]}"
}

pkg_update() {
    if [[ -n "${PKG_DRY_RUN:-}" ]]; then
        echo "[dry-run] apt-get update"
        PKG_UPDATED=1
        return 0
    fi
    # shellcheck disable=SC2086
    sudo env $PKG_ENV apt-get update $PKG_APT_OPTS || return 1
    PKG_UPDATED=1
}

pkg_upgrade() {
    if [[ -n "${PKG_DRY_RUN:-}" ]]; then
        echo "[dry-run] apt-get upgrade -y"
        return 0
    fi
    # shellcheck disable=SC2086
    sudo env $PKG_ENV apt-get upgrade -y $PKG_APT_OPTS
}

pkg_full_upgrade() {
    if [[ -n "${PKG_DRY_RUN:-}" ]]; then
        echo "[dry-run] apt-get full-upgrade -y"
        return 0
    fi
    # shellcheck disable=SC2086
    sudo env $PKG_ENV apt-get full-upgrade -y $PKG_APT_OPTS
}

pkg_remove() {
    (($#)) || return 0
    local name
    local -a installed=()
    for name in "$@"; do
        pkg_installed "$name" && installed+=("$name")
    done
    ((${#installed[@]})) || return 0
    if [[ -n "${PKG_DRY_RUN:-}" ]]; then
        printf '[dry-run] apt-get remove -y %s\n' "${installed[*]}"
        return 0
    fi
    # shellcheck disable=SC2086
    sudo env $PKG_ENV apt-get remove -y $PKG_APT_OPTS "${installed[@]}"
}

pkg_owner() {
    dpkg -S "$1" 2>/dev/null | head -n1 | cut -d: -f1
}

pkg_count() {
    dpkg-query -W -f='${binary:Package}\n' 2>/dev/null | wc -l
}

# pkg_have_cmd NAME: 0 when NAME is installed. A dry run's stand-ins are in
# ~/.local/bin-like PATH entries first: they don't count as installed, or the
# dry run would skip the steps that install them.
pkg_have_cmd() {
    local path
    path="$(command -v "$1" 2>/dev/null)" || return 1
    if [[ -n "${LYNE_DRY_RUN:-}" && "$path" == "${LYNE_DRY_HOME:-/nonexistent}"/.dry-run-bin/* ]]; then
        return 1
    fi
    return 0
}

# 0 when apt has a candidate for NAME. A fresh install's cache may be empty:
# the check syncs once before saying no.
pkg_available() {
    local candidate
    candidate="$(apt-cache policy "$1" 2>/dev/null | awk '/Candidate:/ { print $2; exit }')"
    [[ -n "$candidate" ]] && return 0
    [[ -n "${PKG_UPDATED:-}" ]] && return 1
    pkg_update >/dev/null 2>&1 || return 1
    candidate="$(apt-cache policy "$1" 2>/dev/null | awk '/Candidate:/ { print $2; exit }')"
    [[ -n "$candidate" ]]
}

# pkg_distro_check: the one package this fork can't bring along, Hyprland.
# Debian testing, unstable and Kali ship it; Debian stable (bookworm) and
# older Ubuntu releases don't, and lyne-dots has no session without it. Says
# exactly what to do instead of failing halfway through the install.
pkg_distro_check() {
    pkg_available hyprland && return 0
    log_error "Hyprland isn't in this release's apt repositories."
    echo "   lyne-dots-debianbased needs a Debian-based system with Hyprland:" >&2
    echo "     - Debian testing (trixie+) or unstable (sid)" >&2
    echo "     - Kali Linux (rolling)" >&2
    echo "     - Ubuntu 25.10 or newer (universe)" >&2
    echo "   On an older release, upgrade it or add a repository that carries" >&2
    echo "   Hyprland (see the Hyprland wiki's 'Installation' page for the" >&2
    echo "   community sources), then run this again." >&2
    return 1
}
