#!/usr/bin/env bash
# PreToolUse hook on Bash. Gates PR merges — it does not forbid them.
# Tests: claude/test-guard-bash.sh
#
#   A real `gh pr merge`, a `gh api` merge/queue/auto-merge (GraphQL enqueuePullRequest,
#   mergePullRequest, enablePullRequestAutoMerge; REST PUT pulls/N/merge; POST repos/o/r/merges),
#   or gh's `--admin` branch-protection bypass, is:
#     allow — when an unexpired, matching grant sits in ~/.claude/merge-auth
#             (written by claude/merge-authorize.sh). This is the ahead-of-time
#             path: authorize once, walk away, let an unattended merge land
#             without a live prompt. --admin needs the grant to carry admin=1.
#     ask   — otherwise. The harness prompts; your approval IS the per-PR
#             authorization. No grant on file, expired, or the wrong PR all
#             fall here, so the safe default is a question, never a silent yes.
#
# The command is split into simple-command segments on shell separators and only
# a segment whose effective command is `gh` is inspected, so an incidental
# mention of "gh pr merge" in an echo, grep, path or commit message is untouched.
# Matching is per simple command on the raw text, so `bash -c "gh …"`, `$(…)`, an absolute-path
# `gh`, `gh alias` and a token split by quotes (`enqueue""PullRequest`) are not seen.
# Ordinary commits and pushes are never gated. deny is not used here: a gate that
# hard-refuses legal input with no override is a worse failure than one that asks.
set -u

payload=$(cat)

# Orchestrator-mode overlay (main thread only; inert unless /orchestrate is ON).
. "$HOME/dotfiles/claude/orchestrator-gate.sh"
orchestrator_gate "$payload"

auth="$HOME/.claude/merge-auth"

extract() {
    if command -v jq >/dev/null 2>&1; then
        printf '%s' "$payload" | jq -r '.tool_input.command // ""' 2>/dev/null && return
    fi
    if command -v python3 >/dev/null 2>&1; then
        printf '%s' "$payload" | python3 -c 'import json,sys
try: print(json.load(sys.stdin).get("tool_input",{}).get("command",""))
except Exception: print("")' 2>/dev/null && return
    fi
    # No parser: fall back to the raw envelope. Crude, but a gate that cannot
    # read its input must not silently pass the thing it exists to catch.
    printf '%s' "$payload"
}

cmd=$(extract)
[ -n "$cmd" ] || exit 0

decide() {
    printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"%s","permissionDecisionReason":"%s"}}\n' "$1" "$2"
    exit 0
}

# Read the ahead-of-time grant, if any. Plain key=value so no parser is needed;
# a missing, malformed or expired file simply yields no authorization.
a_pr=""; a_admin=0; a_expires=0
if [ -f "$auth" ]; then
    while IFS='=' read -r k v; do
        v="${v%$'\r'}"
        case "$k" in
            pr)      a_pr="$v" ;;
            admin)   a_admin="$v" ;;
            expires) a_expires="$v" ;;
        esac
    done < "$auth"
fi
now=$(date +%s 2>/dev/null)

# Is this specific merge command covered by the grant? Conservative: any doubt
# (bad expiry, admin without admin-scope, an explicit PR that doesn't match, a
# scoped grant against an unidentifiable PR) returns non-zero, which routes to ask.
authorized() {
    local cmd_pr="$1" cmd_admin="$2"
    [ -f "$auth" ] || return 1
    case "$a_expires" in ''|*[!0-9]*) return 1 ;; esac
    case "$now" in ''|*[!0-9]*) return 1 ;; esac
    [ "$now" -lt "$a_expires" ] || return 1
    if [ "$cmd_admin" = 1 ] && [ "$a_admin" != 1 ] && [ "$a_admin" != true ]; then
        return 1
    fi
    if [ -n "$a_pr" ]; then
        [ -n "$cmd_pr" ] && [ "$cmd_pr" = "$a_pr" ] || return 1
    fi
    return 0
}

# Sets api_pr (a literal PR number, else empty) and returns 0 when a `gh api` simple command
# merges, queues or arms a merge, or builds its query where the hook cannot read it:
#   REST    a /pulls/<x>/merge or /merges path with a non-GET method (an explicit GET passes;
#           with no method flag, only -f/-F/--field/--input make it a write)
#   GraphQL a query naming enqueuePullRequest / mergePullRequest / enablePullRequestAutoMerge,
#           or one from @file, --input, $(...), a backtick or a variable
# dequeue/disable mutations and read-only calls match nothing. A quote left open on the segment
# means the argument continues on later lines, so the rest of the command is searched too.
api_merge_route() {
    local seg="$1" hay="$1" q rc=1 sq dq
    api_pr=""
    [[ "$seg" =~ ^gh[[:space:]]+(-[^[:space:]]+[[:space:]]+([^-][^[:space:]]*[[:space:]]+)?)*api([[:space:]]|$) ]] || return 1
    sq="${seg//[^\']/}"; dq="${seg//[^\"]/}"
    if [ $(( ${#sq} % 2 )) = 1 ] || [ $(( ${#dq} % 2 )) = 1 ]; then hay="$seg${cmd#*"$seg"}"; fi
    shopt -s nocasematch
    if [[ "$hay" =~ (enqueuePullRequest|mergePullRequest|enablePullRequestAutoMerge) ]] ||
       { [[ "$hay" =~ graphql ]] &&
         [[ "$hay" =~ (query=[\"\']?@|--input|\$\(|\`|query=[\"\']?\$) ]]; }; then
        rc=0
    fi
    if [[ "$hay" =~ /pulls/[^[:space:]]*/merge || "$hay" =~ /merges([^[:alnum:]_-]|$) ]]; then
        if [[ "$hay" =~ (^|[[:space:]])(-X|--method)[[:space:]=]*[\"\']?GET[\"\']?([[:space:]]|$) ]]; then
            :
        elif [[ "$hay" =~ (^|[[:space:]])(-X|--method) ]] ||
             [[ "$hay" =~ (^|[[:space:]])(-[fF]|--field|--raw-field|--input) ]]; then
            rc=0
            [[ "$hay" =~ /pulls/([0-9]+)/merge/?([^[:alnum:]_-]|$) ]] && api_pr="${BASH_REMATCH[1]}"
            [[ "$hay" == *..* ]] && api_pr=""
        fi
    fi
    # A variable in a non-GET call may expand to a merge path; ask rather than guess.
    if [ "$rc" = 1 ] && [[ "$hay" != *graphql* && "$hay" == *\$* ]] &&
       [[ "$hay" =~ (^|[[:space:]])(-X|--method)[[:space:]=]*[\"\']?[A-Za-z] ]] &&
       ! [[ "$hay" =~ (^|[[:space:]])(-X|--method)[[:space:]=]*[\"\']?GET[\"\']?([[:space:]]|$) ]]; then
        rc=0
    fi
    shopt -u nocasematch
    return $rc
}

# Inspect each simple command on its own. Splitting on && || | ; means a gh
# invocation chained after something harmless is still seen, without matching
# the same text quoted inside another command's arguments.
while IFS= read -r seg; do
    seg="${seg#"${seg%%[![:space:]]*}"}"          # trim leading whitespace
    # Strip leading wrappers and env-var assignments so `sudo gh …` / `FOO=1 gh …`
    # resolve to their real command.
    while :; do
        case "$seg" in
            sudo\ *|env\ *|command\ *|nohup\ *|time\ *)
                seg="${seg#* }"
                seg="${seg#"${seg%%[![:space:]]*}"}"
                ;;
            *)
                # Strip a leading VAR=val assignment — but only a real one: test the FIRST token,
                # so a mid-command `--body=x` cannot chop `gh pr merge` off and slip the merge gate.
                first="${seg%% *}"
                case "$first" in
                    [A-Za-z_][A-Za-z0-9_]*=*)
                        # Advance only if a command follows; a bare `FOO=1` segment has no space to
                        # strip and must break, not spin the loop.
                        case "$seg" in
                            *" "*)
                                seg="${seg#* }"
                                seg="${seg#"${seg%%[![:space:]]*}"}"
                                ;;
                            *) break ;;
                        esac
                        ;;
                    *) break ;;
                esac
                ;;
        esac
    done
    case "$seg" in
        gh|gh\ *)
            is_merge=0; has_admin=0
            [[ "$seg" =~ (^|[[:space:]])pr[[:space:]]+merge([[:space:]]|$) ]] && is_merge=1
            [[ "$seg" =~ (^|[[:space:]])--admin([[:space:]=]|$) ]] && has_admin=1

            # `gh api` merge routes, matched on the raw text, quotes and all, case-insensitively,
            # so no quoting parser is needed; anything unreadable asks. See api_merge_route.
            is_api=0; api_pr=""
            api_merge_route "$seg" && is_api=1
            [ "$is_merge" = 1 ] || [ "$has_admin" = 1 ] || [ "$is_api" = 1 ] || continue

            cmd_pr=""
            if [ "$is_api" = 1 ]; then
                cmd_pr="$api_pr"
            elif [[ "$seg" =~ /pull/([0-9]+) ]]; then
                cmd_pr="${BASH_REMATCH[1]}"
            elif [[ "$seg" =~ (^|[[:space:]])([0-9]+)([[:space:]]|$) ]]; then
                cmd_pr="${BASH_REMATCH[2]}"
            fi

            if authorized "$cmd_pr" "$has_admin"; then
                decide allow "Pre-authorized merge (merge-auth grant active)."
            fi
            decide ask "Merge gate: approving is your per-PR authorization. For an unattended merge, grant ahead with claude/merge-authorize.sh --pr N [--admin] [--hours H]."
            ;;
    esac
done < <(printf '%s\n' "$cmd" | sed -E 's/&&|\|\||;|\|/\n/g')

exit 0
