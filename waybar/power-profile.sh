#!/bin/sh
# Power profile for polybar's power-profile module. `show` prints the active
# profile's glyph and the fastest core's clock; `menu` lists the profiles in
# rofi, the current one selected, and switches to the one picked.
#
# The glyphs arrive as arguments from polybar.ini.tmpl so they stay where the
# theme colours them and render.py counts them. Every powerprofilesctl call is
# bounded: it waits on D-Bus, and a hung call would freeze the module's output.
profile=$(timeout 2 powerprofilesctl get 2>/dev/null)

case $1 in
show)
    case $profile in
        power-saver) glyph=$2 ;;
        balanced) glyph=$3 ;;
        performance) glyph=$4 ;;
        *) glyph='? ' ;;
    esac
    ghz=$(awk '$1 > m { m = $1 } END { printf "%.1f", m / 1000000 }' \
        /sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq)
    printf '%s%s GHz\n' "$glyph" "$ghz"
    ;;
menu)
    profiles=$(timeout 2 powerprofilesctl list 2>/dev/null |
        sed -n 's/^[* ] \([a-z-]*\):$/\1/p')
    row=$(printf '%s\n' "$profiles" | grep -nx -- "$profile" | cut -d: -f1)
    pick=$(printf '%s\n' "$profiles" |
        rofi -dmenu -p power -selected-row "$((${row:-1} - 1))") || exit 0
    timeout 2 powerprofilesctl set "$pick"
    ;;
esac
