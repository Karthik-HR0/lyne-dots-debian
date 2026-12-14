# 015-install-tesseract.sh - Install tesseract with English and Portuguese
#
# The QuickShell screenshot overlay copies the text in a selection (Text
# button, T) with tesseract. Other languages: tesseract-data-<code>, then
# pick them in Settings › Screenshot › Copy text.

source "$DOTS_DIR/.data/lyne-cli/lib/pkg.sh" 2>/dev/null ||
    source "${BASH_SOURCE[0]%/*}/../lib/pkg.sh"

# The languages are separate packages on Debian (tesseract-ocr-<code>);
# the old tesseract-data-<code> names don't exist here
missing=()
for pkg in tesseract-ocr tesseract-ocr-eng tesseract-ocr-por; do
    pkg_installed "$pkg" || missing+=("$pkg")
done

if [[ ${#missing[@]} -gt 0 ]]; then
    echo "   Installing ${missing[*]}..."
    pkg_install "${missing[@]}"
else
    echo "   tesseract and its languages already installed, skipping"
fi
