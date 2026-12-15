#!/usr/bin/env bash
# Tick a Renovate Dependency Dashboard checkbox, then make Renovate run.
# Usage: renovate-kick.sh [-R owner/repo] [--all | --branch NAME ...] [--runner owner/repo[:workflow]] [--dry-run]
# Exit: 0 ticked (and dispatched, with --runner); 1 not found or failed; 2 usage; 3 tick not seen on read-back.
set -euo pipefail

usage() { sed -n '3,4p' "$0" >&2; exit 2; }
need() { [[ $# -ge 2 && -n $2 ]] || { echo "$1 needs a value" >&2; usage; }; }

repo="" runner="" dry=0 targets=()
while (($#)); do
  case $1 in
    -R) need "$@"; repo=$2; shift 2 ;;
    --all) targets+=("rebase-all-open-prs"); shift ;;
    --branch) need "$@"; targets+=("rebase-branch=$2"); shift 2 ;;
    --runner) need "$@"; runner=$2; shift 2 ;;
    --dry-run) dry=1; shift ;;
    -h|--help) sed -n '2,4p' "$0"; exit 0 ;;
    *) echo "unknown argument: $1" >&2; usage ;;
  esac
done
((${#targets[@]})) || targets=("rebase-all-open-prs")
[[ -n $repo ]] || repo=$(gh repo view --json nameWithOwner --jq .nameWithOwner)

issue=$(gh issue list -R "$repo" --state open --search 'in:title "Dependency Dashboard"' --json number,title \
  --jq '[.[] | select(.title == "Dependency Dashboard")] | .[0].number // empty')
[[ -n $issue ]] || { echo "$repo: no open issue titled Dependency Dashboard" >&2; exit 1; }

body=$(gh api "repos/$repo/issues/$issue" --jq .body)
new=$body
for t in "${targets[@]}"; do
  marker="<!-- $t -->"
  if [[ $new == *"[x] $marker"* ]]; then
    echo "already ticked: $t"
  elif [[ $new != *"[ ] $marker"* ]]; then
    echo "no such checkbox on $repo#$issue: $t" >&2; exit 1
  fi
  new=${new//"[ ] $marker"/"[x] $marker"}
done

echo "dashboard: $repo#$issue; ticking: ${targets[*]}"
if ((dry)); then
  diff <(printf '%s\n' "$body") <(printf '%s\n' "$new") || true
else
  # No precondition exists on an issue PATCH: a Renovate rewrite landing between the read and this write is overwritten.
  if [[ $new != "$body" ]]; then
    jq -n --arg b "$new" '{body: $b}' | gh api -X PATCH "repos/$repo/issues/$issue" --input - >/dev/null
  fi
  after=$(gh api "repos/$repo/issues/$issue" --jq .body)
  missing=0
  for t in "${targets[@]}"; do
    if [[ $after == *"[x] <!-- $t -->"* ]]; then
      echo "ticked: $t"
    else
      echo "not ticked on read-back (lost, or Renovate already acted): $t" >&2; missing=1
    fi
  done
  ((missing)) && { echo "not dispatching; see SKILL.md 'What the read-back means'" >&2; exit 3; }
fi

[[ -n $runner ]] || exit 0
rrepo=${runner%%:*}
workflow=${runner#*:}; [[ $workflow != "$runner" ]] || workflow=renovate.yml
path=$(gh api "repos/$rrepo/actions/workflows/$workflow" --jq .path)
yaml=$(gh api "repos/$rrepo/contents/$path" --jq .content | base64 -d)
args=()
input_re=$'(^|\n)[[:space:]]+dryRun:[[:space:]]*(\n|$)'
[[ $yaml =~ $input_re ]] && args=(-f dryRun=none)
if ((dry)); then
  echo "would run: gh workflow run $workflow -R $rrepo ${args[*]}"
  exit 0
fi
last() { gh run list -R "$rrepo" -w "$workflow" -e workflow_dispatch -L 1 --json databaseId --jq '.[0].databaseId // 0'; }
before=$(last)
gh workflow run "$workflow" -R "$rrepo" "${args[@]}"
for _ in 1 2 3 4 5 6 7 8 9 10 11 12; do
  sleep 5
  now=$(last)
  if [[ $now != "$before" ]]; then echo "dispatched: $rrepo run $now"; exit 0; fi
done
echo "dispatch accepted but no new run listed on $rrepo after 60s; check 'gh run list -R $rrepo' before dispatching again" >&2
exit 1
