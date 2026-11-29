# shellcheck shell=sh
# A prompt in your accent colour in VYLO desktop terminals. Other desktops and
# the text console are left alone.
if [ -n "${BASH_VERSION:-}" ] && [ "${XDG_CURRENT_DESKTOP:-}" = VYLO ] && [ -n "${PS1:-}" ]; then
    case "$(sed -n 's/^accent=//p' "${XDG_CONFIG_HOME:-$HOME/.config}/vylo/vylo.conf" 2>/dev/null | tail -n 1)" in
        lilac) vylo_colour='194;120;255' ;;
        cyan) vylo_colour='55;217;255' ;;
        rose) vylo_colour='255;79;168' ;;
        amber) vylo_colour='255;138;61' ;;
        *) vylo_colour='108;118;255' ;;
    esac
    PS1='\[\e[1;38;2;'"$vylo_colour"'m\]\u@\h\[\e[0m\] \[\e[94m\]\w\[\e[0m\] \$ '
    unset vylo_colour
    # Plain `fastfetch` follows the accent as well.
    fastfetch() {
        if [ $# -eq 0 ]; then vylo info; else command fastfetch "$@"; fi
    }
fi
