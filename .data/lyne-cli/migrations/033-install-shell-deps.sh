# 033-install-shell-deps.sh - Install dependencies that were only there by chance
#
# The Bluetooth pairing agent needs python-dbus and python-gobject, the
# autostart runs kbuildsycoca6 (kservice) and Settings › About uses lspci
# (pciutils). They used to come along with other packages; now the installer
# lists them.

source "$DOTS_DIR/.data/lyne-cli/lib/pkg.sh" 2>/dev/null ||
    source "${BASH_SOURCE[0]%/*}/../lib/pkg.sh"

missing=()
for pkg in python3-dbus python3-gi libkf6service-bin pciutils; do
    pkg_installed "$pkg" || missing+=("$pkg")
done

if [[ ${#missing[@]} -gt 0 ]]; then
    echo "   Installing ${missing[*]}..."
    pkg_install "${missing[@]}" || echo "   Some didn't install: check them by hand"
else
    echo "   python3-dbus, python3-gi, libkf6service-bin and pciutils already installed, skipping"
fi
