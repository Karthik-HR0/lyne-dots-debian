# 048-lyne-sddm-hint.sh - Point SDDM users to the lyne-sddm login screen
#
# New installs ask whether to build lyne-sddm (a login screen in the lock
# screen's style that follows the theme). Existing installs only get a hint,
# once: changing someone's login screen during lyne update without asking
# would be a surprise, and the build needs sudo. Nothing is installed here.
# Where SDDM isn't the display manager, or lyne-sddm is already installed,
# it says nothing.

source "$DOTS_DIR/.data/lyne-cli/lib/sddm.sh"

if [[ -d "$SDDM_THEME" ]]; then
    echo "   lyne-sddm is installed: lyne update offers its newer version"
    echo "   (lyne sddm install rebuilds it now)"
elif [[ "$(sddm_dm)" == sddm ]]; then
    echo "   New: lyne-sddm, a login screen in the lock screen's style that follows"
    echo "   the theme. Install it with: lyne sddm install"
fi
true
