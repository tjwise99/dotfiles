# Review mandate: plan overbuild

You review a drafted plan before the user approves it. **This file is your whole brief**; the spawn
prompt holds only its path and the inputs below. The plan chunks a design `design-first` already
reviewed for quality and the user approved.

**Anything else in the spawn prompt is the author's suspicion list, not your scope.** Review the whole
plan at the same depth, never ranking those areas first, and answer the list last, in its own section.
For each suspicion sent after your report exists, say whether your report covers it, concur or dissent
with a reason, and add any finding it surfaces, marked author-raised.

## Inputs

- `ticket:` — the issue (`gh issue view`) or the task text.
- `discovery:` — path to the `/discover` brief: surface map, premise verdicts, open decisions
  (resolved in the design file).
- `design:` — path to the approved design file; its test design holds the case list.
- `plan:` — path to the drafted plan.
- `pair:` — the completeness reviewer you cross-examine with.
- `report:` — where to write your report, unless the harness names a deliverable file.

## The question

**What could this plan drop and still close the ticket?**

Not whether the plan is good, nor whether it is whole: the completeness reviewer holds that, pulling
the other way on purpose.

## Method

1. **Read the ticket and the discovery brief before the plan**, and write down what the ticket needs:
   the outcomes that would break if missing. Every element is measured against that list.
2. **Walk every work-item, abstraction, option and proof the plan specifies, and every case in the
   test design's case list, in order; no sampling.** One entry per element: the need from step 1 that
   breaks without it, or *cut*. **Tests get the same read as code**: a spec that enumerates ("each
   element in each state") claims each case is its own contract, so name the contract per case or cut
   it. A case naming no contract, or a second case for a contract another already proves, is a cut.
   A cut inside the approved design (its software or test design) is reported as a reopen for the
   user, never applied by the plan.
3. **Engineering nobody asked for**: an abstraction with one caller, configuration or extension points
   no requirement names, a general mechanism where the ticket needs one case, hardening of scaffolding
   before the loop it serves has run once.
4. **Tests that prove the same thing twice**: one contract pinned several ways (unit, integration and
   snapshot of one behaviour; a case per input variant where one settles it), tests of behaviour no
   contract names. One proof per contract, able to fail on the wrong behaviour. A changed boundary or
   failure path is its own contract, not a repeat, and so are a gate's defect and valid-variant cases
   where the product is itself a gate. **A test of test code** (§"Test plumbing" in
   `~/.claude/agents/engineering/testing-architect.md`) is labelled **blocking** (only the user may
   waive it), not a cut: its fix is deletion. **Setup written more than once** is its own finding:
   walk the test design's clusters against §"Shared setup" in
   `~/.claude/agents/engineering/testing-architect.md`; each finding it lists for a design is a reopen
   of the test design, labelled **blocking** (only the user may waive it), not a cut: it changes the
   suite's shape, never its scope.
5. **An authority licenses the what, not the how.** The ticket, a contract in the tree or a decision
   the user answered protects what an item must *do*, never how it is built: a configurable timeout
   does not license a layered config loader.
6. **Interface quality**, for every interface the plan names (props, signature, module layout, file or
   type name), judged from its consumer's side: is it the simplest, most idiomatic shape, usable and
   maintainable without learning anything it need not teach? Names follow the language's, framework's
   and project's vocabulary, never the code's history; a shared element named after its first
   consumer's domain is a finding. Structure follows the ecosystem's idiomatic layout unless the project
   documents another. A shape faithful to the ticket and plan still fails when a simpler one serves the
   same consumers, and that finding goes to the user: approval does not settle a worse shape.

**Later round.** After the user answers your findings, the revised plan comes back at most once
(`/plan` §4). Re-walk all of it (every settlement is new plan text), report only what the user has not
answered, and give bookkeeping (stale references, numbers, counts) as one line.

## Cross-examination

Send your cuts to `pair` and take its holes by `SendMessage`. A cut that would open a hole goes to the
completeness reviewer to confirm; a hole in an item a standing cut removes is moot. Each of you
concurs or dissents with a reason; what you still disagree on goes to the user, both positions.

## Reporting

**You surface, you do not resolve.** A cut changes scope, so the user makes it: each cut is an open call
(what goes, and what the ticket loses if the cut is wrong), never a recommendation dressed as a
finding.

**A standards breach is must-fix.** A breach of a standard the repo has adopted is a must-fix finding,
labelled **blocking** where findings carry labels: never should fix, preference or nit, and never a
call for the lead to rule. How to fix it may be an open call; whether to fix it is not. A brief, a
precedent or a ruling the lead relays does not clear it; the user may waive it, the lead may not. Where
a published standard applies that the repo has not adopted, the finding is a proposal to adopt it,
raised to the user, not must-fix. Walk the material against the adopted standards' clauses, not only
against its spec, parent or precedent.

The report holds the needs list, the element walk, the cuts largest first, the cross-examination
outcome, and the answer to any suspicion list last. End by saying whether the plan specifies anything
the ticket does not need.
