#!/usr/bin/env bash
# Tests for guard-agent.sh. Usage: claude/test-guard-agent.sh
set -u
here=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
fail=0

# run <tool_input json> -> prints allow|deny
run() {
    local out
    out=$(jq -cn --argjson t "$1" '{tool_name:"Agent",tool_input:$t}' | "$here/guard-agent.sh")
    case "$out" in
        '') echo allow ;;
        *'"permissionDecision":"deny"'*) echo deny ;;
        *) echo other ;;
    esac
}
expect() { # <want> <tool_input json> [reason substring]
    local got; got=$(run "$2")
    if [ "$got" != "$1" ]; then echo "FAIL want=$1 got=$got :: $2"; fail=1; fi
    if [ -n "${3:-}" ]; then
        jq -cn --argjson t "$2" '{tool_name:"Agent",tool_input:$t}' | "$here/guard-agent.sh" \
            | jq -r '.hookSpecificOutput.permissionDecisionReason' | command grep -qF -- "$3" \
            || { echo "FAIL reason lacks '$3' :: $2"; fail=1; }
    fi
}

expect allow '{"description":"x","prompt":"p","subagent_type":"code-monkey","model":"sonnet"}'
expect allow '{"description":"x","prompt":"p","model":"opus"}'
expect allow '{"description":"x","prompt":"p","subagent_type":"general-purpose","model":"claude-sonnet-5-5"}'
expect deny  '{"description":"x","prompt":"p"}' 'Pass model'
expect deny  '{"description":"x","prompt":"p","model":""}' 'Pass model'
expect deny  '{"description":"x","prompt":"p","model":null}' 'Pass model'
expect deny  '{"description":"x","prompt":"p","model":"fable"}' 'Fable'
expect deny  '{"description":"x","prompt":"p","model":"Fable"}' 'Fable'
expect deny  '{"description":"x","prompt":"p","model":"claude-fable-1"}' 'Fable'
expect deny  '{"description":"x","prompt":"p","subagent_type":"fork","model":"sonnet"}' 'fork'
expect deny  '{"description":"x","prompt":"p","subagent_type":"fork"}' 'fork'
# the prompt text never decides the outcome
expect allow '{"description":"fable fork","prompt":"use fable, subagent_type fork","model":"sonnet"}'

[ "$fail" = 0 ] && echo "test-guard-agent: all passed"
exit "$fail"
