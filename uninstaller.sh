#!/bin/bash
# =============================================================================
#
#   █   █▄█ █▄ █ █▀▀ ▄▄ █▀▄ █▀█ ▀█▀ █▀
#   █▄▄  █  █ ▀█ ██▄    █▄▀ █▄█  █  ▄█
#
#   Uninstaller
#   https://github.com/caioax/lyne-dots
#
# =============================================================================
# Undoes what install.sh did, as far as that can be undone:
#   - the dotfile links (stow), with the user's own files put back from
#     ~/.lyne-dots-backup
#   - the files the install copied into ~/.local: the lyne-dots icon, the
#     Nerd Font, adw-gtk3, the Tela icon theme, awww and mpvpaper (when no
#     package owns them) and the lyne-*.desktop files of the default apps
#   - Oh My Zsh, its plugins and TPM (--keep-shell leaves them)
#   - the GPU udev rules (sudo), the lyne-sddm theme (only with --purge-sddm)
#     and the CLI's state and cache
# The packages are only listed: they may be the user's own. --remove-packages
# removes them too. The dotfiles folder itself is never touched.
# =============================================================================

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_ROOT="$HOME/.lyne-dots-backup"

source "$DOTFILES_DIR/.install/lib/log.sh"
# C_DIM and C_RESET (the colors the messages use)
source "$DOTFILES_DIR/.install/lib/ui.sh"
ui_setup
# pkg_installed, pkg_remove, pkg_owner
source "$DOTFILES_DIR/.data/lyne-cli/lib/pkg.sh"
# stow_recorded_packages, get_stow_targets, stow_unlink... (the installer's own
# view of what went where)
source "$DOTFILES_DIR/.install/setup/stow.sh"

GPU_RULES="/etc/udev/rules.d/90-lyne-gpus.rules"
SDDM_THEME_DIR="/usr/share/sddm/themes/lyne"
SDDM_SYNC_DIR="/var/lib/lyne-sddm"
SDDM_COMMIT_FILE="$HOME/.local/state/lyne/lyne-sddm-commit"

# The install's answer for a question nobody asks twice
DRY_RUN=""
ASSUME_YES=""
KEEP_BACKUP=""
KEEP_SHELL=""
KEEP_GPU=""
RESET_SHELL=""
PURGE=""
PURGE_SDDM=""
REMOVE_PACKAGES=""

REMOVED=0

# =============================================================================
# Helpers
# =============================================================================
check_not_root() {
    if [[ $EUID -eq 0 ]]; then
        log_error "Run the uninstaller as your user, not as root (it asks for sudo)."
        exit 1
    fi
}

show() { printf '  %s%s%s\n' "$C_DIM" "$1" "$C_RESET"; }

# is_repo_link PATH: a link into the dotfiles (one of the install's)
is_repo_link() {
    [[ -L "$1" ]] || return 1
    [[ "$(realpath -m -- "$1")" == "$DOTFILES_DIR"/* ]]
}

# remove_path PATH...: removes them, saying what goes (dry run: only says).
# Returns 0 when something was there
remove_path() {
    local path found=1
    for path in "$@"; do
        [[ -e "$path" || -L "$path" ]] || continue
        found=0
        log_step "  - ${path/#$HOME/\~}"
        REMOVED=$((REMOVED + 1))
        [[ -n "$DRY_RUN" ]] && continue
        if [[ -d "$path" && ! -L "$path" ]]; then
            rm -rf -- "$path"
        else
            rm -f -- "$path"
        fi
    done
    return "$found"
}

# sweep_links PATH: every link under PATH that points into the dotfiles goes,
# then the folders left empty (what stow made for them)
sweep_links() {
    local path="$1" child
    if is_repo_link "$path"; then
        remove_path "$path"
        return 0
    fi
    [[ -d "$path" && ! -L "$path" ]] || return 1
    while IFS= read -r -d '' child; do
        sweep_links "$child"
    done < <(find "$path" -mindepth 1 -maxdepth 1 -print0 2>/dev/null)
    if [[ "$path" != "$HOME" && -z "$(ls -A -- "$path" 2>/dev/null)" ]]; then
        log_step "  - ${path/#$HOME/\~} (empty folder)"
        [[ -z "$DRY_RUN" ]] && rmdir -- "$path" 2>/dev/null
    fi
    return 0
}

# The paths stow links into HOME, every package of the repo
link_targets() {
    local dir
    for dir in "${STOW_DIRS[@]}"; do
        get_stow_targets "$dir"
    done
}

# one_per_line ITEM...: them once each, in the order given
one_per_line() {
    printf '%s\n' "$@" | awk 'NF && !seen[$0]++'
}

# =============================================================================
# 1. The dotfile links
# =============================================================================
# restore_backups: each file of ~/.lyne-dots-backup whose place is free comes
# back (newest backup first). Targets the uninstall emptied are the ones the
# install moved away, so they get their file back
restore_backups() {
    local -a stamps
    local stamp file rel target restored=0
    [[ -d "$BACKUP_ROOT" ]] || return 0
    mapfile -t stamps < <(find "$BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -r)
    ((${#stamps[@]})) || return 0

    log_step "Putting your files back from ${BACKUP_ROOT/#$HOME/\~}..."
    for stamp in "${stamps[@]}"; do
        while IFS= read -r -d '' file; do
            rel="${file#"$stamp"/}"
            target="$HOME/$rel"
            [[ -e "$target" || -L "$target" ]] && continue
            log_step "  + ${target/#$HOME/\~}"
            [[ -n "$DRY_RUN" ]] && continue
            mkdir -p -- "$(dirname "$target")" && mv -- "$file" "$target" || return 1
            restored=$((restored + 1))
        done < <(find "$stamp" -mindepth 1 ! -type d -print0 2>/dev/null)
    done
    if ((restored == 0)) && [[ -z "$DRY_RUN" ]]; then
        log_info "Nothing to put back (the targets weren't free or the backups are empty)."
    fi
}

step_links() {
    # shellcheck disable=SC2153 # STOW_ALWAYS and stow_linked_packages come from stow.sh
    log_header "Unlinking the dotfiles"
    local -a packages
    mapfile -t packages < <(one_per_line $(stow_default_packages) $(stow_linked_packages))
    if ((${#packages[@]})); then
        log_step "Packages: ${packages[*]}"
    fi

    local dir target
    if [[ -n "$DRY_RUN" ]]; then
        for dir in "${packages[@]}"; do
            show "[dry-run] stow -D $dir"
        done
    elif ! command -v stow >/dev/null; then
        log_info "GNU Stow isn't installed: the links go one by one below."
    else
        for dir in "${packages[@]}"; do
            stow_unlink "$dir" || log_warn "  $dir: its links go one by one below"
        done
    fi

    # Whatever the record missed (an install from before it, a failed
    # unlink): anything still reaching into the dotfiles is one of ours
    while IFS= read -r target; do
        sweep_links "$target"
    done < <(link_targets)

    [[ -n "$KEEP_BACKUP" ]] && return 0
    restore_backups
}

# =============================================================================
# 2. What the install copied into ~/.local
# =============================================================================
step_home() {
    log_header "Removing the files the install copied into ~/.local"

    # install-icons.sh: the lyne-dots logo (copied, not linked)
    local icon
    for icon in "$HOME/.local/share/icons/hicolor"/*/apps/lyne-dots*; do
        remove_path "$icon"
    done

    # pkg_fonts_extra: the patched Nerd Fonts
    remove_path "$HOME/.local/share/fonts/NerdFonts"

    # pkg_theming_extra: adw-gtk3 (only when unpacked into ~/.local; Kali's
    # adw-gtk3-kali stays, it's a package)
    remove_path "$HOME/.local/share/themes/adw-gtk3" \
        "$HOME/.local/share/themes/adw-gtk3-dark" \
        "$HOME/.local/share/themes/adw-gtk3-light"

    # install_tela_icons: Tela-blue and its dark/light variants
    local tela
    for tela in "$HOME/.local/share/icons/Tela-blue"*; do
        remove_path "$tela"
    done

    # pkg_core_extra and pkg_quickshell_extra: the source builds. A binary a
    # package owns belongs to apt-get, not here
    local bin
    for bin in awww awww-daemon mpvpaper; do
        [[ -e "$HOME/.local/bin/$bin" || -L "$HOME/.local/bin/$bin" ]] || continue
        if [[ -n "$(pkg_owner "$HOME/.local/bin/$bin")" ]]; then
            show "$bin comes from a package: left in place"
            continue
        fi
        remove_path "$HOME/.local/bin/$bin"
    done

    # default-apps.sh: the hidden .desktop files of the default apps
    local app
    for app in "$HOME/.local/share/applications"/lyne-*.desktop; do
        remove_path "$app"
    done

    # setup_theming: the matugen config is a link into the dotfiles
    if is_repo_link "$HOME/.config/matugen/config.toml"; then
        remove_path "$HOME/.config/matugen/config.toml"
    fi
    [[ -d "$HOME/.config/matugen" && -z "$(ls -A "$HOME/.config/matugen")" ]] &&
        remove_path "$HOME/.config/matugen"
    [[ -d "$HOME/.local/share/color-schemes" && -z "$(ls -A "$HOME/.local/share/color-schemes")" ]] &&
        remove_path "$HOME/.local/share/color-schemes"

    if ((REMOVED == 0)); then
        log_info "Nothing found: what the install copied is already gone."
    fi
}

# =============================================================================
# 3. What the terminal category cloned
# =============================================================================
step_shell() {
    log_header "Oh My Zsh and the tmux plugin manager"
    if [[ -n "$KEEP_SHELL" ]]; then
        log_info "Kept (--keep-shell): ~/.oh-my-zsh and ~/.tmux/plugins/tpm"
    else
        remove_path "$HOME/.oh-my-zsh"
        remove_path "$HOME/.tmux/plugins/tpm"
        # The folders the clones made, when they end up empty
        [[ -d "$HOME/.tmux/plugins" && -z "$(ls -A "$HOME/.tmux/plugins")" ]] &&
            remove_path "$HOME/.tmux/plugins"
        [[ -d "$HOME/.tmux" && -z "$(ls -A "$HOME/.tmux")" ]] && remove_path "$HOME/.tmux"
    fi

    if [[ -n "$RESET_SHELL" ]]; then
        local shell
        shell="$(getent passwd "$USER" | cut -d: -f7)"
        if [[ "$shell" != *bash ]]; then
            log_step "  Login shell: $shell -> /bin/bash (sudo)"
            [[ -z "$DRY_RUN" ]] && sudo chsh -s /bin/bash "$USER"
        fi
    else
        show "Your login shell is left as it is (--reset-shell sets it back to bash)"
    fi
}

# =============================================================================
# 4. System files
# =============================================================================
step_system() {
    log_header "System files"

    # step_gpus: the /dev/dri links by PCI address
    if [[ -f "$GPU_RULES" ]] && grep -q 'managed by lyne-dots' "$GPU_RULES"; then
        if [[ -n "$KEEP_GPU" ]]; then
            log_info "Kept (--keep-gpu): $GPU_RULES"
        else
            log_step "  - $GPU_RULES (sudo)"
            if [[ -z "$DRY_RUN" ]]; then
                sudo rm -f -- "$GPU_RULES" &&
                    sudo udevadm control --reload &&
                    sudo udevadm trigger --subsystem-match=drm
            fi
        fi
    fi
    show "/etc/modules-load.d/i2c-dev.conf stays: ddcutil and other tools use it"

    # step_sddm: the theme lives in /usr/share and the sync folder is
    # lyne-sddm's own; only --purge-sddm touches them
    local theme_installed="" sync_installed=""
    [[ -d "$SDDM_THEME_DIR" ]] && theme_installed=1
    [[ -d "$SDDM_SYNC_DIR" ]] && sync_installed=1
    if [[ -z "$PURGE_SDDM" ]]; then
        if [[ -n "$theme_installed$sync_installed" ]]; then
            show "lyne-sddm is installed: --purge-sddm removes the theme and $SDDM_SYNC_DIR"
        fi
        return 0
    fi

    if [[ -n "$theme_installed" ]]; then
        # A removed theme SDDM still selects is a black login screen
        if grep -rqs '^[[:space:]]*Current[[:space:]]*=[[:space:]]*lyne' \
            /etc/sddm.conf /etc/sddm.conf.d/ /usr/lib/sddm/sddm.conf.d/ 2>/dev/null; then
            log_warn "SDDM still selects the lyne theme: pick another one first (Settings › Theme › Login screen, or sddm.conf)"
        else
            log_step "  - $SDDM_THEME_DIR (sudo)"
            [[ -z "$DRY_RUN" ]] && sudo rm -rf -- "$SDDM_THEME_DIR"
        fi
    fi
    if [[ -n "$sync_installed" ]]; then
        log_step "  - $SDDM_SYNC_DIR"
        if [[ -z "$DRY_RUN" ]]; then
            if [[ -w "$SDDM_SYNC_DIR" ]]; then
                rm -rf -- "$SDDM_SYNC_DIR"
            else
                sudo rm -rf -- "$SDDM_SYNC_DIR"
            fi
        fi
    fi
    remove_path "$SDDM_COMMIT_FILE"
}

# =============================================================================
# 5. The CLI's state and cache
# =============================================================================
step_state() {
    log_header "The lyne CLI's state"
    remove_path "$HOME/.local/state/lyne"
    remove_path "$HOME/.cache/lyne"
    # The migrations already run and the managed files' backups: only --purge
    # takes them (a reinstall would start from scratch)
    if [[ -n "$PURGE" ]]; then
        remove_path "$HOME/.local/share/lyne"
        remove_path "$HOME/.lyne-dots-backup"
    else
        [[ -d "$HOME/.local/share/lyne" ]] &&
            show "~/.local/share/lyne keeps the migrations and the file backups (--purge removes it)"
    fi
}

# =============================================================================
# 6. Packages
# =============================================================================
# installed_packages: "<category> <name>" lines of what the install's lists
# have installed
installed_packages() {
    local file category array name
    for file in "$DOTFILES_DIR/.install/packages/"*.sh; do
        [[ -f "$file" ]] || continue
        category="$(basename "$file" .sh)"
        # The files only define arrays and pkg_<category>_extra
        # shellcheck disable=SC1090
        source "$file"
        array="${category^^}_PACKAGES"
        local -n names="$array" 2>/dev/null || continue
        for name in "${names[@]}"; do
            pkg_installed "$name" && printf '%s %s\n' "$category" "$name"
        done
        unset -n names
    done
}

# The NVIDIA driver is not in a category list (nvidia.sh has none): it is the
# stack nvidia.sh plans for the GPU found
nvidia_installed_packages() {
    # nvidia.sh starts with `local`s (it is sourced inside functions): the
    # command gives it one
    DOTS_DIR="$DOTFILES_DIR" bash -s "$DOTFILES_DIR" <<'EOF' 2>/dev/null
source "$1/.data/lyne-cli/lib/pkg.sh"
source "$1/.data/lyne-cli/lib/gpus.sh"
source "$1/.data/lyne-cli/lib/nvidia.sh"
gpu_detect
nvidia_plan
if ((GPU_NVIDIA >= 0)); then
    for pkg in "${NV_CURRENT_PKGS[@]}" "${NV_REPO[@]}"; do
        pkg_installed "$pkg" && echo "nvidia $pkg"
    done
fi
# A legacy branch that is installed, whether or not the plan calls it
for pkg in $(dpkg-query -W -f='${binary:Package}
' 2>/dev/null | grep -E '^nvidia-legacy-[0-9]+xx-(driver|kernel-dkms|libs)$'); do
    echo "nvidia $pkg"
done
EOF
}

# installed_by_category: category and name of every installed package, once
installed_by_category() {
    { installed_packages; nvidia_installed_packages; } | awk 'NF && !seen[$0]++'
}

step_packages() {
    log_header "Packages"
    local -a rows=()
    local row category total
    mapfile -t rows < <(installed_by_category)
    total=${#rows[@]}

    if ((total == 0)); then
        log_info "None of the install's packages is installed."
        return 0
    fi

    # Counted per category, so the list stays readable
    local -A counts=()
    for row in "${rows[@]}"; do
        category=${row%% *}
        counts[$category]=$((counts[$category] + 1))
    done
    log_info "$total installed packages: $(for category in "${!counts[@]}"; do
        printf '%s %d, ' "$category" "${counts[$category]}"
    done | sed 's/, $//')"

    local -a selected=()
    case "$REMOVE_PACKAGES" in
    "") ;;
    all)
        for row in "${rows[@]}"; do selected+=("${row#* }"); done
        ;;
    *)
        for row in "${rows[@]}"; do
            [[ " $REMOVE_PACKAGES " == *" ${row%% *} "* ]] && selected+=("${row#* }")
        done
        ;;
    esac

    if [[ -z "$REMOVE_PACKAGES" ]]; then
        show "They're left in place: some may be yours. Remove them with"
        show "  ./uninstaller.sh --remove-packages all   (or: core terminal ...)"
        return 0
    fi
    if ((${#selected[@]} == 0)); then
        log_info "Nothing to remove for: $REMOVE_PACKAGES"
        return 0
    fi

    log_step "Removing ${#selected[@]} packages (apt-get remove)..."
    pkg_remove "${selected[@]}" || log_warn "apt-get remove failed: see above"
    [[ -z "$DRY_RUN" ]] && show "The dependencies they pulled stay: sudo apt-get autoremove cleans them"
    return 0
}

# remove_packages_valid: 0 when --remove-packages names all or known
# categories, so a typo shows before anything is removed
remove_packages_valid() {
    local cat
    [[ -z "$REMOVE_PACKAGES" ]] && return 0
    [[ "$REMOVE_PACKAGES" == all ]] && return 0
    for cat in $REMOVE_PACKAGES; do
        if [[ "$cat" != nvidia && ! -f "$DOTFILES_DIR/.install/packages/$cat.sh" ]]; then
            log_error "Unknown category: $cat (core, terminal, editor, apps, utils, fonts, quickshell, theming, nvidia)"
            return 1
        fi
    done
    return 0
}

# =============================================================================
# Confirmation
# =============================================================================
show_plan() {
    local -a packages
    mapfile -t packages < <(one_per_line $(stow_default_packages) $(stow_linked_packages))
    log_header "This will"
    printf '  - unlink the dotfiles packages: %s\n' "${packages[*]:-whatever is linked}"
    if [[ -z "$KEEP_BACKUP" ]]; then
        printf '  - put your own files back from %s\n' "${BACKUP_ROOT/#$HOME/\~}"
    fi
    printf '  - remove the lyne-dots icon, the Nerd Font, adw-gtk3, Tela, awww, mpvpaper\n'
    printf '  - remove the lyne-*.desktop files of the default apps and the matugen config\n'
    if [[ -z "$KEEP_SHELL" ]]; then
        printf '  - remove Oh My Zsh, its plugins and the tmux plugin manager\n'
    fi
    if [[ -z "$KEEP_GPU" ]]; then
        printf '  - remove %s (sudo)\n' "$GPU_RULES"
    fi
    [[ -n "$PURGE_SDDM" ]] && printf '  - remove the lyne-sddm theme and %s\n' "$SDDM_SYNC_DIR"
    if [[ -n "$PURGE" ]]; then
        printf '  - remove the CLI state, its cache, the migrations and the file backups\n'
    else
        printf '  - remove the CLI state and cache (~/.local/share/lyne stays)\n'
    fi
    if [[ -n "$REMOVE_PACKAGES" ]]; then
        printf '  - remove the packages: %s\n' "$REMOVE_PACKAGES"
    else
        printf '  - keep the packages\n'
    fi
    printf '  The dotfiles folder (%s) itself stays.\n' "${DOTFILES_DIR/#$HOME/\~}"
    echo ""
}

confirm() {
    [[ -n "$ASSUME_YES" ]] && return 0
    if [[ ! -t 0 ]]; then
        log_error "No terminal to ask: run it with --yes (or --dry-run to see the plan)."
        exit 1
    fi
    local answer
    printf 'Continue? [y/N] '
    read -r answer
    [[ "$answer" =~ ^[Yy] ]]
}

# =============================================================================
# Main
# =============================================================================
usage() {
    echo "Usage: ./uninstaller.sh [options]"
    echo ""
    echo "Undoes the install: the links (your files come back from"
    echo "~/.lyne-dots-backup), the files copied into ~/.local, Oh My Zsh and TPM,"
    echo "the GPU udev rules and the CLI's state. The packages are only listed;"
    echo "the dotfiles folder itself is never removed."
    echo ""
    echo "Options:"
    echo "  -h, --help            Show this help"
    echo "  -n, --dry-run         Change nothing: say what would be removed"
    echo "  -y, --yes             Don't ask for confirmation"
    echo "  --keep-backup         Don't put your files back from the backup"
    echo "  --keep-shell          Keep Oh My Zsh, its plugins and TPM"
    echo "  --keep-gpu            Keep the GPU udev rules"
    echo "  --reset-shell         Set the login shell back to bash (asks sudo)"
    echo "  --purge               Also remove ~/.local/share/lyne (the migrations"
    echo "                        and the file backups) and ~/.lyne-dots-backup"
    echo "  --purge-sddm          Remove the lyne-sddm theme and its sync folder"
    echo "  --remove-packages L   Remove packages too: all, or categories"
    echo "                        (core terminal editor apps utils fonts quickshell"
    echo "                        theming nvidia)"
}

while (($#)); do
    case "$1" in
    -h | --help)
        usage
        exit 0
        ;;
    -n | --dry-run) DRY_RUN=1 ;;
    -y | --yes) ASSUME_YES=1 ;;
    --keep-backup) KEEP_BACKUP=1 ;;
    --keep-shell) KEEP_SHELL=1 ;;
    --keep-gpu) KEEP_GPU=1 ;;
    --reset-shell) RESET_SHELL=1 ;;
    --purge) PURGE=1 ;;
    --purge-sddm) PURGE_SDDM=1 ;;
    --remove-packages)
        REMOVE_PACKAGES="${2:-}"
        [[ -n "$REMOVE_PACKAGES" ]] || {
            log_error "--remove-packages needs all or a category list"
            exit 1
        }
        shift
        ;;
    *)
        log_error "Unknown option: $1"
        usage
        exit 1
        ;;
    esac
    shift
done

check_not_root
remove_packages_valid || exit 1
# pkg_remove prints instead of running
[[ -n "$DRY_RUN" ]] && export PKG_DRY_RUN=1

log_header "lyne-dots uninstaller${DRY_RUN:+ (dry run)}"
show_plan
if ! confirm; then
    log_info "Cancelled: nothing was removed."
    exit 0
fi

step_links
step_home
step_shell
step_system
step_state
step_packages

echo ""
log_header "Done"
if [[ -n "$DRY_RUN" ]]; then
    log_info "Dry run: nothing was changed."
else
    log_info "$REMOVED files and folders removed. Log out (or reboot) to leave the session."
fi
if [[ -d "$BACKUP_ROOT" && -z "$PURGE" ]]; then
    log_info "Your files are in ${BACKUP_ROOT/#$HOME/\~}"
fi
log_info "The dotfiles folder (${DOTFILES_DIR/#$HOME/\~}) is still there: remove it when you're done."
echo ""
