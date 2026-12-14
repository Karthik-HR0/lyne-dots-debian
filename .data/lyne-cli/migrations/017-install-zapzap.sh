# 017-install-zapzap.sh - Install ZapZap, the WhatsApp app of the special workspace
#
# The WhatsApp special workspace (SUPER+W) now opens ZapZap instead of a Zen
# Browser profile made by hand. Pick another app, or start it hidden at
# login, in Settings › Hyprland › Specials.

source "$DOTS_DIR/.data/lyne-cli/lib/pkg.sh" 2>/dev/null ||
    source "${BASH_SOURCE[0]%/*}/../lib/pkg.sh"

# ZapZap has no Debian package: the WhatsApp special workspace opens
# WhatsApp Web in Chromium now (migration 030), so there's nothing to install
if command -v zapzap &>/dev/null; then
    echo "   zapzap already installed, skipping"
else
    echo "   ZapZap isn't packaged on Debian: the WhatsApp special workspace uses WhatsApp Web in Chromium"
fi
