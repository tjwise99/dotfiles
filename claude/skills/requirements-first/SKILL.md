---
name: requirements-first
description: >-
  The requirements step: step 2 of /work-ticket, between /discover and design-first, and the first
  step of design-first on its own. The main thread is the user's systems engineer: it draws out and
  distills their needs, a spawned systems-requirements-engineer writes the need, requirement and
  verification items they call for, an independent requirements review reads them, and only then
  does the user read and accept them, before anything is designed (WisewareOrg PROCESS.md ORD-2
  for needs and requirements; for verification items, the decision recorded here). A change that
  adds or alters no item ends here with that stated and accepted. Hands design-first an accepted
  requirements record.
---

# Requirements first

Input: the request in the user's words, or the ticket; inside `/work-ticket`, also the `/discover`
brief, whose open decisions about what the product must do are this skill's to resolve. The rest pass
to `design-first`.

**What will be built is stated and accepted before it is designed.** The needs and requirements a
change adds or alters are reviewed and accepted before design or code proceeds against them, and an
item is accepted when its status in the tree says so and it carries the record of its review
(WisewareOrg PROCESS.md ORD-2). **Verification items are written and accepted here too, before
design**: a decision beyond ORD-2's minimum, which names needs and requirements.
It reads the tree as PROCESS.md defines it: three levels, each traced to the one above (REQ-2), the
third being verification items, the test cases that show a requirement is met (Terms); the user
accepts the chain whole. Each is the requirement's test
cases, derived from it before the code (TST-9). A change to behaviour a requirement states changes
the requirement here, first (ORD-3).

**Every ticket runs this step.** A change that adds or alters no item ends it with that statement
reviewed and accepted, as items would be.

**Every decision that is the user's is asked the moment it surfaces**, one question at a time, its
honest pros and cons in prose, a lean; then wait. **The text of a need, requirement or verification
item is never a minor fork**: the user accepts it. A minor fork about the tree's mechanics (which
document, a level, a UID) goes to `systems-requirements-engineer`.

## 1. Take stock

Inside `/work-ticket`, the discovery brief is the stock-take. On its own, fan out read-only recon as
`/discover` §2 does, the requirements tree included; `design-first` reuses it.

## 2. Draw out the needs

Adopt the `systems-requirements-engineer` persona inline (read its agent file). Draw out the user's
needs one question at a time and put each through `distill-need`: a mechanism the request names is a
design input for `design-first`, never a need. Write the **needs brief** to a file in the session's
plans directory (`~/.claude/plans/`): the request in the user's words, the distilled needs, every
ruling, the recon or discovery files, and the documents that already decide anything.

## 3. Write the items

**Settle first where acceptance can be recorded.**

- **A WisewareOrg repository whose tree has a status field**: the rest of this step runs as written.
- **A WisewareOrg repository with no tree, or a tree with no status field**, cannot record acceptance
  as ORD-2 states. That shortfall is a defect against the plan (PLN-1): take it to the user before
  anything is written.
- **Outside WisewareOrg**: items go in the tree the repo keeps. Where it has no status field, the
  acceptance stated on the PR as a decision, with the user's words in the record (§6), is the
  record of it.
  With no tree, nothing is written: the needs brief is what §4 reviews and the user accepts in §5,
  and it is the record.

Spawn `systems-requirements-engineer` **as a named teammate**, with the needs brief's path and the
tree. It stays alive through §5: corrections, findings and the status change all go to it. It reads
the tree against the needs and writes what they call for, need to requirement to verification item,
each traced to its parent, at the tree's proposed status. Its halts and questions come back to you:
answer what the brief settles, and take a need it returns for confirmation to the user. **Every
ruling and correction reaches the writer quoted in the user's words**, never restated as a wording
instruction (a clause to carry, a text to preserve): that is the writer's method (CLAUDE.md §
Delegation).

- **Where the items go.** On the ticket's branch, cut from the base the discovery brief names, as its
  first commits; push it and open the PR, so the review is recorded on the change (REV-3). On its own
  with items to write, first write the ticket from the needs brief, stating the needs and rulings as
  decisions, never quoting the brief or naming who decided (CLAUDE.md § Writing).
- **Where nothing is added or altered**, it states so with the accepted items that already oblige the
  change, or why the change obliges nothing the product does. That statement goes through §4 and §5
  in place of items.
- **Items on the base that are not accepted**, retired items aside, and that the change
  neither adds nor alters, are the tree's shortfall against the plan, a defect fixed before this
  change proceeds (PLN-1). List them with their status, record the defect as a `bug` issue (DEF-1),
  and fix it on its own branch and PR: there this step runs on those items, reviewed in §4 and
  accepted by the user in §5, or changed or retired under ORD-3. This change waits for that PR to
  merge and never sets a base item's status itself.

## 4. Review the items

**The review comes before the user reads**, so the user is never the first reader of a draft. This
step's order is its own; `design-first` §6 keeps the user's read first.

In every repository, a **requirements review** by a fresh `systems-requirements-engineer` that wrote
none of them (REV-1). The spawn prompt is the mandate path and its inputs, nothing else:

```
mandate: /home/<you>/.claude/reviews/pr-requirements.md
stage: requirements
scope: org | repo
repo: <repo path>
base: <base branch>
diff: origin/<base>...HEAD, or none
ticket: <issue number or task text>
discovery: <path to the /discover brief, inside /work-ticket>
needs: <path to the needs brief>
authorship: agent-from-lead-plan
report: <path, unless the harness assigns a deliverable>
```

The writer resolves the findings; a standards breach is ruled only on how it is fixed, never whether,
and only the user may waive one. A finding on a pushed commit message goes to the user, since no
fixer rewrites pushed history. The items return to the same reviewer for **one** full re-read only
when a finding changed what an item obliges. There is no third round. Post the findings and how each
was resolved on the PR, as decisions, with no quote and no attribution; where no PR is open (nothing
was added or altered), write them into the record (§6), which `/implement` carries into the body of
the PR it opens.

**Then the user reads the reviewed items**: a misread need is caught on sight, before anything is
accepted. Each correction goes to the writer, quoted. A corrected item, with its parent and its
children, goes back to the same reviewer before the user reads it again; that re-review counts
against neither the review's one re-read nor its no-third-round limit.

## 5. Accept

The user accepts the items, or the statement that none is added or altered, in their own words. The
writer then sets each item's status to accepted, re-reads it against its parent and restamps it
(`doorstop-tree`), and commits and pushes: that commit is the item's **accepting commit**. Its
message states the decision ("accept SRS012 and TST009"), with no quote and no attribution, and so
does the PR comment that records it (CLAUDE.md § Writing); the user's words go only in the record
(§6). An item is
accepted when its status says so, its `text` and fingerprinted attributes are those of its
accepting commit apart from dropping its pending marker once its test exists (`doorstop-tree`), and
the review's findings are on the change (ORD-2's record of its review).

An accepted item that has to change comes back here, from any later step: the commit that changes it
sets its status back to proposed, and it is reviewed and accepted again before any test case, test or
code that depends on it moves (ORD-3).

## 6. Hand off

Write the **accepted requirements record** to the session's plans directory: the user's acceptance in
their words; each accepted item by UID with its accepting commit, or the accepted statement with its
review findings; the base's items that were not accepted, with their `bug` issue and its PR; the
branch and PR; and an index of the needs brief and the review report, by path.

- **Inside `/work-ticket`**: hand the record to `design-first`.
- **On its own**: hand it to `design-first`, which designs from it.

**Nothing is designed, planned or built against an item the change adds or alters before it is
accepted.**
