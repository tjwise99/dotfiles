---
name: requirements-first
description: >-
  The requirements step: step 2 of /work-ticket, between /discover and design-first, and the first
  step of design-first on its own. The main thread is the user's systems engineer: it draws out and
  distills their needs, a spawned systems-requirements-engineer writes the need, requirement and
  verification items they call for, an independent requirements review reads them, and the user
  accepts them before anything is designed (WisewareOrg PROCESS.md ORD-2). A change that adds or
  alters no item ends here with that stated and accepted. Hands design-first an accepted
  requirements record.
---

# Requirements first

Input: the request in the user's words, or the ticket; inside `/work-ticket`, also the `/discover`
brief, whose open decisions about what the product must do are this skill's to resolve. The rest pass
to `design-first`.

**What will be built is stated and accepted before it is designed.** The needs and requirements a
change adds or alters are reviewed and accepted before design or code proceeds against them, and an
item is accepted when its status in the tree says so and it carries the record of its review
(WisewareOrg PROCESS.md ORD-2). The verification items written here are each requirement's test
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

Spawn `systems-requirements-engineer` with the needs brief's path and the tree. It reads the tree
against the needs and writes what they call for, need to requirement to verification item, each
traced to its parent, at the tree's proposed status. Its halts and questions come back to you: answer
what the brief settles, and take a need it returns for confirmation to the user.

- **Where the items go.** On the ticket's branch, cut from the base the discovery brief names, as its
  first commits; push it and open the PR, so the review is recorded on the change (REV-3). On its own
  with items to write, first write the ticket from the needs brief.
- **Where nothing is added or altered**, it states so with the accepted items that already oblige the
  change, or why the change obliges nothing the product does. That statement goes through §4 and §5
  in place of items.
- **No tree, or a tree with no status field**, cannot record acceptance as ORD-2 states. In a
  WisewareOrg repository that shortfall is a defect against the plan (PLN-1): take it to the user
  before any item is written. Elsewhere the needs brief the user accepts is the record.

## 4. Review the items

**The user reads the items first**: a misread need is caught on sight, and no reviewer sharing the
premises can. Each correction goes back to the writer.

Then a **requirements review** by a fresh `systems-requirements-engineer` that wrote none of them
(REV-1). The spawn prompt is the mandate path and its inputs, nothing else:

```
mandate: /home/<you>/.claude/reviews/pr-requirements.md
diff: origin/<base>...HEAD   (in <repo path>), or none
ticket: <issue number or task text>
discovery: <path to the /discover brief, inside /work-ticket>
needs: <path to the needs brief>
authorship: agent-from-lead-plan
report: <path, unless the harness assigns a deliverable>
```

The writer resolves the findings; a standards breach is ruled only on how it is fixed, never whether,
and only the user may waive one. The items return to the same reviewer for **one** full re-read only
when a finding changed what an item obliges. There is no third round. Post the findings and how each
was resolved on the PR.

## 5. Accept

The user accepts the items, or the statement that none is added or altered, in their own words. The
writer then sets each item's status to accepted, re-reads it against its parent and restamps it
(`doorstop-tree`), and commits and pushes. An item is accepted only when both are in the tree.

An accepted item that has to change comes back here, from any later step: it is changed, reviewed and
accepted again before any test case, test or code that depends on it moves (ORD-3).

## 6. Hand off

Write the **accepted requirements record** to the session's plans directory: the user's acceptance in
their words; each accepted item by UID with the commit that accepted it, or the accepted statement;
the branch and PR; and an index of the needs brief and the review report, by path.

- **Inside `/work-ticket`**: hand the record to `design-first`.
- **On its own**: hand it to `design-first`, which designs from it.

**Nothing is designed, planned or built against an item before it is accepted.**
