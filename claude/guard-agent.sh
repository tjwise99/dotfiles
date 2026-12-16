#!/usr/bin/env bash
# PreToolUse hook on Agent. Denies a spawn that omits the model, names fable, or is a fork,
# so every agent runs on a model chosen for the job. Reads JSON fields only.
# Tests: claude/test-guard-agent.sh
set -u
payload=$(cat)
command -v jq >/dev/null 2>&1 || exit 0

model=$(printf '%s' "$payload" | jq -r '.tool_input.model // "" | ascii_downcase' 2>/dev/null)
type=$(printf '%s' "$payload" | jq -r '.tool_input.subagent_type // "" | ascii_downcase' 2>/dev/null)

reason=""
if [ "$type" = "fork" ]; then
    reason="A fork inherits the parent's model. Spawn a named agent type with an explicit model instead."
elif [ -z "$model" ]; then
    reason="Every spawn names its model. Pass model: \"sonnet\" (recon, sweeps, mechanical implementation, most review) or \"opus\" (hard design reads, adversarial review of a subtle diff)."
elif [[ $model == *fable* ]]; then
    reason="Fable is not permitted for agents. Pass model: \"sonnet\" or \"opus\"."
fi
[ -n "$reason" ] || exit 0

jq -cn --arg r "$reason" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
exit 0
