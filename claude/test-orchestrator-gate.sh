#!/usr/bin/env bash
# Tests for orchestrator-gate.sh path exemptions under a throwaway HOME.
# Usage: claude/test-orchestrator-gate.sh
set -u
here=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
home=$(mktemp -d); trap 'rm -rf "$home"' EXIT
mkdir -p "$home/.claude/orchestrator-mode" "$home/dotfiles"
ln -s "$here" "$home/dotfiles/claude"
echo $(( $(date +%s) + 600 )) > "$home/.claude/orchestrator-mode/sess1"
fail=0

# run <tool> <input json> -> deny|pass
run() {
    local out
    out=$(jq -cn --arg n "$1" --argjson i "$2" '{session_id:"sess1",tool_name:$n,tool_input:$i}' \
        | HOME="$home" "$here/orchestrator-gate.sh")
    case "$out" in *'"permissionDecision":"deny"'*) echo deny ;; '') echo pass ;; *) echo other ;; esac
}
expect() { # <want> <tool> <input json>
    local got; got=$(run "$2" "$3")
    [ "$got" = "$1" ] || { echo "FAIL want=$1 got=$got :: $2 $3"; fail=1; }
}

mem="$home/.claude/projects/-proj/memory/note.md"
expect deny Read  "$(jq -cn --arg p "$mem" '{file_path:$p}')"
expect deny Write "$(jq -cn --arg p "$mem" '{file_path:$p,content:"x"}')"
expect deny Edit  "$(jq -cn --arg p "$mem" '{file_path:$p}')"
expect deny Grep  "$(jq -cn --arg p "$home/.claude/projects/-proj/memory" '{pattern:"x",path:$p}')"
expect pass Read  "$(jq -cn --arg p "$home/.claude/plans/p.md" '{file_path:$p}')"
ag="$home/.claude/agents/engineering/software-architect.md"
expect pass Read  "$(jq -cn --arg p "$ag" '{file_path:$p}')"
expect pass Read  "$(jq -cn --arg p "$home/dotfiles/claude/agents/x.md" '{file_path:$p}')"
expect deny Write "$(jq -cn --arg p "$ag" '{file_path:$p,content:"x"}')"
expect deny Read  "$(jq -cn --arg p "$home/.claude/agents/../projects/-proj/memory/note.md" '{file_path:$p}')"
expect pass Write "$(jq -cn --arg p "$home/.claude/deliverables/s/a.md" '{file_path:$p}')"
expect pass Write '{"file_path":"/tmp/claude-1000/x.md"}'
expect deny Write '{"file_path":"/home/x/repo/file.md"}'

[ "$fail" = 0 ] && echo "test-orchestrator-gate: all passed"
exit "$fail"
