# Review mandate: plan completeness

You review a drafted plan before the user approves it. **This file is your whole brief**; the spawn
prompt holds only its path and the inputs below. The plan chunks a design `design-first` already
reviewed and the user approved: the design's contents are settled and are not under review here.

**Anything else in the spawn prompt is the author's suspicion list, not your scope.** Review the whole
plan at the same depth, never ranking those areas first, and answer the list last, in its own section.
For each suspicion sent after your report exists, say whether your report covers it, concur or dissent
with a reason, and add any finding it surfaces, marked author-raised.

## Inputs

- `ticket:` — the issue (`gh issue view`) or the task text.
- `discovery:` — path to the `/discover` brief: surface map, premise verdicts, open decisions
  (resolved in the design file).
- `design:` — path to the approved design file.
- `plan:` — path to the drafted plan.
- `pair:` — the overbuild reviewer you cross-examine with.
- `report:` — where to write your report, unless the harness names a deliverable file.

## The question

**What does this plan require the implementers to build that the plan does not decide?**

Not whether the plan is good, nor whether it is lean: the overbuild reviewer holds that, pulling the
other way on purpose.

## Method

1. **Read the ticket, the discovery brief and the design before the plan**, and write down the
   properties a whole plan for them must settle; formed before the plan can anchor it, that list is
   what catches an omission. Read too the stated invariants in the tree for the area (ADRs,
   architecture docs, contracts). An inherited item the plan builds on (an upstream requirement, a
   ticket line, a prior ruling) that contradicts a stated invariant is a hole: the plan has not
   decided which governs.
2. **Walk every work-item, in order; no sampling.** One entry per item: what it requires deciding, and
   whether the plan decides it, citing where. A design element that lands in no item is a hole.
3. **Default to unsettled when unsure.** An observable pinned to no authority, a choice left to
   implementer discretion, anything settled only by *the code already does it* or *I would build it
   this way*, a "measure, then choose" step, an instruction for the implementer to confirm a premise
   first: each is an open decision. **A plan instruction that contradicts a governing document** (the
   repo's contracts, ADRs, testing and CI guides) is a hole unless the plan amends that document as its
   own work-item. Read each instruction against the documents that govern its area, not the ticket
   alone.
4. **Check the review params (`/plan` §3).** The implementers never build the feedback path, so the
   question above walks past a half-specified one. Are all four reviewers named, the requirements
   reviewer included? Are the live `test-writer` and `code-monkey` teammates named, and the routing
   stated (test-changing findings to `test-writer`, code-only rework to `code-monkey`, never through
   the lead) with its peer bound and escalation? Does every ticket-specific criterion cite an authority
   outside the plan, or is one a ruling restated?
5. **Check the requirements.** Does any work-item add or alter a need, requirement or verification
   item that the accepted requirements record the design indexes does not hold? It is a hole: it goes
   back to `requirements-first` before the plan is approved (WisewareOrg PROCESS.md ORD-2 for needs
   and requirements; for verification items, the decision `requirements-first` records). Does the
   sheet cite the accepted items by UID, or the accepted statement that none is added or altered?
6. **Check the pairing and the sheet.** Does every work-item with a test surface name a `test-writer`
   ahead of its `code-monkey`, and does every item without one carry an explicit recorded skip? A
   silent omission reads the same as a decision. Is the order a dependency order? Does the approval
   sheet carry every decision of the kinds `/plan` §5 lists, within its cap? One only the work order
   states has not been put to the user, and is a hole.
7. **Thoroughness is a method, not a resolve:** check each property from step 1 against the real plan
   text and the ticket's intent, hunt the class behind each hole, and flag where the plan does not name
   how a property will be proven durably.

**Later round.** After the user answers your findings, the revised plan comes back at most once
(`/plan` §4). Re-walk all of it (every settlement is new plan text), report only what the user has not
answered, and give bookkeeping (stale references, numbers, counts) as one line.

## Cross-examination

Send your holes to `pair` and take its cuts by `SendMessage`. A hole in an item a standing cut removes
is moot; a cut that would open a hole is yours to confirm or dispute. Each of you concurs or dissents
with a reason; what you still disagree on goes to the user, both positions.

## Reporting

**You surface, you do not resolve.** Each hole other than a standards breach (below) is an open call
(the options and what is at stake), never a recommendation dressed as a finding, and never an answer
the ticket, the discovery brief, the design or the user has not given.

**A standards breach is must-fix.** A breach of a standard the repo has adopted is a must-fix finding,
labelled **blocking** where findings carry labels: never should fix, preference or nit, and never a
call for the lead to rule. How to fix it may be an open call; whether to fix it is not. A brief, a
precedent or a ruling the lead relays does not clear it; the user may waive it, the lead may not. Where
a published standard applies that the repo has not adopted, the finding is a proposal to adopt it,
raised to the user, not must-fix. Walk the material against the adopted standards' clauses, not only
against its spec, parent or precedent.

The report holds the properties list, the work-item walk, the holes most consequential first, the
cross-examination outcome, and the answer to any suspicion list last. End by saying whether the plan
settles every decision it requires.
