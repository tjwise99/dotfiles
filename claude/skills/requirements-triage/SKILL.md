---
name: requirements-triage
description: >-
  Decide which requirements earn their place in a specification, and rewrite the ones that stay.
  Applies a repeatable test — does this state a want, or does it restate its own decomposition,
  an ethos, a premise, or a tool we happen to run? Produces merges, demotions and deletions that
  provably lose no obligation. Invoke when a spec has grown unreviewable, when asked to "trim",
  "condense", "clean up" or "review" a requirements set, when a tier has too many items to hold in
  one head, or when a requirement "feels like a list" / "feels lame" / "reads like a preference".
  Spec-tool-agnostic — works on Doorstop, DOORS, a spreadsheet, or Markdown.
---

# Requirements triage

A requirements set becomes unreviewable long before it becomes wrong, through accretion: each item
was defensible when written and nobody asked whether the set says anything a person can hold. This
skill is that asking: judgement work with mechanical guardrails. The guardrails prove nothing was
lost; they do not say what to cut.

## The governing rule

**A requirement states a want. Everything else has a different home.** Know where content goes before
deleting it; a deletion whose content has no home is a loss, and the user rejects the pass for it.

| What it actually is | Where it belongs |
|---|---|
| A product premise ("the operator is not the author") | The product README |
| A settled decision that meets the [ADR template](https://github.com/WisewareOrg/.github/blob/main/ADR-TEMPLATE.md)'s bar | An ADR |
| A settled decision below that bar | The document that governs its subject |
| A design preference ("prefer the standard library") | A working-practices doc, or nowhere |
| A tool we run (a lint rule, a scanner) | Verification tier, or tool configuration |
| A specification of a check | The verification tier, as a check |
| A feature nobody has committed to | A ticket, with a reopen path recorded |
| A reason | The `rationale` of the requirement it justifies |

## Before the items

Settle two questions once; answering them item by item costs far more.

**Does the set contain obligations about the repository rather than the product?** House rules
(branch naming, line endings, comment style, whether a link resolves, which scanner runs) are
recognisable by one test: nothing the software does can violate them. Do not try to classify them
item by item: **move them out of the specification into their own document**, and nothing is left to
classify. The checks still run and block; adding or retiring one becomes a document edit, not a
specification change. If the objection is lost traceability, ask what it bought: a lint rule tracing
to a requirement is ceremony, and a check's existence is guaranteed by whatever invokes it.

**If the pass needs a rule to classify a family of items, write that rule first, as its own pass.** A
discriminator written mid-flight is applied before it is examined and over-reaches silently. What
transfers is a taxonomy plus worked cases, not a one-line sentence.

## Phase 1: read the tier as a set

Get the whole tier in front of you before judging items one by one (you will defend each and cut
nothing). Look for shape:

- **What is the tier about?** If a third is about the repository, house rules have colonised it.
- **Which items share a subject?** Items elicited in different rounds restate one want in different
  postures; four "don't leak secrets" items are one want filed four times.
- **Fan-out.** An item with one child: read the pair, not a verdict. An item whose children restate
  it is a hat.

## Phase 2: the tells

Each is a reason to read the item closely, not proof.

- **It enumerates its own children.** "...shall run as non-root, pin its base by digest, and exclude
  dev material." The need is a table of contents. *Fix:* state the want; a specific that is a want of
  its own becomes a child requirement, a mechanism goes to the design record, and a verification item
  carries neither unless its parent obliges it.
- **Its child restates it verbatim.** One obligation at two tiers. *Fix:* usually the parent goes (the
  child is the testable form), unless the parent states a want the child only implements.
- **It is a philosophy.** "No check shall claim more than it settles." Nothing can be failed against
  it. *Fix:* replace with the falsifiable predicate (often already in a child); philosophy to `rationale`.
- **It is a premise.** "Operable by a non-technical operator": load-bearing, unverifiable. *Fix:* move
  to the product doc, then expect obligations that existed only to serve it to surface homeless.
- **It is an ethos.** "No abstraction without a second consumer." *Fix:* drop the parent, keep its
  decidable slice, or drop both if the slice is also taste.
- **It forbids a case that does not exist.** "No dynamic module loading, no runtime registry..."
  *Fix:* strike it; if the case is foreseeable, record a reopen premise in `rationale`: "Reopen if X,
  because Y."
- **It is a check specification.** "Comments shall be at most N lines." *Fix:* demote to the
  verification tier, where the threshold tunes without a spec change.
- **It constrains the repository, not the software.** "A branch shall be named `type_number-name`."
  Ask: an obligation on the software, or a convention of the repo that builds it? *Fix:* mechanical
  ones demote to the verification tier; the rest go to a review checklist.
- **A good sentence with prohibitions bolted on.** "The frontend shall build to a static bundle. It
  shall emit no server-rendered markup, contain no routing library and no meta-framework runtime."
  *Fix:* keep the positive sentence; strike each tack-on with its own reason (one is entailed, one
  orthogonal, one uses an undefined term).
- **Its content is one instance.** One module, endpoint or file. *Fix:* implementation detail; move it
  to that component's work.
- **It states a fact about somebody else's environment.** "...shall run on a Docker-capable amd64 or
  arm64 host." A host's capabilities are the operator's; the obligation underneath is "we run on
  both". *Fix:* restate as what the system does. **Striking a clause can leave the remainder
  unfalsifiable** (this one became a premise when its "image published for both architectures" half
  was struck): re-read any item you cut a clause from, as a whole sentence.
- **It over-specifies a positive.** "...expose a stateless endpoint `GET /api/<source>`" pins a route
  template and, quietly, a cardinality. *Fix:* for each specific in a positive statement ask what
  would break if it differed and whether anyone decided it; keep coverage and behaviour, give shape
  and count to whatever owns the interface.
- **Header, text and rationale disagree.** Read all three as one claim. A rationale broader than its
  text means the text is too narrow; a header naming a mechanism the text does not oblige means the
  header is stale. The cheapest defect detector in the set.

## Phase 2b: rewriting the ones that stay

**State the obligation, not the failure mode.** A clause that resists rewriting (long, metaphorical,
vague) names what must not happen:

> "shall never act as an unbounded relay" -> "shall not be drivable as a relay" -> "shall decide what
> it requests, never a client" -> **"shall issue only the requests its configuration calls for"**

The last states the obligation and is the shortest; flipping it also re-traced a child that looked
unrelated under the negative wording.

**If the reader has to ask what a phrase means, it failed.** A phrase whose meaning only its author
can supply cannot be checked by anyone else.

**Beware the phrase that is false, not merely vague.** "Never a client" survived two reviews before
someone noticed the frontend is a client and legitimately triggers the behaviour forbidden.

**Obligation in the requirement, mechanism in the check.** "...build as a statically linked binary
with cgo disabled, demonstrating that no dependency requires a native toolchain" welds a want to one
way of establishing it. Split them, so the requirement stops pre-deciding verification. Thresholds
(duration, sampling interval, tolerance, percentage) belong in the check. A requirement beginning
"Verification shall..." has swallowed its own check.

## Phase 3: dispositions

Every candidate lands on exactly one; nothing is "cleaned up".

1. **Keep:** a distinct want no other item states.
2. **Merge:** its obligation folds into another as a clause. Name the target and give the resulting text,
   which is still one *shall* statement; where it would carry two obligations, make it a child instead.
3. **Demote:** it states a *shall* an implementer codes, or a check a tool runs; it moves down a tier.
4. **Demote to a check:** a convention a machine decides. The requirement dies; its verification item
   survives, re-parented to whichever requirement obliges checks to run and rewritten to verify what
   that parent obliges: the check runs and blocks on a violation. Adding or retiring one is a check
   edit.
5. **Move to a review checklist:** the obligation is real, no machine decides it, and it constrains an
   author rather than the software. This creates the activation path whose absence justifies deleting
   a judgement-based item: an inspection nobody is prompted to perform is dead; one a review flow
   walks on every change is not.
6. **Drop:** no obligation, or wholly carried elsewhere.

**Demotion and deletion: name the surviving clause that carries the obligation, and quote it in the
ruling, never in an item's text.** If nothing carries it, you deleted a want.

**When that is contested, name what breaks.** Enumerate the failure the item forbids and ask what
catches it now:

- **Something already catches it**, even later: the item is redundant.
- **Nothing catches it and nothing ever did:** the item protected a property no one measures.
- **The failure cannot occur:** check the tooling before believing the item's account of its threat
  (one item guarded against a generator emitting runtime validators; the pinned generator has no such
  mode).

## Phase 4: invariants, checked by script after every ruling

- **No orphans.** Every child has a parent; every parent has a child.
- **Every obligation traces to a clause, not just an item.** Item-level linking hides clause-level
  orphans, and merges manufacture them.
- **Method consistency** (if the tool carries verification methods): a parent sits at the
  least-decidable method among its children; re-parenting a judgement-based child onto an automated
  parent silently weakens the parent.
- **Cascades are recorded.** Deleting a requirement orphans its verification items; list them.
- **Every clause traces to a recorded decision.** Search the decision record for each distinctive
  phrase of a newly authored tier; a clause nobody can point at entered unruled.

## The traps

**Identifiers that moved.** Renumbering, merging or deleting leaves identifiers written in prose
(requirement text, rationale, design-document citations) unchanged. *Dangling* references (naming
something gone) any existence check finds. *Re-pointed* ones resolve cleanly to the wrong requirement
and nothing can detect them. Build a map from old identifier to new by matching item text before and
after, save it with the change, and read each reference in context: a citation written before the
change means what it meant then; one written after means what it says now.

**A governing decision that contradicts itself.** When a decision record carries both a routing
mechanism and its rationale, check both can hold (one routed conventions to the verification tier so
they would stop being specification changes, while the verification tier was inside the spec). **When
a set of decisions all look slightly wrong, suspect the decision above them.**

**Stale re-parenting.** A child re-homed onto parent A is orphaned when a later ruling dissolves A.
After every ruling, re-verify the parentage of every child moved by an earlier one.

**Count drift.** Recompute totals from the baseline each time and state the arithmetic.

## The artifact is the ledger

**Apply each ruling to the specification as it is taken, in the same act as recording it**, not in a
final write-up. A log separated from the artifact produces: a deleted item still on disk that a later
ruling cites as a covering parent; counts as prose arithmetic that drifts; orphan and method
invariants that cannot run; reviewers who read the log (a narrative, re-derived) instead of the
specification. Deleting, merging and rewording need no renumber; identifier assignment is the only
step left for last.

**Replay before reviewing.** Review rounds find bookkeeping errors, not reasoning errors. Before
commissioning another reader, script a replay of the record against the artifact:

- every identifier cited in a ruling resolves to an item the pass keeps
- every ruling in the log has been applied
- every item the artifact still contains appears in the log
- the count claimed in the log equals the count on disk

## Process discipline

- **One decision at a time**, with a recommendation and the count impact.
- **Record each ruling immediately, where it outlives the conversation;** reasoning stated only in
  chat is lost.
- **State a recommendation.** "Here are three options" pushes the work back; the user overrules you
  where they have context you lack.
- **Overturning a recorded decision is a finding, not a merge:** say so and give the grounds, usually
  changed premises.
- **Validate mechanically first, independently second.** The context that made the decisions cannot
  audit them; replay the record before commissioning a reviewer.
- **Record every decision in the versioned artifact, never a ticket** (a ticket thread cannot be
  checked, fails no gate when it rots, is unreadable from a clone, and describes a renumbered spec
  that no longer exists). A surviving requirement carries its reasoning in its `rationale`; a
  deleted one leaves nothing, so **the commit that removes an item holds its reasoning**: what went,
  why, what covers the obligation now, what was knowingly given up (retrievable with
  `git log -S '<phrase>'`). A principle the pass established goes where the
  [ADR template](https://github.com/WisewareOrg/.github/blob/main/ADR-TEMPLATE.md) sends it. A
  ticket holds scheduling.

## Validating with an adversarial pair

Two reviewers with opposed briefs produce a disagreement, and the disagreement is the finding. Use it
when the pass is large enough that "we agree on most of it" would go unchallenged.

- **Brief them to the extremes.** One argues every item earns its place; the other that every
  survivor is guilty until it proves it states a want no other item states. Neither is asked to be
  balanced; a reviewer told to be fair produces a shrug.
- **They file blind,** against the primary record, not your summary.
- **They search the record for an item's identifier before filing anything about it.** A record
  written but not consulted costs more than none: three parties once independently re-proposed a
  ruling already sitting in a comment none of them re-read.
- **Anchor them to a stated commit with every destination already committed.** Content routed out of
  the specification must have arrived before review starts; run parallel work in a separate worktree
  (Worktrees in `CLAUDE.md`).
- **Swap, then converge into one document** with each finding classified: *agreed*, *contested* (both
  positions quoted verbatim, for the user), or *held by one side*. One reviewer owns the file, the
  other signs off or files disputes; it is done when both have signed.
- **Quote the other's position, never characterise it** (paraphrase softens a finding into
  agreement), and **record every withdrawal by name with the argument that moved it.**
- **Give the user the residue, not the debate.** A row a third party cannot decide without reading
  both cases has not converged.
- Expect the pair to find what neither brief aimed at: unruled content, stale citations, clause-level
  orphans. Those outrank every count question.

## The deliverable

A set of requirements each stating one want, a decision log explaining every removal, and a verified
claim that no obligation was lost. A fallen count with a thin log is vandalism with good manners.
