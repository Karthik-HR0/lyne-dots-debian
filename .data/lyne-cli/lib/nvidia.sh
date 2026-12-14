#!/bin/bash
# =============================================================================
# nvidia.sh - NVIDIA driver: what's installed, what should be, and applying it
#                  (Debian)
# =============================================================================
# The Arch file followed the Arch wiki; on a Debian-based system the driver
# is a package set (nvidia-driver pulls the kernel module, the GL/EGL/Vulkan
# libs and the tools), built for the running kernel by DKMS. This file picks
# the branch for the GPU and applies it with apt.
#
#   Turing and newer      nvidia-driver (the current branch, non-free)
#   Maxwell to Volta      nvidia-driver too: Debian's 550 covers Maxwell (GM)
#                         and newer; when a release only has an older branch,
#                         the nvidia-legacy-* package that pkg_nvidia_branch
#                         finds is used instead
#   Kepler and older      nothing: nouveau (no driver worth using on Wayland)
# plus linux-headers-$(uname -r) for DKMS, nvidia-vaapi-driver (the VA-API
# bridge), nvidia-prime on hybrid machines, and libnvidia-egl-wayland1 (the
# EGL external platform Wayland needs). Unlike Arch there is no mkinitcpio
# drop-in: Debian's initramfs-tools loads the module by itself, and the
# modeset option lives in /etc/modprobe.d/nvidia-kms.conf (Debian ships it).
#
#   nvidia_plan             fills the NV_* values below
#                           (the Arch version took a multilib flag: Debian's
#                           nvidia-driver-libs already carries the 32-bit
#                           libs on amd64, so there's nothing to ask)
#
# LYNE_NV_KERNEL replaces `uname -r` and LYNE_NV_LOADED_VERSION the loaded
# module's version (the tests pin both);
# LYNE_APT_SOURCES_LIST and LYNE_APT_SOURCES_DIR point at the sources files
# instead of /etc/apt's (the tests write their own)
#   nvidia_plan_lines       the changes, one per line (review, lyne nvidia)
#   nvidia_apply            makes them (needs sudo)
#   nvidia_status           readable state with what's off (lyne nvidia)
#
# Usage: source gpus.sh and log.sh, then this file
# =============================================================================

# pkg_installed, pkg_install... (this file is also sourced on its own: by
# tests and the lyne CLI commands)
if ! declare -F pkg_installed >/dev/null; then
    source "${BASH_SOURCE[0]%/*}/pkg.sh"
fi

# The current proprietary driver's packages
NV_CURRENT_PKGS=(nvidia-driver nvidia-kernel-dkms nvidia-driver-libs)
NV_LEGACY_RE='^nvidia-legacy-[0-9]+xx-driver$'
# The running kernel: its headers are what DKMS builds the module with
NV_KERNEL="${LYNE_NV_KERNEL:-$(uname -r)}"
NV_SOURCES_LIST="${LYNE_APT_SOURCES_LIST:-/etc/apt/sources.list}"
NV_SOURCES_DIR="${LYNE_APT_SOURCES_DIR:-/etc/apt/sources.list.d}"
# The version of the loaded module: sysfs' /sys/module/nvidia/version, unless
# LYNE_NV_LOADED_VERSION says otherwise (the tests set it, even empty)
NV_LOADED="${LYNE_NV_LOADED_VERSION:-}"

_nv_installed() { pkg_installed "$1"; }

_nv_version() {
    local v=""
    if _nv_installed nvidia-driver; then
        v="$(dpkg-query -W -f='${Version}' nvidia-driver 2>/dev/null)"
    fi
    printf '%s\n' "$v"
}

# The driver package of this release, "" when apt has none
nvidia_driver_pkg() {
    local pkg
    pkg="$(apt-cache policy nvidia-driver 2>/dev/null | awk '/Candidate:/ { print $2; exit }')"
    [[ -n "$pkg" && "$pkg" != "(none)" ]] && echo nvidia-driver
}

# Legacy branch packages this release still carries (Kepler and older cards
# keep working through them in some Debian releases; usually none)
nvidia_legacy_pkgs() {
    apt-cache pkgnames nvidia-legacy 2>/dev/null | grep -E "$NV_LEGACY_RE" | sort -u
}

nvidia_plan() {
    NV_ACTION=none NV_GPU=-1 NV_FAMILY="" NV_ARCH="" NV_CURRENT="" NV_CURRENT_BRANCH=""
    NV_REPO=() NV_REMOVE=()
    NV_DRIVER_PKG=""

    ((GPU_NVIDIA >= 0)) || return 0
    NV_GPU=$GPU_NVIDIA
    NV_FAMILY=${GPU_FAMILY[NV_GPU]} NV_ARCH=${GPU_ARCH[NV_GPU]}

    local pkg
    for pkg in "${NV_CURRENT_PKGS[@]}"; do
        if _nv_installed "$pkg"; then
            NV_CURRENT=$pkg
            break
        fi
    done
    if [[ -z "$NV_CURRENT" ]]; then
        # A legacy branch installed counts as the current driver
        for pkg in $(nvidia_legacy_pkgs); do
            if _nv_installed "$pkg"; then
                NV_CURRENT=$pkg
                break
            fi
        done
    fi

    case "$NV_FAMILY" in
    open | 580xx)
        # "open" is Turing and newer, "580xx" Maxwell to Volta: both take
        # this release's nvidia-driver (it covers Maxwell on, and is the
        # only branch Debian packages); without one, an older branch of the
        # release does when the card is old, and otherwise it's nouveau
        NV_DRIVER_PKG="$(nvidia_driver_pkg)"
        if [[ -z "$NV_DRIVER_PKG" ]]; then
            case "$NV_FAMILY" in
            580xx) NV_DRIVER_PKG="$(nvidia_legacy_pkgs | grep -m1 '580xx')" ;;
            esac
        fi
        ;;
    470xx)
        # Kepler: only a legacy branch, and only where the release still
        # carries one (Debian's current nvidia-driver doesn't)
        NV_DRIVER_PKG="$(nvidia_legacy_pkgs | grep -m1 '470xx')"
        ;;
    esac
    [[ -n "$NV_DRIVER_PKG" ]] || NV_ACTION=unsupported
    [[ "$NV_ACTION" == unsupported ]] && return 0

    if [[ -z "$NV_CURRENT" ]]; then
        NV_ACTION=install
    elif [[ "$NV_CURRENT" == "$NV_DRIVER_PKG" ]]; then
        NV_ACTION=ok
    else
        NV_ACTION=replace
        NV_REMOVE+=("$NV_CURRENT")
    fi

    # The headers of the running kernel (DKMS builds the module for it)
    NV_REPO=("linux-headers-$NV_KERNEL")
    NV_REPO+=("$NV_DRIVER_PKG")
    NV_REPO+=(nvidia-vaapi-driver libnvidia-egl-wayland1)
    ((GPU_HYBRID)) && NV_REPO+=(nvidia-prime)
    return 0
}

# Packages of a list that aren't installed yet
_nv_missing() {
    pkg_missing "$@"
}

nvidia_plan_lines() {
    local missing
    case "$NV_ACTION" in
    none)
        echo "No NVIDIA GPU."
        return
        ;;
    unsupported)
        echo "${GPU_NAME[NV_GPU]} ($NV_ARCH): $(gpu_driver_note "$NV_FAMILY")."
        return
        ;;
    esac
    ((${#NV_REMOVE[@]})) && echo "Remove the other driver: ${NV_REMOVE[*]}"
    missing="$(_nv_missing "${NV_REPO[@]}" | xargs)"
    [[ -n "$missing" ]] && echo "Install: $missing"
    if [[ "$NV_ACTION" == ok ]] && ! nvidia_plan_lines_changes; then
        echo "Nothing to change: $NV_CURRENT is set up."
    fi
}

# 0 when applying would change something
nvidia_plan_lines_changes() {
    ((${#NV_REMOVE[@]})) && return 0
    [[ -n "$(_nv_missing "${NV_REPO[@]}")" ]] && return 0
    return 1
}

nvidia_apply() {
    case "$NV_ACTION" in
    none | unsupported)
        log_info "$(nvidia_plan_lines)"
        return 0
        ;;
    esac
    local missing

    # contrib/non-free: the driver isn't in main
    nvidia_sources_enable || {
        log_error "The nvidia packages need contrib and non-free in the apt sources"
        return 1
    }

    if ((${#NV_REMOVE[@]})); then
        log_step "Removing the other driver (${NV_REMOVE[*]})..."
        pkg_remove "${NV_REMOVE[@]}" || return 1
    fi

    missing="$(_nv_missing "${NV_REPO[@]}" | xargs)"
    if [[ -n "$missing" ]]; then
        log_step "Installing $missing..."
        # shellcheck disable=SC2086
        pkg_install $missing || {
            log_error "Could not install the NVIDIA packages"
            return 1
        }
    fi

    # The module is built for the running kernel now; a kernel update builds
    # it again through DKMS, and the driver package's postinst has enabled
    # its suspend/hibernate units. Nothing loads it until the reboot
    if [[ -n "$missing" ]]; then
        log_info "NVIDIA driver set up. Reboot to load it."
    else
        log_info "NVIDIA driver already set up."
    fi
}

# /etc/apt/sources.list, sources.list.d/*.sources|*.list: are contrib and
# non-free enabled? Enables them where they're commented out, warns when it
# can't find them at all (a modern deb822 .sources file is edited in place).
nvidia_sources_enable() {
    local missing=()
    apt_source_components | grep -qx contrib || missing+=(contrib)
    apt_source_components | grep -qx non-free || missing+=(non-free)
    ((${#missing[@]})) || return 0
    if [[ -n "${PKG_DRY_RUN:-}" ]]; then
        printf '[dry-run] enable %s in the apt sources\n' "${missing[*]}"
        return 0
    fi
    log_step "Enabling ${missing[*]} in the apt sources..."
    sudo sed -i -E '/^deb .*[[:space:]](main|contrib|non-free|non-free-firmware)([[:space:]]|$)/ {
        /contrib/!s/([[:space:]])main([[:space:]]|$)/\1contrib main\2/
        /non-free/!s/([[:space:]])main([[:space:]]|$)/\1non-free main\2/
    }' "$NV_SOURCES_LIST" 2>/dev/null || true
    # deb822 .sources files: add the components to every Components: line
    local f
    for f in "$NV_SOURCES_DIR"/*.sources; do
        [[ -f "$f" ]] || continue
        sudo sed -i -E '/^Components:/ { /contrib/!s/$/ contrib/; /non-free/!s/$/ non-free/ }' "$f" || true
    done
    pkg_update
    apt_source_components | grep -qx contrib && apt_source_components | grep -qx non-free
}

apt_source_components() {
    {
        sed -n 's/^deb[[:space:]][^[:space:]]*[[:space:]][^[:space:]]*[[:space:]]//p' "$NV_SOURCES_LIST" 2>/dev/null
        sed -n 's/^Components:[[:space:]]*//p' "$NV_SOURCES_DIR"/*.sources 2>/dev/null
    } | tr ' ' '\n' | grep -v '^$' | sort -u
}

# Readable state, and what's off from the plan above
nvidia_status() {
    local notes=()
    echo "NVIDIA"
    if ((NV_GPU < 0)); then
        echo "  No NVIDIA GPU found."
        return 0
    fi
    printf '  %-10s %s (%s)\n' GPU "${GPU_NAME[NV_GPU]}" "$(_gpu_arch_label "$NV_ARCH")"
    printf '  %-10s %s\n' Branch "$(gpu_driver_note "$NV_FAMILY")"

    local driver="none (nouveau)" loaded=""
    if [[ -n "$NV_CURRENT" ]]; then
        driver="$NV_CURRENT $(_nv_version)"
    fi
    if [[ -n "${LYNE_NV_LOADED_VERSION+x}" ]]; then
        loaded="$NV_LOADED"
    elif [[ -r /sys/module/nvidia/version ]]; then
        loaded="$(</sys/module/nvidia/version)"
    fi
    printf '  %-10s %s%s\n' Driver "$driver" "${loaded:+, loaded $loaded}"
    printf '  %-10s %s\n' "In use" "${GPU_DRIVER[NV_GPU]:-nothing}"
    printf '  %-10s %s\n' Kernel "$NV_KERNEL"

    local headers="linux-headers-$NV_KERNEL"
    if _nv_installed "$headers"; then
        printf '  %-10s %s\n' Headers "$headers"
    else
        printf '  %-10s %s\n' Headers "$headers (missing: DKMS can't build the driver)"
        notes+=("$headers is missing: DKMS can't build the driver for this kernel")
    fi

    case "$NV_ACTION" in
    install) notes+=("The driver isn't installed: lyne nvidia install") ;;
    replace) notes+=("$NV_CURRENT is installed instead: lyne nvidia install switches to $NV_DRIVER_PKG") ;;
    unsupported) notes+=("$(gpu_driver_note "$NV_FAMILY")") ;;
    esac
    if [[ -n "$loaded" && -n "$NV_CURRENT" ]]; then
        local installed_ver
        installed_ver="$(_nv_version)"
        installed_ver="${installed_ver%%-*}"
        [[ -n "$installed_ver" && "$installed_ver" != "$loaded" ]] &&
            notes+=("Driver $installed_ver is installed but $loaded is loaded: reboot")
    fi
    if ! apt_source_components | grep -qx contrib || ! apt_source_components | grep -qx non-free; then
        notes+=("contrib/non-free aren't enabled in the apt sources: the driver can't install")
    fi
    if ((${#notes[@]})); then
        echo ""
        local note
        for note in "${notes[@]}"; do
            echo "  ! $note"
        done
    fi
    return 0
}
