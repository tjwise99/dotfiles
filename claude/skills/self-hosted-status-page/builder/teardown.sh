#!/bin/bash
# Remove one status page: its user timer and service, its container, its cron line, and with --purge its work dir.
# Usage: teardown.sh <name> [--purge]
set -euo pipefail
name=${1:?usage: teardown.sh <name> [--purge]}
[[ $name =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || { echo "refused: bad name" >&2; exit 2; }
work=${XDG_STATE_HOME:-$HOME/.local/state}/status-page/$name
unit=status-page-$name-rebuild
udir=$HOME/.config/systemd/user
found=0
for u in "$unit.timer" "$unit.service"; do
  if [ -e "$udir/$u" ] || [ -L "$udir/$u" ]; then
    found=1
    systemctl --user disable --now "$u" 2>/dev/null || systemctl --user stop "$u" 2>/dev/null || true
    rm -f "$udir/$u"
  fi
done
systemctl --user daemon-reload 2>/dev/null || true
ids=$( { docker ps -aq --filter "label=status-page=$name"; docker ps -aq --filter "name=^status-page-$name\$"; } 2>/dev/null | sort -u || true)
if [ -n "$ids" ]; then
  found=1
  # shellcheck disable=SC2086
  docker rm -f $ids >/dev/null
fi
if command -v crontab >/dev/null 2>&1 && cur=$(crontab -l 2>/dev/null) && grep -qF "$work/report/rebuild-site.sh" <<<"$cur"; then
  found=1
  { grep -vF "$work/report/rebuild-site.sh" <<<"$cur" || true; } | crontab -
fi
if [ "${2:-}" = --purge ] && [ -d "$work" ]; then
  found=1
  rm -rf -- "$work"
fi
[ "$found" = 1 ] || { echo "nothing found for status page $name" >&2; exit 1; }
echo "removed status page $name"
