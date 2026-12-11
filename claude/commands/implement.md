---
description: Execute an approved plan — one implementer in this tree by default, or a team in isolated worktrees converging on one PR when the plan decomposed. Implementers escalate decisions instead of inventing.
argument-hint: <issue-number | task description>  (run /plan first)
---

# Implement

Input: **`$ARGUMENTS`** and the approved, decomposed plan from `/plan` — the work-items, their scope
boundaries and dependency marks, the shape decision, and PR ownership. Build exactly the plan.

**Runs in orchestrator mode: you delegate implementation, you do not write code here.** Coordinate
through subagents, `SendMessage`, and `gh`; the gate blocks inline edits on this thread by design.

## 1. Shape

Follow the plan's shape decision:

- **Sequential (default).** One implementer works the items in dependency order, in this session's
  working tree, so the diff is reviewed in place. Most tickets are this.
- **Parallel (only when the plan marked items independent and chose a team).** One implementer per
  independent item, each in **its own worktree** on **its own branch off the base** — parallel
  implementers sharing a tree collide (worktree rules: Worktrees in `CLAUDE.md`). They converge to **one PR**: as each finishes, the orchestrator
  integrates its branch onto the single PR branch and resolves any conflict. One review surface per
  ticket; the integration is the orchestrator's job, never a teammate's.

Either way, spawn implementers as **named teammates**, not one-shot subagents: a name makes each a team
member that can `SendMessage` — the channel §3's escalation and the `/pr-ready` review both ride — and
keeps it alive to answer a reviewer directly instead of routing findings back through you. Leave them
running when implementation finishes; `/pr-ready` reaches them for the review pass.

**Test-first pairing is the default for any work that changes behaviour** (§3 of `/plan`, TDD). One
implementer told to "write the tests first" is not the pairing: the tests come from a separate context
or they check the code's view of itself. Only the human waives it, per work-item, in their own words.
**No code is written without the approved plan's software design, and no test is written without its
test design.** If the plan carries none, stop and
return to `/plan` — a design is never produced here, per work-item, because tests designed item by
item, in isolation, sprawl and duplicate. Spawn the `test-first` teammate as
a named teammate too, and **spawn it first** — its failing tests are the target the implementer builds
against, so they must exist before `code-monkey` starts. Its job **ends at the RED→GREEN handoff**; it
does not persist into `/pr-ready`, whose review runs on code that now exists — that is squarely outside
test-first's before-the-code charter. Where the review then faults a test-first-authored test, the plan
already says who owns it (`/plan` §3), which is never `code-monkey` (it cannot edit tests).

## 2. Brief each implementer

So it need not re-derive context:

- Ticket number and summary; the **base branch** — have it `git switch -c <branch> <base>` first (in
  its own worktree for the parallel case).
- Its **work-item(s)** from the plan: what changes, the **scope boundary** (ticket-only, no drive-by
  changes; a minimal cleanup inside a unit it touches, such as the docstring of the function it edits,
  is welcome, a sweep beyond it is not), the contract it must honour, and how it is proven;
  the plan's **software design** (its parts for the item) and **test design**.
- Repo conventions — the language's idiom wins over local habit unless the project hard-documents the
  convention (a style guide, `CONTRIBUTING.md`, a linter config); names in the project's vocabulary;
  comments minimal: a comment appears only where the code cannot be read on its own without it, where
  it states a mechanism, or where it is the language's or tool's own documentation standard (a
  docstring, godoc, JSDoc).
- **For a TDD-paired item:** brief the `test-first` teammate with the item's contracts to encode, the
  plan's **test design** it writes them to, and the instruction to **halt on any assertion the plan
  does not determine, or any test case, helper, fixture or structure the design does not name, rather than
  invent it**; brief
  the `code-monkey` implementer that those failing tests are its acceptance criteria — make them green,
  **do not modify them**, **do not author its own tests for the item's specified behaviour** (that is
  `test-first`'s; if it believes a test is missing it messages `test-first` or escalates rather than
  adding one, so the RED checkpoint stays the single record of what was specified), and raise a
  test↔code dispute (§3) rather than either side weakening a test.
- The **escalation rule** (§3) and the return contract: **report what changed and the commit/PR refs
  in ≤10 lines; write anything longer to a file.** Fat reports re-pollute the context this delegation
  protects. The contract ends when `/pr-ready` starts (`/pr-ready`'s Code review section rules review-time reporting). Escalations (§3: ambiguity, design, contract, plan) still go to the lead in every phase; only routine fix reports stop going to it once review starts.
- The **review feedback loop the plan named**: it stays alive after implementing, receives the three
  reviewers' findings **directly by `SendMessage`**, resolves any mechanical or readability finding,
  restructures included, whose fix changes no interface, contract, shared value, abstraction, or
  decision the plan made, with the reviewer that raised it, returning each fix to that reviewer for a
  re-read, and escalates any ambiguity, any design decision, anything touching a contract, shared value,
  abstraction, or the plan (§3) rather than patching it. Consumed in the `/pr-ready` review pass.

## 3. Escalate, never invent

The rule every implementer carries, and the reason this flow exists:

**If you hit anything the plan does not settle — a fork, an ambiguity, a design decision, a change
needed outside your item's scope — STOP and `SendMessage` the orchestrator. Do not resolve it
yourself; do not invent an answer or scope.** A choice made because *the code already does it* or *I
would build it this way* is exactly the invented decision this flow exists to prevent. The orchestrator
has a minor fork ruled by the typed engineering agent for its topic (the ruling is recorded in the ticket's rulings block per `/plan` §5, never
as a separate comment while work is in progress), surfaces the rest, and any fork the agent cannot
settle from the tree, to the human, and relays the answer back. Unblocked items keep moving
meanwhile.

## 4. Run it

- **Open the PR at the start**, not the end — push the branch and `gh pr create --base <base>` so CI
  runs while implementation continues and results are ready for `/pr-ready`.
- **Run TDD-paired items red before green.** For a work-item the plan paired with `test-first`: the
  `test-first` teammate writes its failing tests and **commits them as a RED checkpoint** first, then
  `code-monkey` implements against them and commits the GREEN. CI on the early-opened PR is expected to
  be red between those commits — that is the visible red→green sequence, not a fault. Default is batch
  (all of the item's tests, then the code); switch to an interleaved test↔code loop only where the plan
  marked that item for it. A test↔code disagreement is escalated per §3, **never** resolved by
  weakening a test.
- **The case list bounds the suite; the size estimate does not gate it.** A test the design does not
  list is not written: `test-first` halts on it, and the `testing-architect` rules whether the design
  gains the case or the need is met by one it already has. Size against the approval sheet's estimate
  is reported in `/pr-ready`'s readiness digest and never stops the work.
- **Commit per work-item** — a granular commit as each plan item finishes, with a clear message.
  Checkpoints survive a dead session and give a clean per-item history; squash-merge collapses them
  anyway, so there is no cost to committing often.
- **Verify checks CI-faithfully.** Where a repo documents a local check that diverges from CI —
  typically a package CI installs in isolation but which resolves from a parent directory locally — use
  the repo's CI-faithful recipe or read the CI job. Never sign off on the known-divergent local command.
- **Thoroughness is a method, not a resolve:** enumerate the properties the item must hold and check
  each against the real artifact with real data (not a fixture), hunting the class behind the instance.
  The permanent checks are the test design's; a property with no case in it goes to the `testing-architect` as a case the
  design missed, never added as a test directly.
- **The implementer does not run `/pr-ready` and does not merge.** It reports what changed and the PR
  URL, and stops.

Hand off to **`/pr-ready`** once the PR is open with CI running.
