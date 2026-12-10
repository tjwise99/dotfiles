#!/bin/sh
# Power profile for polybar's power-profile module. `show` prints the active
# profile's glyph and the fastest core's clock; `cycle` steps power-saver ->
# balanced -> performance -> power-saver.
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
cycle)
    case $profile in
        power-saver) next=balanced ;;
        balanced) next=performance ;;
        *) next=power-saver ;;
    esac
    timeout 2 powerprofilesctl set "$next"
    ;;
esac
