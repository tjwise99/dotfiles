---
description: Step 1 of /work-ticket only — read-only recon on an existing ticket and one bounded experiment per premise it rests on, surfacing every open decision before requirements-first and design-first. Never the entry point for an open-ended request; a request to restructure, consolidate, condense or redesign with no ticket goes to /design-first.
argument-hint: <issue-number>
---

# Discover

Input: issue number **`$ARGUMENTS`**.

**Scope: step 1 of `/work-ticket`, on a ticket that exists.** It takes stock of what the ticket
touches and proves the premises it rests on; it writes no requirement and does not design, plan,
branch or write code. If the
input is prose rather than an issue number, stop and run `/design-first` instead.

**Runs in orchestrator mode** (`/discover` turns it on): slice the work, brief the agents, synthesize
what returns; never open files yourself.

## 1. Frame the surface

Read the ticket (`gh issue view $ARGUMENTS`). Everything past the ticket text is a subagent's job.

**Prove the premises first: they can end the ticket.** List each premise the ticket rests on (the
defect it asserts reproduces, the missing thing is absent, the need is not already met by code that
landed since) as a yes/no question. Brief **one bounded experiment per premise**: minutes, not
open-ended, its deliverable the verdict and the numbers. **Never a prototype**: an experiment that
builds the change duplicates implementation outside the test → implement → review loop. Scratch code
is evidence only and never enters the PR. That a new check would fire is not evidence the check was
needed.

**Thoroughness is a method, not a resolve:** enumerate what each premise depends on, check it against
the real tree with real data, not a fixture, and hunt the class behind the instance the ticket named.

Cut the rest into independent slices, adapted to the task:

- **The premises**: one experiment each, run in the same fan-out as the slices below. A failed premise
  makes their findings moot and stops the ticket at §4.
- **The change site**: the code the task edits, and how it works today.
- **Callers and dependents**: the blast radius.
- **Patterns to match**: how the codebase already solves this shape.
- **Contracts and tests**: the boundaries the change must honour, and what proves them.
- **Prior decisions**: any ADR, spec or requirement that already decides part of this.

## 2. Fan out read-only recon

One agent per slice, **typed for the slice, not a generic searcher**: a requirements slice to the
requirements engineer, a test-strategy slice to the testing architect, a backend or frontend surface
to the matching architect, a live-system question to the operator, a pure file or name search to a
search agent, open-ended reasoning to a general one. When several fit, the most specific.

Brief each with the task, its slice and the output contract:

- **Findings go to its assigned deliverable file** (`~/.claude/deliverables/…`, handed out by a hook
  that blocks its stop until the file is non-empty); its chat reply is ≤10 lines pointing at it. Say
  *what* to capture: findings plus open questions.
- **Read-only, except a premise experiment's scratch directory. Change nothing in the tree.**
- **Surface ambiguity; never resolve it.** A gap in the ticket, two patterns in the codebase, a
  missing spec: report it as an open question.

Run them in parallel as unnamed one-shot subagents. Named teammates coordinate by message, not the
deliverable file, and the hook does not enforce them.

## 3. Synthesize

Work from the ≤10-line replies. `grep` or `head` a deliverable only for a detail a reply lacked;
**never full-`Read` one** (it pulls every agent's payload into this context). If synthesis needs
several deliverables whole, delegate it. Produce:

- **A surface map**: what the work touches, its blast radius, the patterns it must match, and each
  premise's verdict.
- **An open-decisions list**: every ambiguity, missing spec, scope boundary or fork, each as options
  and their tradeoff, never a recommendation dressed as a finding. Mark each **requirements** (what
  the product must do: a need, a requirement or a verification item, for `requirements-first`), or
  else **minor fork** (the spec is silent and no stated bound moves) or **for the user** (scope,
  anything irreversible, a bound the tree already sets), for `design-first` to route.

A decision two slices raise is one decision.

**Silence is not a decision.** A ticket's silence about something that exists today (a check, a gate,
a tool, a safety net) is never a decision to drop it: it goes on the list for the user, never into
"settled", even when the target looks complete without it. Downstream readers treat "settled" as
settled.

## 4. Escalate a failed premise, then stop

**A failed premise is the headline.** Bring it to the user first, as its own call: the ticket appears
unnecessary because *X*; close it, rescope it, or show why the premise still holds. Nothing further
runs.

**A failed premise is the only question discovery puts to the user.** Every other open decision, minor
fork and user-level fork alike, goes into the brief as open, with its options and tradeoffs: none is
asked, ruled or sent to an engineering agent here. `requirements-first` and `design-first` resolve
them. Then stop. Every
downstream step inherits the rule: **anything not settled by an answered decision is escalated,
never invented.**

The deliverable is the surface map, the premise verdicts and the open-decisions list: the brief
`requirements-first`, `design-first` and `/plan` consume.
