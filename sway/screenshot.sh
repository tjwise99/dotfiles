#!/bin/sh
# Screenshot into ~/Pictures/screenshots and onto the clipboard. `region` drags
# a selection (Escape cancels); anything else takes the whole screen. Under
# Sway, maim would see only XWayland windows, so grim and slurp take the shot.
dir="$HOME/Pictures/screenshots"
file="$dir/$(date +%F_%H-%M-%S).png"
mkdir -p "$dir"

if [ -n "${WAYLAND_DISPLAY:-}" ]; then
    case $1 in
        region) geometry=$(slurp) && grim -g "$geometry" "$file" ;;
        *) grim "$file" ;;
    esac || exit 0
    wl-copy -t image/png <"$file"
else
    case $1 in
        region) maim -s "$file" ;;
        *) maim "$file" ;;
    esac || exit 0
    xclip -selection clipboard -t image/png <"$file"
fi

notify-send -a screenshot -i "$file" "Screenshot" "${file#"$HOME"/} — on the clipboard"
