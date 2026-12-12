---
description: Turn a discovery brief into a scoped, approved plan — decomposed into work-items, with the implementation shape and PR ownership decided, reviewed for design quality (software, then test) and then for completeness and overbuild by paired independent reads, then gated by plan-mode approval before any code.
argument-hint: <issue-number | task description>  (run /discover first)
---

# Plan

Input: **`$ARGUMENTS`**, plus the discovery brief `/discover` produced — the surface map and your
answered decisions. Plan *from that brief*; do not re-run discovery.

**Enter plan mode.** The plan is a contract, not a sketch: it fixes scope, so the implementer builds
exactly this and escalates anything outside it rather than inventing. Runs in orchestrator mode —
delegate any reading still needed; do not open files here. **The plan does not go to approval until
fresh architects have settled each design's quality (software, then test), an independent read
confirms it settles every decision it requires, and a second confirms it specifies nothing the
ticket does not need** (§4) — an author cannot see its own holes or its own excess, so
approval of a plan the author only *feels* is complete and lean is where invented decisions and
unneeded work enter.

## 1. Ground the plan in discovery

- **The premise must be confirmed sound first.** Discovery verifies the ticket's problem is real
  against today's tree (`/discover` §1). If the brief does not carry that confirmation — the premise was
  never checked, or came back shaky — send it back for verification rather than planning against an
  assumption; a plan is the most expensive place to discover the ticket was never needed. If the brief
  reports the premise *failed*, do not re-verify or plan: that is a close-or-rescope call for the human.
- Build only on the surface map and the **answered** decisions. A decision still open is a blocker —
  surface it and stop; do not plan past it.
- **Settle every ruling before any design is written.** Owner decisions, the minor forks discovery
  listed, and the forks the engineering agents' own answers raise are all closed first; the software
  and test designs are then authored once, against a closed ruling set. A ruling that lands after a
  design exists makes that design stale, and every stale line is a finding the §4 reads spend a round
  on — so a fork that still surfaces late is ruled, and each affected design is revised once for it.
- If planning reveals a fork discovery missed, treat it the same way, never pick: a minor fork goes to
  the typed engineering agent for its topic, which rules it — the ruling is recorded in the
  ticket's rulings block per §5, never as a separate comment while work is in progress; the rest,
  and any fork the agent cannot settle from the tree, goes to the human.
- Scale depth to the work — light for the trivial, thorough for the ambiguous — but never skip the
  pass. Where the ticket already locks the approach, this is fast: confirm the plan matches, note the
  scope boundaries, done.

## 2. Decompose into work-items

- Break the work into the smallest independent items that each finish a coherent piece. This
  decomposition *is* the implementer's brief and the unit of review.
- Each item states: what changes, the **scope boundary** (what it must not touch), the contract it
  must honour, and how it is proven.
- **Mark dependency between items.** Items touching disjoint files with no shared ordering can run in
  parallel; items sharing mutable state must be sequenced. This mark is what decides whether
  implementation fans out to a team or runs as one implementer.

## 3. Decide shape and ownership

- **Implementation shape.** Independent items, or churn-heavy work → a team of implementers, each in
  its **own worktree** (parallel implementers collide in a shared tree; worktree rules: Worktrees in `CLAUDE.md`). A small, cohesive, sequential
  change → one implementer. Either way it runs in a subagent — orchestrator mode blocks inline edits
  on this thread, so there is no inline option. **Name the agent by fit, not by topic-matching** — an
  architect-flavoured agent chosen by topic will re-make design decisions the plan settled on purpose.
  Where the plan settles the design, an implementer that builds without deciding and halts on ambiguity
  (e.g. `code-monkey`) is the right fit. Match the model to the work; do not default to the heaviest
  for mechanical implementation.
- **Software design, before any implementation or test design.** For any ticket that changes code,
  the plan carries one **software design** for the whole ticket, produced by one architect (e.g.
  `software-architect`) from the ticket's specification. It lays out every new or changed type,
  signature, file and component; the data flow; every change to shared code and its effect on that
  code's other consumers; the boundary and config shapes; and a commit order that keeps every commit
  building. Prior fork rulings are its inputs, not a substitute for it — software designed item by
  item, in isolation, sprawls.
- **Test design, before any test-first work.** For any ticket with testable behaviour, the plan
  carries a **test design** produced by the `testing-architect` from the ticket's specification,
  designed against the settled software design's interfaces (its authoring may start earlier, but it
  is aligned to those interfaces before its own design-quality review runs, §4) —
  including any merged verification items it discharges, which the design serves, never the reverse.
  It lays out the suite structure, the shared fixtures and helpers, the table shapes, the smallest
  level each behaviour is tested at, and **the case list: every test case, each naming the contract
  it proves** — a verification item where the project keeps them and one applies; a test needs no
  item to earn its place. The case list is the whole suite — a test not on it is not
  written — and it yields the test part of the size estimate the approval sheet carries (§5). It is one design for the
  ticket's whole suite, not rulings on placement forks as they arise — tests designed item by item,
  in isolation, sprawl and duplicate.
- **Precedence.** The software design governs what is built and the commit order; the work-items
  keep only scope and ordering; the test design governs the tests.
- **Test-first pairing (TDD).** For any work-item that produces testable behaviour, pair a `test-first`
  teammate with the `code-monkey` implementer: `test-first` writes the failing tests that encode the
  item's contracts, as the test design lays them out, **before** `code-monkey` writes code, and `code-monkey` makes them green without
  modifying them (its standing rule). Default to **batch red-then-green per work-item** — `test-first`
  commits the failing tests as a RED checkpoint, then hands off — and note the item where an
  **interleaved** test↔code loop is wanted instead. A work-item with **no meaningful test surface**
  (pure docs or config) skips the pairing, but the plan **states that skip explicitly** — an unrecorded
  skip is how TDD quietly lapses. Both are named teammates so the red→green handoff and any test↔code
  contract dispute run over `SendMessage`, escalating to the orchestrator when the spec does not decide —
  who has a minor fork ruled by the typed engineering agent and takes the rest, and any fork the agent
  cannot settle from the tree, to the human.
- **Who opens the PR.** Decide explicitly — `/pr-ready` needs one to exist. Either the implementer
  opens it (brief it to) or this thread does after implementation.
- **How review will run — settle it now, as part of the plan.** The plan must scope far
  enough into `/pr-ready` to state three things, so the review loop is decided here and not improvised
  when the diff lands:
  - **The feedback path — who reviews, and how findings reach the implementer.** This is the one that
    keeps getting skipped: name the **three reviewers** (a content reviewer, a comment/documentation-
    discipline reviewer, and a test-quality reviewer using the `testing-architect` agent — `/pr-ready`
    §6 fixes this split, cite it rather than re-deriving it), name the **implementer teammate(s) that
    stay alive to receive their findings**, and state the **channel** — each reviewer takes findings
    *straight to the implementer* by `SendMessage`; they settle between themselves any mechanical or
    readability finding, restructures included, whose fix changes no interface, contract, shared value,
    abstraction, or decision the plan made, the implementer returning each fix to the raising reviewer
    for a re-read; a finding whose class is likely to recur also carries a recommendation for a tool
    that would check it automatically, which goes to the human to ticket or take in scope; any
    ambiguity, any design decision, anything that touches a contract, a shared value, an abstraction, or
    the plan itself escalates to the orchestrator, who rules a minor fork through the typed engineering
    agent and takes the rest, and any fork the agent cannot settle from the tree, to the human. A plan
    that does not name this leaves the implementer with
    no defined way to get its review feedback, which is the exact failure this step exists to prevent.
    **On a TDD-paired item, name where a test-quality finding on a `test-first`-authored test goes** —
    not to `code-monkey`, which cannot edit tests. If the finding says the test wrongly encodes or omits
    a spec'd contract, it is a fork ruled from the specification and the test is fixed to it — a merged
    requirement or verification item is never rewritten to match a test, and a case for changing one
    goes in the readiness digest (a changed contract to the human); if it is mechanical
    post-code test repair, it belongs to `test-writer-fixer` (the after-code test agent). `test-first`
    is gone by review time, so it is never the owner.
  - **The briefing row** — which row of `/pr-ready` §6's authorship table applies, recorded as its
    `authorship:` value, **cited, not restated here**; each review mandate defines what that value tells
    its reviewer to distrust, and the plan only records the row. For the `/work-ticket` flow the row
    is already fixed: code is written by a subagent from a plan this thread wrote, and orchestrator
    mode runs the review as a reviewer–implementer team regardless —
    so the row is `authorship: agent-from-lead-plan` and the three reviewers are fresh-context
    teammates (e.g. two `independent-reviewer` teammates on the `pr-content` and `pr-docs-discipline`
    mandates, plus a `testing-architect` teammate on `pr-test-quality`, spawned review-only, no edit
    tools), feeding the implementer teammate(s) `/implement` leaves running.
  - **The ticket-specific criteria** the review must verify — the checks particular to *this* change (a
    contract it must not break, an observable it must preserve, an edge case discovery surfaced), on top
    of `/pr-ready`'s generic checklist. **They are a floor beneath the content reviewer's two questions
    (`~/.claude/reviews/pr-content.md`), never its mandate**, and reach the reviewers in this plan, not
    restated in a spawn prompt. **Each criterion cites an authority outside this plan** — the
    ticket, a contract discovery found in the tree, an edge case discovery surfaced. An item whose
    honest source is "the plan decided it" is a ruling, not a criterion, and stays out: the reviewer
    already checks rulings against the plan itself, and §2's contracts restated here turn the content
    review into a compliance audit.

  These review params are settled with the plan in §5; `/pr-ready` consumes them rather than
  re-deciding the briefing row or re-deriving the loop.

## 4. Review the plan: design quality, completeness and overbuild

**Each design gets a design-quality review first.** The software design, then the test design, is
reviewed by fresh architect(s) that did not author it — the software design by a backend and a
frontend architect (or the architect(s) matching the stack), the test design by a `testing-architect`.
The mandate is `~/.claude/reviews/plan-design-quality.md`; its inputs are `design:`, `spec:`,
`kind: software|test`, `pair:` (for a split software review) and `report:`, and the spawn prompt
carries nothing else. The test design is aligned to the settled software design's interfaces before
its own review runs.
Design-quality findings are resolved by the design's author, forks through the usual
engineering/human routing. The revised design returns to the same reviewers for one full re-read only
when a finding changed its structure (a type, signature, file, component, or a test's shape);
bookkeeping fixes need none. There is no third round. Only then do the paired reads below run, on
the settled designs.

Before approval, the plan gets two independent reads, run as a pair — the move `/pr-ready` runs on the
diff, one level up and an order of magnitude cheaper, because no code exists yet. Neither asks whether
the plan is *good*. The **completeness read** asks whether it is *whole*: **what does this plan require
the implementer to build that the plan does not decide?** The **overbuild read** asks whether it is
*lean*: **what does this plan specify that the ticket does not need?** The two pull in opposite
directions, which is why they are separate reviewers and not one brief.

- **Delegate both to fresh contexts, and do not write their briefs.** Each read's question and method
  live in a mandate file the reviewer reads itself — `~/.claude/reviews/plan-completeness.md` and
  `~/.claude/reviews/plan-overbuild.md`. The spawn prompt is the mandate path and the inputs that file
  lists, one per line, and nothing else:

  ```
  mandate: /home/<you>/.claude/reviews/plan-completeness.md
  ticket: <issue number or task text>
  discovery: <path to the /discover brief>
  plan: <path to the drafted plan>
  pair: <the other reviewer's name>
  report: <path, unless the harness assigns a deliverable>
  ```

  Write the mandate path with `~` expanded — the reviewer's Read tool takes only absolute paths.

  **No framing, no emphasis, no focus list** — not "be especially sharp on X", not your account of why
  the plan is complete or lean. A list of what to look at is a list of what you already suspected:
  it aims the adversarial read at the parts you have already examined and waves the rest through. An
  author cannot find its own holes or its own excess; independence is a property of context, and the
  spawn prompt is context. Orchestrator mode makes these subagents regardless.
- **Run them as a pair, not in sequence.** Name both so they cross-examine directly, as their mandates
  describe. Where they still disagree, both positions go to the human.
- **Your suspicions go in after the blind pass, not before.** If you have them, write them to the
  scratch tree before you spawn — so they are on record and cannot be rewritten to match the result —
  and send them to each reviewer only once its report exists, asking for each whether its report
  already covers it. A suspicion the blind pass missed is a finding about the review as well as the
  plan; say so to the human.

**One round by default; a second only for substance.** Resolve each hole and cut with the human, in
conversation, when it is scope, irreversible, moves a stated bound or is a fork the engineering agent
cannot settle from the tree, and by the typed engineering agent when it is a minor fork — each ruling
is recorded in the ticket's rulings block per §5, never as a separate comment while work is in
progress — and fold the answers into the plan. Sort round one's findings into two kinds:

- **Substantive** — a decision the plan leaves open, a contract or document the plan would leave
  false, behaviour added or cut, scope moved. If round one found any, the revised plan goes back to
  **both** reviewers — the same named teammates — for **one** full re-read, because every such
  settlement is new plan text: a hole settled by adding behaviour is where overbuild enters, and a cut
  can open a hole.
- **Bookkeeping** — stale references, line or row numbers, counts, an owner not named, two plan
  files disagreeing. The lead fixes these without a re-read: an implementer halts on any
  inconsistency it meets rather than choosing, and `/pr-ready` reads the real diff.

There is no third round. What round two still finds is settled with the human in conversation, not
by another read. A settlement one reviewer keeps reopening is a disagreement — both positions go to
the human. Anything still open is escalated, never invented. Only then does the plan go to approval.

## 5. Approve, then record

- **Do not propose the plan while any question is open.** The `ExitPlanMode` call *is* the proposal —
  it must not fire until every open decision from discovery (§1) and every hole or cut the §4 reads
  turned up has been answered. Plan-mode entry fires no
  hook, so this cannot be gated mechanically; it holds as an instruction, and an unanswered decision
  blocks the proposal, no exceptions. Presenting a plan with an "open question" or "TBD" still in it is
  the failure this step exists to prevent.
- **The plan is two documents for two readers.** A plan the human cannot read in one sitting gets
  approved unread, and every decision inside it with it.
  - **The approval sheet** is the only part put to the human, and it is **at most 40 lines**. It
    holds: the decisions being approved, one line each with its lean — anything that adds a document
    (an ADR especially), a dependency, a gate or CI job, a requirement or tree change, a numeric
    threshold, a repo setting, or a scope extension into shared code; the scope, in and out; and the
    **size estimate** — hand-written code lines from the work-items, and test cases (per verification item, where the project keeps them) and test lines
    from the test design's case list. A sheet over 40 lines is cut before approval, never approved
    long. A decision of those kinds that is not on the sheet has not been approved.
  - **The work order** is everything else — the work-items with their scope boundaries, contracts and
    proofs, the software design, the test design, the shape, and the review params. Approving the sheet licenses the work order,
    whose content is checked by the §4 reads and is never approved by, or read by, the human.

  Both are one file in the deliverables tree (`~/.claude/deliverables/<session>/plan-<ticket>.md`),
  the sheet first. The file goes to the implementers and to every reviewer as `plan:`; only the sheet
  is proposed and posted to the ticket. **During plan mode** subagents may write only their own plan
  files under `~/.claude/plans/`, so the work order and the designs live as the authoring agents'
  plan files (`~/.claude/plans/<plan>-agent-<id>.md`), which reviewers read by path. **Keep that
  set small and single-sourced:** one software design and one test design, each folding in the
  rulings its topic needed, rather than a file per ruling agent. Every extra file is one more place a
  later ruling must be copied, and the copies drift. The lead's plan
  file carries the sheet followed by an index of those files. After approval the lead has them
  consolidated into the deliverables file before `/implement`.
- **Exit plan mode for approval before any code is written.** The `ExitPlanMode` proposal is the
  approval sheet, followed after a `---` by the index of the work-order files.
- For a ticket, post the approved sheet with `gh issue comment` so the record outlives the session;
  the comment carries the sheet, then the engineering rulings in a collapsed `<details>` block
  beneath it. The comment's ID is kept in the plan file. A later ruling is recorded by the
  engineering agent that made it: it re-reads that comment and updates it by ID
  (`gh api -X PATCH repos/<owner>/<repo>/issues/comments/<id> -F body=@<file>`), adding the ruling to
  the collapsed rulings block — never `--edit-last`, which edits the account's last comment and can
  overwrite the user's own. After the PATCH it re-reads the comment and re-applies its ruling if it
  is missing, since another agent's concurrent edit can drop it.
  After approval the work runs without the human; the size estimate is reported against the delivered
  size in `/pr-ready`'s readiness digest, never as a mid-flight question.
- **The plan is not a repo file.** After approval it is the one file in the deliverables tree; its sheet section is
  what is proposed and posted, copied verbatim, and a revision changes the file first — `/implement`
  reads it from there, not from the repo. Do not write a `PLAN.md` into the tree; orchestrator mode denies it, and delegating
  that write to a subagent only launders the gate.

The deliverable is an approved sheet and its work order — with the review params settled (§3) — the
brief the implementation and review steps both consume.
