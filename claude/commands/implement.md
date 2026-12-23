---
description: Execute an approved plan — test-writer writes each work-item's failing tests, code-monkey makes them green, repeated per item, in this tree or in isolated worktrees converging on one PR. Implementers escalate decisions instead of inventing.
argument-hint: <issue-number | task description>  (run /plan first)
---

# Implement

Input: **`$ARGUMENTS`** and the approved plan from `/plan` (work-items, scope boundaries, dependency
order, shape, pairing, PR ownership, review params) with the approved design file it names. Build
exactly the plan.

**Runs in orchestrator mode: delegate; write no code here.** Coordinate through subagents,
`SendMessage` and `gh`.

**No code without the design's software design, and no test without its test design.** If either is
missing, stop and return to `design-first`; a design is never produced here, per item. **Nothing is
built against an item the change adds or alters before it is accepted** (WisewareOrg PROCESS.md
ORD-2 for needs and requirements; for verification items, the decision `requirements-first`
records).

## 1. Shape

Follow the plan's shape:

- **Sequential (default).** One `test-writer` and one `code-monkey` work the items in dependency order
  in this session's working tree, so the diff is reviewed in place.
- **Parallel (only where the plan marked items independent and chose a team).** Each independent item
  gets its own worktree on its own branch off the base, with its own pair. They converge to **one PR**:
  as each finishes, the orchestrator integrates its branch onto the PR branch and resolves any
  conflict. Integration is never a teammate's job.

**Agents sharing a worktree commit one at a time**, announcing each commit to each other by message,
with explicit paths only, and never amend, reset, rebase or force-push.

Spawn as **named teammates**, so each can `SendMessage` and stays alive; they stay alive through
`/pr-ready`, where review findings come straight back into the test → implement loop. **The standing
authorities come first**, so a halt always has somewhere to go: the architect the plan names for design
forks, `testing-architect` for test forks and simplification suggestions, and
`systems-requirements-engineer` for the tree's mechanics (activating a pending verification item, a
restamp) where the plan touches a requirements tree. Then `test-writer`, then `code-monkey`.

## 2. The loop, per work-item

1. **`test-writer`** writes the item's failing tests to the test design and **commits them as a RED
   checkpoint**, then hands off to `code-monkey` by message.
2. **`code-monkey`** makes them green and commits the GREEN. It **never writes or edits any test**, its
   own included; if it believes a test is missing or wrong, it messages `test-writer`.
3. Repeat for the next item until the plan is done.

Batch (all of an item's tests, then the code) is the default; interleave test↔code only where the
plan marked the item. CI on the early-opened PR is red between RED and GREEN commits by design. A
test↔code disagreement escalates (§4) and is **never** resolved by weakening a test. Only the user
waives the pairing for an item, in their own words; an item the plan records as having no test
surface goes to `code-monkey` alone.

## 3. Brief each teammate

- **Each standing authority**: the plan and design file paths and its topic. It rules from the tree,
  records each ruling in the plan file per `/plan` §5, and replies to the asker; what is the user's
  goes to the lead (§4).
- Ticket number and summary; the **branch** `requirements-first` cut with the accepted items, or,
  where it cut none, the **base branch** (`git switch -c <branch> <base>` first); in its own worktree
  off that branch for the parallel case.
- Its **work-item(s)**: what changes, the **scope boundary** (ticket only; a minimal cleanup inside a
  unit it touches, such as the docstring of the function it edits, is welcome, a sweep beyond it is
  not), the contract it honours, and the design's parts for the item.
- **`test-writer`**: the contracts to encode and the test design they are written to; **halt on any
  assertion the plan does not determine, and any case, helper, fixture or structure the design does
  not name, rather than invent it.**
- **`code-monkey`**: the failing tests are its acceptance criteria; make them green without touching
  any test.
- Repo conventions: the language's idiom wins over local habit unless the project hard-documents the
  convention (style guide, `CONTRIBUTING.md`, linter config); names in the project's vocabulary;
  comments only where the code cannot be read without one, where one states a mechanism, or where the
  language's documentation standard calls for it (docstring, godoc, JSDoc).
- Its teammates' names, which authority rules which topic, and the **escalation rule** (§4). A message
  is ≤10 lines; anything longer goes to a file. **No routine report goes to the lead.**
- The **review routing the plan named**: findings arrive straight from reviewers. A finding whose fix
  changes a test goes to `test-writer`, which hands any resulting rework to `code-monkey`; a finding
  needing only code, comment or doc rework goes straight to `code-monkey`. Within the peer bound (the
  fix changes no interface, contract, shared value, abstraction or plan decision) the fixer settles it
  with the raising reviewer and returns the fix for a re-read; a fork beyond the bound is ruled by the engineering agent the
  raising reviewer spawns (`/pr-ready` Forks); anything else escalates (§4). Findings never pass through the lead.

## 4. Escalate, never invent

The rule every teammate carries: **anything the plan does not settle (a fork, an ambiguity, a design
decision, a change outside the item's scope) means STOP and `SendMessage` the standing authority for
its topic.** A choice made because *the code already does it* or *I would build it this way* is an
invented decision. The authority rules from the tree, records the ruling in the plan file per `/plan`
§5 (never on the ticket), and replies to the asker. **Only what is the user's (CLAUDE.md § Delegation)
or what the authority cannot settle from the tree reaches the lead**, which takes it to the user and
relays the answer. **A change to what a need, requirement or verification item says is the user's**:
the lead takes it back to `requirements-first`, and the tests and code that depend on the item wait
until it is accepted again (ORD-3). Unblocked items keep moving.

## 5. Run it

- **The PR is open from the start**: `requirements-first` opened it with the accepted items; where it
  wrote none, push the branch and `gh pr create --base <base>` so CI runs while work continues, its
  body carrying the requirements record's accepted statement and its review findings (REV-3).
- **The case list bounds the suite.** A test the design does not list is not written: `test-writer`
  halts on it, and `testing-architect` rules whether the design gains the case or an existing one
  covers the need.
- **Commit per work-item**: RED and GREEN as above, each with a clear message.
- **Verify CI-faithfully.** Where a repo documents a local check that diverges from CI, use its
  CI-faithful recipe or read the CI job; never sign off on the known-divergent local command.
- **Thoroughness is a method, not a resolve:** enumerate the properties the item must hold and check
  each against the real artifact with real data, not a fixture, hunting the class behind the instance.
  A property with no case goes to `testing-architect` as a case the design missed, never straight into
  a test.
- **No teammate runs `/pr-ready` or merges.** Each reports what changed and the PR URL.

Hand off to **`/pr-ready`** once the PR is open with CI running, the teammates still alive.
