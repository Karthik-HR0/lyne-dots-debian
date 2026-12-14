# 010-install-mission-center.sh - Install Mission Center
#
# The QuickShell system monitor popup has a "Mission Center" button that
# opens it for a more detailed view. This installs the missing package for
# existing users.

source "$DOTS_DIR/.data/lyne-cli/lib/pkg.sh" 2>/dev/null ||
    source "${BASH_SOURCE[0]%/*}/../lib/pkg.sh"

# Mission Center has no Debian package: the shell's System tab opens Plasma
# System Monitor there instead (it comes with the quickshell category). Say
# so rather than leave an install that can't happen
if command -v missioncenter &>/dev/null; then
    echo "   missioncenter already installed, skipping"
else
    echo "   Mission Center isn't packaged on Debian: the System tab opens Plasma System Monitor"
    echo "   (Mission Center is at https://missioncenter.io, an AppImage/Flatpak)"
fi
