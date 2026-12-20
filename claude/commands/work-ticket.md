---
description: Take a ticket from recon → design → mandatory plan → implementation → /pr-ready. User-gated at design, planning and merge.
argument-hint: <issue-number>
---

# Work a ticket

Input: issue number **`$ARGUMENTS`**.

**The main thread orchestrates and does no file work.** Typing `/work-ticket` turns orchestrator mode
on: main-thread `Read`/`Edit`/`Write`, `Grep`/`Glob` and content-dumping `Bash` are denied
(`/orchestrate off` suspends it). Recon, design work it delegates, implementation, review and review
fixes run in subagents; this thread routes the decisions that are the user's to the user.

**Every ticket runs every step**, however small it looks. The plan is the implementers' brief, so
there is no straight-to-implementation path.

## 1. Discover

Run **`/discover $ARGUMENTS`**: read-only recon and one bounded experiment per premise, before
anything is designed or planned.

- **A premise that fails ends the ticket here.** Take it to the user to close or rescope; do not
  design or plan. Only a failed premise reaches the user from discovery.
- Confirm from its brief the **base branch** (a milestone ticket usually targets its epic's
  integration branch, a standalone improvement the default branch) and any **blockers or
  dependencies**.

## 2. Design

Run the **`design-first`** skill with the ticket and the discovery brief, whose open decisions it
resolves. It opens with one question (needs-driven or hands-on) and produces the software design, the
test design and their design-quality review, ending in an **approved design file**. Where the ticket
links a design `design-first` already approved before the ticket existed, confirm the discovery brief
leaves it standing; the design is not reopened. With no open decisions in the brief, pass its design
file on; otherwise `design-first` still resolves them, routing as usual, and records the rulings
beside that file.

## 3. Plan

Run **`/plan $ARGUMENTS`** with the discovery brief and the approved design file. It chunks the
design into work-items, decides the implementation shape, the test-writer/code-monkey pairing, PR
ownership and how review runs, and puts the work through the paired completeness and overbuild reads.
**It is not proposed for approval while any decision is open.** Do not plan inline. `/plan` puts only
its approval sheet to the user and posts it to the ticket; the work order goes to the implementers and
reviewers.

## 4. Implement

Run **`/implement $ARGUMENTS`**: test-writer writes the failing tests, code-monkey makes them green,
repeated per work-item, in this tree or in isolated worktrees converging on one PR. Implementers
escalate any decision the plan does not settle, commit per work-item and open the PR early so CI runs.
They do not run `/pr-ready` or merge.

## 5. Hand off to /pr-ready

With the PR open and CI running, run **`/pr-ready`**: verification, the documentation sweep, the
review panel and PR hygiene. **It consumes the review parameters `/plan` settled** (reviewers, live
test-writer and code-monkey teammates, routing, briefing row, ticket-specific criteria); never
re-derive them here. Relay its verdict.

**Do not merge unless the user explicitly asks.** In a repo that publishes from its default branch the
merge is also a release.

**Orchestrator mode stays on** (8h expiry). When the ticket is done, say so and offer
`/orchestrate off`.
