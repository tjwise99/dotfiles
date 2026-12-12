#!/bin/sh
# Theme, once per session start (Sway runs this with exec). This is what makes
# a freshly provisioned machine come up themed rather than needing theme.sh by
# hand.
#
# One script rather than two exec lines because the two are ordered and Sway
# does not order exec: resolve.py pywal reads the palette that `wal -i` writes.
# Run the other way round it reads the previous wallpaper's palette, or none,
# and exits 0 — the wrong theme, reported as success.
#
# Not in the NixOS provisioning unit: the gtk source reads a live session,
# which a User= oneshot at boot does not have.
set -u

wallpaper="$HOME/.config/theme/wallpaper.jpg"

# -n: Sway draws the wallpaper itself (`output * bg` in its config), so wal
# only derives the palette.
wal -n -i "${wallpaper}" || echo "theme: wal failed" >&2

# hyprlock and the greeter show the wallpaper with any uniform white bottom edge
# trimmed: the bar hides that edge on the desktop, but neither screen has a bar.
# Trimmed in the background, and only when the wallpaper is newer than the copy.
# The greeter cannot read ~, so the image is also copied to $GREETER_WALLPAPER,
# a path WiseOS declares, readable by the greeter's own user; it shows there the
# next time the greeter starts, after a logout or a boot.
lock_source="${XDG_CACHE_HOME:-$HOME/.cache}/theme/lock-source.png"
# Written beside it and renamed, so an interrupted trim never leaves a truncated
# file that the -nt test would then keep.
{
    if [ ! -e "${lock_source}" ] || [ "${wallpaper}" -nt "${lock_source}" ]; then
        mkdir -p "${lock_source%/*}"
        partial="${lock_source%.png}.partial.png"
        magick "${wallpaper}" -gravity south -background white -splice 0x1 \
            -fuzz 5% -trim +repage "${partial}" &&
            mv -f "${partial}" "${lock_source}"
    fi
    install -m 644 "${lock_source}" "${GREETER_WALLPAPER}" ||
        echo "theme: greeter wallpaper copy failed" >&2
} &

# Whichever source was last applied, so a `theme.sh gtk` survives a logout
# rather than being reset here. Validated rather than passed through: an
# unreadable or garbage state file falls back instead of failing the session.
source=pywal
if [ -r "${XDG_STATE_HOME:-$HOME/.local/state}/theme/source" ]; then
    read -r saved < "${XDG_STATE_HOME:-$HOME/.local/state}/theme/source" || saved=
    case "${saved:-}" in
        pywal | gtk) source="${saved}" ;;
    esac
fi

# theme.sh is what starts the bar, so the fallback has to start it itself: a
# bar with stale colours beats no bar, and the failure is worth seeing rather
# than inferring from an empty screen.
"$HOME/.config/theme/theme.sh" "${source}" || {
    echo "theme: ${source} failed to render — starting the bar unthemed" >&2
    setsid waybar >/dev/null 2>&1 </dev/null &
}
