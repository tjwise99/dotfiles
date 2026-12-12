#!/usr/bin/env bash
# Enable the lead session unit where a user systemd runs, and say so where none
# does. Idempotent. The WSL prerequisites are in BOOTSTRAP-WSL.md.
set -uo pipefail

if ! systemctl --user show-environment >/dev/null 2>&1; then
    echo "WARNING: no user systemd instance — claude-lead is NOT enabled" >&2
    exit 0
fi

# Linger lets the user manager, and so the unit, start at boot with no login.
if ! loginctl enable-linger "$USER" 2>/dev/null; then
    echo "WARNING: could not enable linger — claude-lead will not start at boot" >&2
fi

systemctl --user daemon-reload
systemctl --user enable --now claude-lead.service
systemctl --user status claude-lead.service --no-pager | sed -n '1,3p'
