# 003-install-satty.sh - Install satty screenshot annotation tool
#
# Satty is now used by the screenshot module for editing screenshots
# before saving. This migration installs it for existing users.

source "$DOTS_DIR/.data/lyne-cli/lib/pkg.sh" 2>/dev/null ||
    source "${BASH_SOURCE[0]%/*}/../lib/pkg.sh"

# satty has no Debian package (Debian ships swappy instead, which the
# screenshot script falls back to). Nothing to install: say where it comes
# from so whoever wants its annotation tools can add them
if ! command -v satty &>/dev/null; then
    echo "   satty isn't packaged on Debian: the screenshot editor uses swappy"
    echo "   (install satty from https://github.com/gabm/satty to use it instead)"
else
    echo "   satty already installed, skipping"
fi
