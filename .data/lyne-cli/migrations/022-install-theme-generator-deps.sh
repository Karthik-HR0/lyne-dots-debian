# 022-install-theme-generator-deps.sh - Install what theme creation needs
#
# Settings › Theme › New theme reads accent choices from a wallpaper
# (python-pillow) and can generate the lyne-dots wallpapers of a theme with
# .data/wallpapers/generator/generate.py (python-numpy, python-pillow and
# rsvg-convert from librsvg).

source "$DOTS_DIR/.data/lyne-cli/lib/pkg.sh" 2>/dev/null ||
    source "${BASH_SOURCE[0]%/*}/../lib/pkg.sh"

missing=()
for pkg in python3-numpy python3-pil librsvg2-bin; do
    pkg_installed "$pkg" || missing+=("$pkg")
done

if [[ ${#missing[@]} -gt 0 ]]; then
    echo "   Installing ${missing[*]}..."
    pkg_install "${missing[@]}" || echo "   Some didn't install: theme creation may miss a step"
else
    echo "   python3-numpy, python3-pil and librsvg2-bin already installed, skipping"
fi
