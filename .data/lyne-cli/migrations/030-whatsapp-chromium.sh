# 030-whatsapp-chromium.sh - WhatsApp special workspace opens WhatsApp Web in Chromium
#
# The WhatsApp special workspace (SUPER+W) now opens WhatsApp Web as a
# Chromium app with its own profile (~/.local/share/lyne/whatsapp), lighter
# than ZapZap. A special still opening ZapZap moves to it; ZapZap stays
# installed and can be picked again in Settings › Hyprland › Specials.

source "$DOTS_DIR/.data/lyne-cli/lib/pkg.sh" 2>/dev/null ||
    source "${BASH_SOURCE[0]%/*}/../lib/pkg.sh"

if ! command -v chromium &>/dev/null; then
    echo "   Installing chromium..."
    pkg_install chromium || echo "   chromium not found. Please install it manually."
else
    echo "   chromium already installed, skipping"
fi

local state="$HOME/.config/quickshell/state.json"
local defaults="$DOTS_DIR/.data/quickshell/defaults.json"

if [[ -f "$state" && -f "$defaults" ]] && command -v jq &>/dev/null \
    && jq -e '(.specials.list | type) == "array" and any(.specials.list[]; .command == "zapzap")' "$state" &>/dev/null; then
    local tmp
    tmp="$(mktemp)"
    # Command and class from the default WhatsApp special
    if jq --slurpfile d "$defaults" '
        ($d[0].specials.list[] | select(.id == "whatsapp")) as $web
        | .specials.list |= map(
            if .command == "zapzap" then .command = $web.command | .class = $web.class else . end)' "$state" >"$tmp"; then
        lyne_state_replace <"$tmp"
        echo "   WhatsApp special workspace now opens WhatsApp Web (scan the QR code once)"
        if pgrep -x zapzap &>/dev/null || pgrep -f '^/usr/bin/python /usr/bin/zapzap' &>/dev/null; then
            echo "   ZapZap is still running: close it, then press SUPER+W"
        fi
    fi
    rm -f "$tmp"
fi
