#!/bin/sh
# Wallpaper and theme, once per session start: i3 runs this with exec_always,
# Sway with exec. This is what makes a freshly provisioned machine come up
# themed rather than needing theme.sh by hand.
#
# One script rather than two exec lines because the two are ordered and
# neither window manager orders exec: resolve.py pywal reads the palette that
# `wal -i` writes. Run the other way round it reads the previous wallpaper's
# palette, or none, and exits 0 — the wrong theme, reported as success.
#
# Not in the NixOS provisioning unit: the gtk source reads a live session,
# which a User= oneshot at boot does not have.
set -u

wallpaper="$HOME/.config/theme/wallpaper.jpg"

# Sway draws the wallpaper itself (`output * bg` in its config), so wal only
# derives the palette there.
if [ -n "${WAYLAND_DISPLAY:-}" ]; then
    wal -n -i "${wallpaper}" || echo "theme: wal failed" >&2
else
    wal -i "${wallpaper}" || echo "theme: wal failed" >&2
fi

# The lock screens show the wallpaper with any uniform white bottom edge
# trimmed: the bar hides that edge on the desktop, but a lock screen has no bar.
# hyprlock reads the trimmed copy directly. betterlockscreen shows a blank
# screen until `-u` has pre-rendered it into its cache, which takes seconds,
# so under X that runs too. Both run in the background, and only when their
# input is newer than their output, since this runs at every session start.
lock_source="${XDG_CACHE_HOME:-$HOME/.cache}/theme/lock-source.png"
lock_image="${XDG_CACHE_HOME:-$HOME/.cache}/betterlockscreen/current/lock_blur.png"
{
    if [ ! -e "${lock_source}" ] || [ "${wallpaper}" -nt "${lock_source}" ]; then
        mkdir -p "${lock_source%/*}"
        magick "${wallpaper}" -gravity south -background white -splice 0x1 \
            -fuzz 5% -trim +repage "${lock_source}" || exit 1
    fi
    if [ -z "${WAYLAND_DISPLAY:-}" ] &&
        { [ ! -e "${lock_image}" ] || [ "${lock_source}" -nt "${lock_image}" ]; }; then
        betterlockscreen -u "${lock_source}" >/dev/null
    fi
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
    if [ -n "${WAYLAND_DISPLAY:-}" ]; then
        setsid waybar >/dev/null 2>&1 </dev/null &
    else
        "$HOME/.config/polybar/launch.sh"
    fi
}
