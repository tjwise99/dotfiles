#!/usr/bin/env bash
# SessionStart hook. In a WisewareOrg repository, prints the organization's
# PROCESS.md as session context.
set -u

dir="${CLAUDE_PROJECT_DIR:-$PWD}"
url="$(git -C "$dir" remote get-url origin 2>/dev/null)" || exit 0
shopt -s nocasematch
[[ "$url" =~ github\.com[:/]wisewareorg/ ]] || exit 0

src="https://raw.githubusercontent.com/WisewareOrg/.github/main/PROCESS.md"
if body="$(curl -fsS --max-time 5 "$src" 2>/dev/null)"; then
    printf 'WisewareOrg PROCESS.md, fetched at session start:\n\n%s\n' "$body"
else
    printf 'Could not fetch WisewareOrg PROCESS.md from %s; read it before creating a branch or pull request.\n' "$src"
fi
