---
name: design-first
description: >-
  The design phase: step 3 of /work-ticket, between requirements-first and /plan, and the entry point
  on its own for any request that changes how something is shaped before a ticket exists — take stock
  and condense, consolidate duplicates, clean up, simplify, restructure, reorganise, redesign, or add
  a subsystem or tool; on its own it runs requirements-first first. Designs from the requirements the
  user accepted there, and opens with one question: hands-off (spawned architects design from the
  accepted requirements and bring back only what they cannot settle) or hands-on (the main thread is
  the software architect and designs with the user). Conversational by default; a tabbed C4 page only
  when the shape is too complex for chat. Produces the software design, the test design and their
  design-quality review, and hands /plan an approved design file.
---

# Design first

Input: the **accepted requirements record** from `requirements-first`, and the request in the user's
words or the ticket; inside `/work-ticket`, also the `/discover` brief, whose open design decisions
this skill resolves: each is routed as below, user-level forks to the user one at a time with a lean,
minor forks to the typed engineering agent.

**Requirements come before the design, the design before the plan, and the ticket before code.** No
accepted requirements record, no design: on its own, run `requirements-first` first. The design is
written from the needs, requirements and verification items the user accepted (WisewareOrg
PROCESS.md ORD-1, and ORD-2 for needs and requirements; for verification items, the decision
`requirements-first` records), and its output is an approved design. A ticket or plan is written
*from* that design, never in place of it.

**Every decision that is the user's is asked the moment it surfaces**: scope, anything irreversible,
a bound the tree already sets, whatever the engineering agent cannot settle from the tree. One
question, its honest pros and cons in prose, a lean; then wait. A decision is never filed in a
document, a list of open questions or a page; the discovery brief's open list is what this skill asks
from, not where a decision is parked. Nothing that depends on an unanswered decision is
designed or built. When unsure whether a fork is minor, it is not.

**A requirements question** (what the product must do, how success is judged, a bound it must meet, a
verification item the cases need) goes back to `requirements-first`; nothing that depends on it is
designed until the item is accepted (ORD-2 for needs and requirements, and for verification items
the decision `requirements-first` records; ORD-3).

**A minor fork** (naming, where a helper lives, a design document's wording) goes to the typed
engineering agent for its topic, spawned with the request, the user's rulings and the premises that
fork needs; it rules, the ruling goes in the design file, and the lead never rules it itself. The
text of a requirement is never a minor fork.

**Settle facts from the source.** Read the code, this repo's and any system it relies on; an unknown
reaches the user only when no file, command or test available here can settle it.

## 1. Ask how to engage

Open with one question: **hands-off or hands-on?**

- **Hands-off**: spawned architects design from the accepted requirements record. The main thread
  answers what the record and the rulings settle and brings the user only what neither settles. The
  user stays out of the engineering.
- **Hands-on**: the main thread is the software architect, and the user designs with it directly.

Either way the work runs **in conversation by default**. Move to the C4 page (§5) only when the shape
is too complex to follow in chat, and say so when you do. A structural question the user has to ask
("how does X relate to Y today?") is the sign the shape has outgrown chat.

## 2. Take stock

Inside `/work-ticket`, the discovery brief is the stock-take, its open design decisions the design's
questions. On its own, the stock-take is the recon `requirements-first` fanned out: what exists, who
calls what, where things duplicate or conflict, which documents already decide something, and what
each piece costs. This is input to the design, never a findings dump or question list for the user.

## 3. Design it

### Hands-off

Write the **design brief** to a file in the session's plans directory (`~/.claude/plans/`): the
accepted requirements record's path, every ruling, the recon or discovery files, the documents that
already decide anything, and this skill's §4 as the user's standing design preferences.

Spawn the architect suited to the domain (`software-architect`, `backend-architect`,
`frontend-architect`) with the design brief's path. It writes the **software design** to a file. Its
questions come back to you: answer what the brief settles, rule a minor fork through the engineering
agent, send a requirements question back to `requirements-first`, and take the rest to the user.

### Hands-on

Adopt the `software-architect` persona inline (read its agent file) and design with the user in the
conversation, from the accepted requirements, the recon, the current tree and every ruling. Under
orchestrator mode the tree is read through recon subagents, not inline. Write the **software design**
to a file in the session's plans directory.

### Both modes

- **Do not take the current shape as given.** Justify every file, directory and entry point, or
  remove it.
- **Every structural choice records the alternatives it rejected and why.**
- **The software design** lays out every new or changed type, signature, file and component; the data
  flow; every change to shared code and its effect on that code's other consumers; the boundary and
  config shapes; and a commit order that keeps every commit building. One design for the whole change:
  software designed piece by piece sprawls.
- **The test design** is written by a spawned `testing-architect` from the verification items the
  accepted requirements record lists and the settled software design's interfaces, which it serves,
  never the reverse: every verification item the change adds or alters, or whose test it writes,
  lands in the case list, and the cases for each part of the design are derived from the design
  (WisewareOrg PROCESS.md TST-9).
  It lays out the suite structure, shared fixtures and helpers, table shapes, the smallest level each
  behaviour is tested at, **each cluster's shared setup, designed to §"Shared setup" in
  `testing-architect.md`**, and **the case list: every test case, each naming the contract it
  proves**. The case list is the whole suite; a test not on it is not written. One design for the
  whole suite.

## 4. The user's design preferences

- **Simplicity and clarity for a human first.** The whole shape fits in one head; of two working
  designs, the one with fewer things in it wins.
- **The first question about any piece is "can it be deleted?"**, before "what is wrong with it?".
- **Deletion beats relocation.** Never turn one thing into two: no wrapper around a single call, no
  file for a body with one caller, no second home for a fact.
- **A thing lives beside what it serves**, not in a shared grab-bag directory.
- **No brittle command-parsing scripts.** Nothing that parses shell, recipes or config with regex or
  awk; a one-line `git grep` is the ceiling. Prefer a structure that makes the defect impossible over
  a guard that looks for it.
- **Entry points read at a glance.** A task-runner recipe is a name, a one-line doc and a short body
  calling one tool; logic lives in the tool; no comment blocks in recipe files.
- **CI is the gate; local hooks stay fast.** A pre-commit hook runs only what must stop a commit
  leaving the machine (secrets, identity), in about a second. Everything else runs in CI, one named
  step per check, every step running after any failure.
- **Tests live in the test tree**, with no wrapper that exists only to run them.
- **Trade-study a tool before building it**; build only what nothing existing covers, and say why.
- **Generality nobody needs is not built.** The smallest thing that does the job end to end.

## 5. The page, when chat is not enough

An artifact page, drawn only when §1's threshold is crossed. Read the `claude-artifacts` guide's
`diagrams` topic before drawing. It shows:

- **real C4, laid out by hand** as inline SVG in C4's notation (Person, System, Container, Component,
  boundaries, labelled relationships): L1 context, L2 containers, and an L3 per container whose design
  changes. **Never Mermaid** or any auto-layout. Place every box, line and label so nothing overlaps
  and each relationship label sits on its own line; one screen per view; colours from the page's
  theme tokens so it reads in light and dark;
- **a Before/After toggle** that switches every view, with headline counts that flip with it;
- **one tab per view or concern**, and a final tab with the rulings;
- **inventory tables**, each row a name, its job and its verdict.

Before any decision lands, After shows the Before views with a note that nothing is decided. A
`ui-designer` pass sets the visual hierarchy once, on the first publish. Each answer goes into the
page, which is republished before the next question. A fork that surfaces while drawing stops the
drawing and is asked in the conversation.

## 6. Review the design

**The user reads the finished design before any review**: premise errors (a misread request, a
constraint that should not be one) are caught on sight, and no reviewer sharing the premises can. Each
correction goes into the design.

Then each design gets a **design-quality review**: the software design, then the test design, each by
fresh architects that did not write it (the software design by the architect(s) matching the stack,
split by side with `pair:`; the test design by a `testing-architect`). The spawn prompt is the mandate
path and its inputs, nothing else:

```
mandate: /home/<you>/.claude/reviews/plan-design-quality.md
design: <path>
spec: <ticket, accepted requirements record and contracts the design must meet>
kind: software | test
pair: <the other architect's name, for a split software review>
report: <path, unless the harness assigns a deliverable>
```

The design's author resolves the findings, forks through the routing above; a standards breach, a
shared-setup defect or a test of test code in the test design (§"Shared setup" and §"Test plumbing" in
`testing-architect.md`) is ruled only on how it is fixed, never whether, and only the user may waive
one. The revised design returns to the same reviewers for **one** full re-read only when a finding
changed its structure (a type, signature, file, component or a test's shape); bookkeeping fixes need
none. There is no third round.

## 7. Approve and hand off

The user approves the design. The **approved design file** is written to the session's plans
directory: the rulings, followed by an index of the accepted requirements record, the design brief
(hands-off), the software design, the test design and the design-quality reports, by path.

- **Inside `/work-ticket`**: hand the design file to `/plan`.
- **On its own**: write the ticket, or rewrite the one `requirements-first` or anyone else wrote,
  from the design (the target shape, the inventory after, the rulings stated as decisions, never
  quoting the user or naming who decided), link the requirements record
  and the design file or page from it, and hand off to **`/work-ticket <n>`**, whose requirements and
  design steps pass them on without reopening them. A decision
  that meets the [ADR template](https://github.com/WisewareOrg/.github/blob/main/ADR-TEMPLATE.md)'s
  bar becomes an ADR in the repo that owns it, in a WisewareOrg repository.

**Nothing but the requirement commits is committed, and nothing built, before the design is
approved.** A design question that surfaces mid-build means this skill was skipped: stop the build and
come back here. A requirements question at any step goes back to `requirements-first`.
