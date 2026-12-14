# 001-example.sh - Example migration
#
# This is a template showing how migrations work.
# Each migration runs once during "lyne update" and never again.
#
# You have access to $DOTS_DIR and can do anything here:
#   - mkdir -p "$HOME/.config/something"
#   - cp "$DOTS_DIR/.data/some-template" "$HOME/.config/something/"
#   - sudo apt-get install -y some-package
#   - rm -rf "$HOME/.config/old-thing"
#
# If the script returns non-zero (fails), the migration chain stops
# and it will retry next time you run "lyne update".

source "$DOTS_DIR/.data/lyne-cli/lib/pkg.sh" 2>/dev/null ||
    source "${BASH_SOURCE[0]%/*}/../lib/pkg.sh"

echo "     Example migration executed successfully"
