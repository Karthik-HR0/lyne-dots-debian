# 039-core-kitty-polkit.sh - Polkit agent and the default terminal in core
#
# The autostart starts polkit-kde-agent (password prompts), but it came with
# the optional utils packages; core installed hyprpolkitagent instead, which
# nothing starts. Kitty, the default terminal, came with the terminal
# category. Both are in core now: installed when missing (kitty only while it
# is still the default terminal). hyprpolkitagent stays installed.

source "$DOTS_DIR/.data/lyne-cli/lib/pkg.sh" 2>/dev/null ||
    source "${BASH_SOURCE[0]%/*}/../lib/pkg.sh"

terminal="$(jq -r '.apps.terminal.command // "kitty"' "$(lyne_state_file)" 2>/dev/null)"
wanted=(polkit-kde-agent-1)
[[ "${terminal:-kitty}" == kitty ]] && wanted+=(kitty)

missing=()
for pkg in "${wanted[@]}"; do
    pkg_installed "$pkg" || missing+=("$pkg")
done

if [[ ${#missing[@]} -gt 0 ]]; then
    echo "   Installing ${missing[*]}..."
    pkg_install "${missing[@]}"
else
    echo "   ${wanted[*]} already installed, skipping"
fi
