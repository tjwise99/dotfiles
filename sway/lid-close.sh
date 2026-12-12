#!/usr/bin/env bash
# Lid closed under Sway: lock, wait until hyprlock is waiting on the fingerprint
# sensor, then suspend. A lock started by the suspend itself claims the sensor
# while fprintd is suspending it, which leaves the Synaptics reader unusable
# after resume.
set -u

# Docked: logind's default is to stay awake while an external output is active.
external=$(swaymsg -t get_outputs | jq '[.[] | select(.active and (.name | startswith("eDP") | not))] | length')
[ "${external:-0}" -gt 0 ] && exit 0

loginctl lock-session

# Without a reader there is nothing to wait for. The wait is bounded so a reader
# that never reports ready still suspends.
if device=$(busctl call net.reactivated.Fprint /net/reactivated/Fprint/Manager \
        net.reactivated.Fprint.Manager GetDefaultDevice 2>/dev/null | awk '{print $2}' | tr -d '"') \
        && [ -n "$device" ]; then
    for _ in $(seq 30); do
        [ "$(busctl get-property net.reactivated.Fprint "$device" \
            net.reactivated.Fprint.Device finger-needed 2>/dev/null)" = "b true" ] && break
        sleep 0.1
    done
fi

# Replaces logind's HandleLidSwitch*, which the inhibitor in sway/config
# overrides while Sway runs: a lid policy set in WiseOS has no effect here.
systemctl suspend
