# lyne nvidia - NVIDIA driver status and setup

local subcmd="${1:-status}"

source "$DOTS_DIR/.install/lib/log.sh"
source "$DOTS_DIR/.data/lyne-cli/lib/pkg.sh"
source "$DOTS_DIR/.data/lyne-cli/lib/gpus.sh"
source "$DOTS_DIR/.data/lyne-cli/lib/nvidia.sh"

case "$subcmd" in
    -h|--help)
        echo "Usage: lyne nvidia [status|install]"
        echo ""
        echo "The driver that supports the NVIDIA GPU found (nvidia-driver for Turing and"
        echo "newer, an nvidia-legacy-* branch for older cards when this release has"
        echo "one, nouveau otherwise), the headers of the running kernel and the"
        echo "VA-API bridge."
        echo ""
        echo "Subcommands:"
        echo "  status    GPU, driver, kernels and what's off (default)"
        echo "  install   Show the changes, ask, then install or fix the driver (sudo)"
        ;;
    status)
        gpu_detect
        nvidia_plan 0
        nvidia_status
        ;;
    install)
        gpu_detect
        nvidia_plan 0
        case "$NV_ACTION" in
            none|unsupported)
                nvidia_plan_lines
                return 0
                ;;
        esac

        local answer
        if ! nvidia_plan_lines_changes; then
            nvidia_plan_lines
            return 0
        fi
        echo "Changes:"
        nvidia_plan_lines | sed 's/^/  - /'
        echo ""
        read -rp "Apply them? [y/N] " answer
        [[ "$answer" =~ ^[Yy]$ ]] || { echo "Nothing changed."; return 0; }

        sudo -v || return 1
        nvidia_apply || return 1
        if gpu_hybrid_laptop; then
            echo ""
            echo "Hybrid laptop: Hyprland sets the NVIDIA variables itself, only when"
            echo "NVIDIA renders (lyne gpu order). prime-run <app> starts one app on NVIDIA."
        elif ! grep -qs 'LIBVA_DRIVER_NAME' "$HOME/.config/hypr/local/extra_environment.lua"; then
            echo ""
            echo "Hyprland doesn't have the NVIDIA variables yet: copy"
            echo "  $DOTS_DIR/.data/hyprland/templates/extra_environment_nvidia.lua"
            echo "to ~/.config/hypr/local/extra_environment.lua"
        fi
        ;;
    *)
        echo "lyne nvidia: unknown subcommand '$subcmd'"
        echo "Run 'lyne nvidia --help' for usage information."
        return 1
        ;;
esac
