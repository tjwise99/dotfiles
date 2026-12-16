---
name: link-pr
description: >-
  Record a pull request's ticket in its GitHub Development field, from a session with no browser.
  Needed whenever the PR's base is an integration or epic branch rather than the default one, where a
  `Closes #N` body keyword writes nothing and any gate reading the linked issue fails on the missing
  record. Carries the GraphQL mutation `gh` has no subcommand for, the node-id lookups it takes, and
  the read-back that distinguishes a working call from a silent no-op. Invoke straight after
  `gh pr create` on a non-default base.
---

# Link a PR to its ticket

`Closes #N` in a PR body writes the Development-field record only when the base is the default
branch. A sub-issue's PR targets its integration branch, so the keyword writes nothing there while the
body still reads as though it did. A process gate reads GitHub's recorded state, so no body wording
satisfies it. The requirement is the repo's (its `CONTRIBUTING.md` or process ADR); this skill is the
mechanism, and it is advisory: an unlinked PR is refused at merge, not lost.

## Writing the record

No `gh pr` subcommand writes it (`gh issue develop` manages an issue's linked branches, not a PR's
closing reference). Without a browser, write it with a GraphQL mutation, which takes node ids. Run
inside the repo, `n` the issue number, `p` the PR number. In a fork checkout `gh repo view` follows
`gh repo set-default`: check it names the repo the PR is on.

```sh
n=<issue>; p=<pr>
repo=(-f o="$(gh repo view --json owner --jq .owner.login)" -f r="$(gh repo view --json name --jq .name)")
issue=$(gh api graphql "${repo[@]}" -F n=$n \
  -f query='query($o:String!,$r:String!,$n:Int!){repository(owner:$o,name:$r){issue(number:$n){id}}}' \
  --jq '.data.repository.issue.id')
pr=$(gh api graphql "${repo[@]}" -F p=$p \
  -f query='query($o:String!,$r:String!,$p:Int!){repository(owner:$o,name:$r){pullRequest(number:$p){id}}}' \
  --jq '.data.repository.pullRequest.id')
if [[ $issue == I_* && $pr == PR_* ]]; then
  gh api graphql -f i="$issue" -f pr="$pr" \
    -f query='mutation($i:ID!,$pr:ID!){addCloseIssueReferences(input:{issueId:$i,pullRequestIds:[$pr]}){clientMutationId}}'
else
  echo "lookup failed, not linking: issue=$issue pr=$pr" >&2
fi
```

A failed lookup leaves error JSON in the variable, not an empty string, so the guard tests the
node-id prefix. For a ticket in another repository, run the issue lookup with `-f o=<owner> -f r=<name>`
for that repository in place of `"${repo[@]}"`.

**Read it back; the exit code proves nothing.** The mutation returns a null `clientMutationId` on
success, so a working call and a no-op print the same:

```sh
gh api graphql "${repo[@]}" -F p=$p \
  -f query='query($o:String!,$r:String!,$p:Int!){repository(owner:$o,name:$r){pullRequest(number:$p){closingIssuesReferences(first:5){nodes{number}}}}}' \
  --jq '.data.repository.pullRequest.closingIssuesReferences.nodes'
```

The ticket's number in that list is what the gate wants. To undo a wrong link, use
`removeCloseIssueReferences`, same input shape.

If the mutation names look made up, check the live schema:

```sh
gh api graphql -f query='{__type(name:"Mutation"){fields{name}}}' --jq '.data.__type.fields[].name' \
  | grep -i closeissue
```

## Project-specific obligations

A PR on a gated repo owes more than the link (branch shape, ticket labels and parent, title format);
those are the repo's `CONTRIBUTING.md`. Where a repo carries its own `link-pr` skill, use that one
there.
