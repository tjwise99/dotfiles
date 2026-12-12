#!/bin/sh
# Screenshot into ~/Pictures/screenshots and onto the clipboard. `region` drags
# a selection (Escape cancels); anything else takes the whole screen.
dir="$HOME/Pictures/screenshots"
file="$dir/$(date +%F_%H-%M-%S).png"
mkdir -p "$dir"

case $1 in
    region) geometry=$(slurp) && grim -g "$geometry" "$file" ;;
    *) grim "$file" ;;
esac || exit 0

wl-copy -t image/png <"$file"
notify-send -a screenshot -i "$file" "Screenshot" "${file#"$HOME"/} — on the clipboard"
