# 049-animated-wallpapers.sh - mpvpaper and ffmpeg for video wallpapers
#
# Wallpapers can be videos now (mp4, webm, mkv): mpvpaper plays them, ffmpeg
# makes their poster (the still for colors, thumbnails, the lock and login
# screens) and scales large ones down when added. Where the shell's packages
# are (quickshell): ffmpeg from the repos when missing (new installs only had
# it with the editor category) and mpvpaper from the AUR. A failed mpvpaper
# build only warns: images keep working, and a video shows its poster until
# mpvpaper is there.

source "$DOTS_DIR/.data/lyne-cli/lib/pkg.sh" 2>/dev/null ||
    source "${BASH_SOURCE[0]%/*}/../lib/pkg.sh"

# ffmpeg makes the posters of video wallpapers. mpvpaper plays them, and apt
# has no package for it: the installer builds it (pkg_quickshell_extra), so
# here it's built the same way when the shell's packages are installed
if pkg_installed quickshell; then
    if pkg_installed ffmpeg; then
        echo "   ffmpeg already installed, skipping"
    else
        echo "   Installing ffmpeg..."
        pkg_install ffmpeg ||
            echo "   ffmpeg didn't install: run sudo apt-get install ffmpeg to add video wallpapers"
    fi

    if pkg_have_cmd mpvpaper || pkg_installed mpvpaper; then
        echo "   mpvpaper already installed, skipping"
    else
        echo "   Building mpvpaper (no Debian package)..."
        source "$DOTS_DIR/.install/packages/quickshell.sh"
        pkg_quickshell_extra
    fi
fi
true
