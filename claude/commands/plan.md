---
description: Turn an approved design into a scoped, approved plan — work-items, implementation shape, test-writer/code-monkey pairing, PR ownership and how review runs — checked by paired completeness and overbuild reads, then gated by plan-mode approval before any code. Designs nothing.
argument-hint: <issue-number | task description>  (run /discover, requirements-first and design-first first)
---

# Plan

Input: **`$ARGUMENTS`**, the `/discover` brief (surface map, premise verdicts, open decisions) and the
**approved design file** from `design-first`, which holds their rulings and indexes the accepted
requirements record. Plan from them; do not re-run discovery, write requirements or design.

**The plan is a contract**: it fixes scope, so the implementers build exactly this and escalate
anything outside it. Runs in orchestrator mode: delegate any reading still needed. The plan goes to
approval only after the paired completeness and overbuild reads (§4).

## 1. Ground the plan

- **No approved design file, no plan.** Stop and run `design-first`.
- **Nothing is planned against an item the change adds or alters before it is accepted.** A
  work-item that would add or alter a need, requirement or verification item beyond the accepted
  requirements record goes back to `requirements-first`, and the plan waits on it (WisewareOrg
  PROCESS.md ORD-2 for needs and requirements, and for verification items the decision
  `requirements-first` records; ORD-3).
- **Every premise is proven first.** The discovery brief carries a verdict for each premise. If one is
  missing or shaky, send it back to `/discover` for its experiment; if one failed, the ticket is a
  close-or-rescope call for the user.
- **Enter plan mode only when nothing is open.** Plan mode blocks non-read-only commands for this
  session and every subagent it spawns, so no experiment can run and the only exit is
  proposing an unfinished plan. A decision still open is a blocker: surface it and stop.
- **Settle every ruling before the plan text is written.** A fork planning reveals is never picked: a
  minor fork goes to the typed engineering agent for its topic, which rules it, recorded in the plan
  file per §5 and nowhere on the ticket; the rest, and any fork the agent cannot settle from the tree,
  goes to the user. A fork that is a requirements question goes back to `requirements-first`, one
  that is a design question to `design-first`.
- Scale depth to the work, but never skip the pass. Where the design already locks the approach,
  confirm the plan matches it, note the scope boundaries, done.

## 2. Decompose into work-items

- Break the design into the smallest independent items that each finish a coherent piece. Every
  element of the design lands in an item. The decomposition is the implementers' brief and the unit of
  review.
- Each item states what changes, its **scope boundary** (what it must not touch), the contract it
  honours, and the test-design cases that prove it.
- **Order by dependency.** Small independent prerequisites first; never start the most-dependent item
  early. Items on disjoint files with no shared ordering may run in parallel; items sharing mutable
  state are sequenced. This mark decides one implementer or a team.
- **No "measure, then choose" step.** An item that has the implementer measure and pick a path is an
  undecided choice: if one path works regardless of the outcome, the plan picks it; otherwise it goes
  back to `design-first`. Never write "the implementer confirms X first": a premise is proven before
  approval.
- **Precedence.** The software design governs what is built and the commit order; the test design
  governs the tests; the work-items carry only scope and ordering.

## 3. Decide shape and ownership

- **Implementation shape.** Independent items or churn-heavy work: a team, each item in **its own
  worktree** (parallel implementers collide in a shared tree; Worktrees in `CLAUDE.md`). A small,
  cohesive, sequential change: one pair in this tree. Either way it runs in subagents.
- **Agents by fit, not topic.** An architect-flavoured implementer re-makes decisions the design
  settled; `code-monkey` builds without deciding and halts on ambiguity. Match the model to the work.
- **Test-writer/code-monkey pairing (TDD).** For every item with testable behaviour, `test-writer`
  writes the item's failing tests from the test design **before the code**, then `code-monkey` makes
  them green. `code-monkey` never writes or edits any test. Default **batch red-then-green per item**
  (`test-writer` commits the failing tests as a RED checkpoint, then hands off); note any item where an
  **interleaved** test↔code loop is wanted instead. An item with **no test surface** (pure docs or
  config) skips the pairing, and the plan **states that skip**: an unrecorded skip reads the same as a
  decision. Both are named teammates; a test↔code dispute the spec does not decide escalates to the
  lead.
- **Who opens the PR.** Name it: the implementer (briefed to) or this thread after implementation.
- **How review runs.** Settled here so `/pr-ready` consumes it rather than improvising:
  - **Reviewers**: the four `/pr-ready` §6 names (content by `software-architect`, documentation
    discipline by `technical-documentation-writer`, test quality by `testing-architect`, requirements
    by `systems-requirements-engineer`), cited, not re-derived.
  - **Live teammates**: the `test-writer` and `code-monkey` of each item stay alive through review.
  - **Routing**: a finding whose fix changes a test goes to `test-writer`, which hands any resulting
    rework to `code-monkey`; a finding that needs only code, comment or doc rework goes straight to
    `code-monkey`. Never through the lead. Within the peer bound (no interface, contract, shared value,
    abstraction or plan decision changes) they settle it with the raising reviewer, the fixer returning
    each fix for a re-read. A fork beyond it goes to a fresh engineering agent the finder spawns; what
    is the user's goes to the lead.
  - **Briefing row**: `authorship: agent-from-lead-plan`, from `/pr-ready` §6's table, cited, not
    restated.
  - **Ticket-specific criteria**: the checks particular to this change (a contract it must not break,
    an observable it must preserve, an edge case discovery surfaced), a floor beneath the content
    reviewer's two questions, never its mandate. **Each cites an authority outside the plan**: the
    ticket, a contract in the tree, an edge case from discovery. An item whose honest source is "the
    plan decided it" is a ruling, not a criterion, and stays out.

## 4. Completeness and overbuild

Two independent reads, run as a pair. The **completeness read** asks: **what does this plan require
built that it does not decide?** The **overbuild read** asks: **what does this plan specify that the
ticket does not need?** They pull in opposite directions, so they are two reviewers.

- **Do not write their briefs.** The spawn prompt is the mandate path (`~` expanded; the Read tool
  takes only absolute paths) and its inputs, one per line, nothing else:

  ```
  mandate: /home/<you>/.claude/reviews/plan-completeness.md
  ticket: <issue number or task text>
  discovery: <path to the /discover brief>
  design: <path to the approved design file>
  plan: <path to the drafted plan>
  pair: <the other reviewer's name>
  report: <path, unless the harness assigns a deliverable>
  ```

  **No framing, emphasis or focus list.** A list of what to look at is a list of what you already
  suspected, and aims the read away from what you missed.
- **Run them as a named pair** so they cross-examine directly. Where they still disagree, both
  positions go to the user.
- **Your suspicions go in after the blind pass.** Write them to the scratch tree before you spawn;
  send them to each reviewer only once its report exists, asking whether its report covers each. A
  suspicion the blind pass missed is a finding about the review too; tell the user.

**One round by default; a second only for substance.** Each hole and cut is ruled by the user when it
is scope, irreversible, moves a stated bound or is a fork the engineering agent cannot settle, and by
the typed engineering agent when it is a minor fork, recorded in the plan file per §5. A standards
breach, a shared-setup defect or a test of test code is ruled only on how it is fixed, never whether;
only the user may waive one. A shared-setup defect or a test of test code is never a minor fork: it
reopens the test design, which goes back to `design-first` for its author. Sort round one's findings:

- **Substantive**: a decision left open, a contract or document the plan would leave false, behaviour
  added or cut, scope moved. The revised plan goes back to **both** reviewers for **one** full re-read:
  a settled hole is where overbuild enters, and a cut can open a hole.
- **Bookkeeping**: stale references, line or row numbers, counts, a missing name, two files
  disagreeing. The lead fixes these without a re-read.

There is no third round. What round two still finds is settled with the user in conversation. A
settlement one reviewer keeps reopening is a disagreement: both positions go to the user.

## 5. Approve, then record

- **Never propose the plan while any question is open.** The `ExitPlanMode` call is the proposal and
  fires only once every open decision from discovery and every hole or cut from §4 is answered. No
  hook can gate it; it holds as an instruction, with no exceptions.
- **The plan is two documents for two readers.**
  - **The approval sheet** is the only part put to the user, **at most 40 lines**: the decisions being
    approved, one line each with its lean (anything that adds a document, an ADR especially, a
    dependency, a gate or CI job, a change to the requirements tree's structure or configuration, a
    numeric threshold, a repo setting, or a scope extension into shared code), and the scope, in and
    out. One line cites the accepted requirements by UID, or the accepted statement that none is
    added or altered: accepted at the requirements step, they are not approved again here. A sheet
    over 40 lines is cut before approval, never approved long. A decision of those kinds not on the
    sheet is not approved.
  - **The work order** is everything else: the work-items with their boundaries, contracts and
    cases, the shape, the pairing, the review params and the design file's path. The §4 reads check
    it; the user never has to read it.
- **Where it lives.** In plan mode subagents write only their own plan files under `~/.claude/plans/`,
  so the work order lives there and reviewers read it by path. Keep the set small and single-sourced.
  The lead's plan file carries the sheet, then an index of those files. After approval the lead has
  them consolidated into one file in the deliverables tree
  (`~/.claude/deliverables/<session>/plan-<ticket>.md`), sheet first; implementers and every reviewer
  get it as `plan:`. Engineering rulings are recorded in that file and nowhere else.
- **The `ExitPlanMode` proposal** is the approval sheet, then, after a `---`, the index of the
  work-order files.
- **For a ticket, post the approved sheet once** with `gh issue comment`, at approval, its decisions
  stated as decisions, with no quote and no attribution. Nothing else posts decisions to the ticket.
  After approval the work runs without the user.
- **The plan is never a repo file.** A revision changes the deliverables file first; `/implement`
  reads it there. Orchestrator mode denies a `PLAN.md` in the tree, and delegating that write to a
  subagent launders the gate.

The deliverable is the approved sheet and its work order: the brief `/implement` and `/pr-ready` both
consume.
