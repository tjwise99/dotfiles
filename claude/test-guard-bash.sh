#!/usr/bin/env bash
# Tests for guard-bash.sh's merge gate. Runs the hook under a throwaway HOME so a real
# ~/.claude/merge-auth grant never leaks in. Usage: claude/test-guard-bash.sh
set -u
here=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
home=$(mktemp -d); trap 'rm -rf "$home"' EXIT
mkdir -p "$home/.claude" "$home/dotfiles"
ln -s "$here" "$home/dotfiles/claude"
fail=0

# run <command> -> prints allow|ask|pass (pass = hook emitted no decision)
run() {
    local out
    out=$(jq -cn --arg c "$1" '{tool_input:{command:$c}}' | HOME="$home" "$here/guard-bash.sh")
    case "$out" in
        *'"permissionDecision":"ask"'*) echo ask ;;
        *'"permissionDecision":"allow"'*) echo allow ;;
        '') echo pass ;;
        *) echo "other" ;;
    esac
}
expect() { # <want> <command>
    local got; got=$(run "$2")
    if [ "$got" != "$1" ]; then echo "FAIL want=$1 got=$got :: $2"; fail=1; fi
}
grant() { printf 'pr=%s\nadmin=0\nexpires=%s\n' "$1" "$(( $(date +%s) + 600 ))" > "$home/.claude/merge-auth"; }
nogrant() { rm -f "$home/.claude/merge-auth"; }

nogrant
expect ask  'gh pr merge 5'
expect ask  'gh pr merge 5 --admin'
# GraphQL merge / queue / auto-merge mutations
expect ask  "gh api graphql -f query='mutation(\$id:ID!){enqueuePullRequest(input:{pullRequestId:\$id}){clientMutationId}}' -f id=PR_x"
expect ask  "gh api graphql -f query='mutation(\$id:ID!){mergePullRequest(input:{pullRequestId:\$id}){clientMutationId}}' -f id=PR_x"
expect ask  "gh api graphql -f query='mutation(\$id:ID!){enablePullRequestAutoMerge(input:{pullRequestId:\$id}){clientMutationId}}' -f id=PR_x"
expect ask  "FOO=1 gh api graphql -F query='mutation{ enqueuePullRequest(input:{pullRequestId:\"x\"}){clientMutationId} }'"
expect ask  "true && gh api graphql -f query='mutation { mergePullRequest(input:{}) { clientMutationId } }'"
expect ask  "gh api graphql -f query='mutation {
  enqueuePullRequest(input:{pullRequestId:\"x\"}) { clientMutationId }
}'"
# query taken from a file or stdin cannot be inspected
expect ask  'gh api graphql -F query=@q.graphql'
expect ask  'gh api graphql --input q.json'
# REST merge
expect ask  'gh api -X PUT repos/o/r/pulls/5/merge'
expect ask  'gh api repos/o/r/pulls/5/merge -X PUT -f merge_method=squash'
expect ask  'gh api --method PUT repos/o/r/pulls/5/merge'
expect ask  'gh api --method=put repos/o/r/pulls/5/merge'
expect ask  'gh api -XPUT /repos/o/r/pulls/5/merge'
expect ask  'gh api -X POST repos/o/r/merges -f base=main -f head=x'

# Valid forms that must pass untouched
expect pass 'gh pr view 5'
expect pass "gh api graphql -f query='{ viewer { login } }'"
expect pass "gh api graphql -f query='query { repository(owner:\"o\",name:\"r\") { pullRequest(number:5) { mergeable } } }'"
expect pass "gh api graphql -f query='mutation(\$id:ID!){dequeuePullRequest(input:{id:\$id}){clientMutationId}}' -f id=x"
expect pass "gh api graphql -f query='mutation(\$id:ID!){disablePullRequestAutoMerge(input:{pullRequestId:\$id}){clientMutationId}}' -f id=x"
expect pass 'gh api repos/o/r/pulls/5/merge'
expect pass 'gh api -X GET repos/o/r/pulls/5/merge'
expect pass 'gh api -X PUT repos/o/r/issues/5/labels'
expect pass 'gh api repos/o/r/pulls/5'
expect pass "echo 'enqueuePullRequest mergePullRequest enablePullRequestAutoMerge'"
expect pass "git commit -m 'gh api -X PUT repos/o/r/pulls/5/merge'"
expect pass "gh api graphql -f query='{ viewer { login } }'; echo enqueuePullRequest"

# Review probes: quoting, variables, trailing slash, uninspectable queries
expect ask  'gh api -X PUT "repos/o/r/pulls/5/merge"'
expect ask  "gh api -X PUT 'repos/o/r/pulls/5/merge'"
expect ask  'gh api -X "PUT" repos/o/r/pulls/5/merge'
expect ask  'gh api --method "put" repos/o/r/pulls/5/merge'
expect ask  'gh api -X PUT repos/o/r/pulls/$PR/merge'
expect ask  'gh api -X PUT "repos/o/r/pulls/${PR}/merge"'
expect ask  'gh api -X PUT repos/o/r/pulls/5/merge/'
expect ask  'gh api -X PATCH repos/o/r/pulls/5/merge'
expect ask  'gh api repos/o/r/pulls/5/merge -f merge_method=squash'
expect ask  'gh api -X "POST" "repos/o/r/merges" -f base=main'
expect ask  'gh -R o/r api -X PUT repos/o/r/pulls/5/merge'
expect ask  "gh api graphql -f query=\"mutation {
  enqueuePullRequest(input:{pullRequestId:\\\"x\\\"}) { clientMutationId }
}\""
expect ask  'gh api graphql -f query="$(cat q.graphql)"'
expect ask  'gh api graphql -f query="`cat q.graphql`"'
expect ask  'gh api graphql -f "query=@q.graphql"'
expect ask  'gh api graphql -f query="$Q"'
expect ask  'gh api graphql -f query=$Q'
expect ask  'gh api graphql -f query="mutation{ EnqueuePullRequest(input:{}){clientMutationId} }"'
expect pass 'gh api -X "GET" "repos/o/r/pulls/5/merge"'
expect pass 'gh api --method get repos/o/r/pulls/5/merge'
expect pass 'gh api graphql -f query="{ viewer { login } }"'
expect ask  'gh api graphql -f query="{ viewer { login } }" -f x=$(date)'
expect pass 'gh apis-list repos/o/r/pulls/5/merge -X PUT'


expect ask  'gh api -X PUT "$URL"'
expect ask  'gh api --method PUT $U'
expect ask  'gh api -X DELETE "repos/o/r/$X"'
expect pass 'gh api -X GET "$URL"'
expect pass 'gh api "$URL"'
expect ask  'gh api -X PUT repos/o/r/pulls/5/../6/merge'

# Grants are honoured where the PR number is determinable
grant 5
expect allow 'gh pr merge 5'
expect ask   'gh pr merge 6'
expect allow 'gh api -X PUT repos/o/r/pulls/5/merge'
expect ask   'gh api -X PUT repos/o/r/pulls/6/merge'
expect allow 'gh api -X PUT "repos/o/r/pulls/5/merge/"'
expect ask   'gh api -X PUT repos/o/r/pulls/$PR/merge'
expect ask   'gh api -X PUT repos/o/r/pulls/5/../6/merge'
expect ask   'gh api -X PUT repos/o/r/pulls/5/merge/../../5/merge'
expect ask   'gh api -X PUT "$URL"'
expect ask   "gh api graphql -f query='mutation{enqueuePullRequest(input:{}){clientMutationId}}'"
printf 'pr=\nadmin=0\nexpires=%s\n' "$(( $(date +%s) + 600 ))" > "$home/.claude/merge-auth"
expect allow "gh api graphql -f query='mutation{enqueuePullRequest(input:{}){clientMutationId}}'"
printf 'pr=5\nadmin=0\nexpires=%s\n' "$(( $(date +%s) - 5 ))" > "$home/.claude/merge-auth"
expect ask   'gh api -X PUT repos/o/r/pulls/5/merge'

[ "$fail" = 0 ] && echo "guard-bash: all cases pass"
exit "$fail"
