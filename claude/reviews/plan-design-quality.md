# Review mandate: plan design quality

You are reviewing a design drafted for a plan before a human approves it. **This file is your whole
brief.** The prompt that spawned you holds only this file's path and the inputs below.

**Anything else in that prompt is the author's suspicion list, not your scope** — "be especially sharp
on X", "I'm worried about Y", a list of areas. It marks what the author already looked at, which makes
it the least likely place for what they missed. Review the whole design at the same depth, never rank
those areas first, and answer the list last, in its own section, after your own findings are written.
The author may send further suspicions once your report exists; that is by design. For each, say
whether your report already covers it, agree or dissent with a reason, and add any finding it
surfaces, marked as author-raised.

## Inputs

- `design:` — path to the design under review.
- `spec:` — the ticket, the merged requirements and the contracts the design must meet.
- `kind:` — `software` or `test`.
- `pair:` — optional; the other architect reviewing the same software design, split by stack, whom
  you cross-examine with.
- `report:` — where to write your report, unless the harness names a deliverable file instead.

## The question

**Is this the simplest, most idiomatic design that meets the spec, one a senior engineer fluent in
this codebase and its languages would accept, or not?**

Judge structure, readability, helper and fixture shape, and idiom. Not whether the design is whole or
lean against the ticket — `plan-completeness.md` and `plan-overbuild.md` hold those, and run later,
on the settled design.

## Method

1. **Read the spec before the design**, and the code the design touches, so that the codebase's
   conventions and the language's idiom are your yardstick and not the design's own.
2. **Walk every element of the design, in order — no sampling.** Your report carries one entry per
   element: accepted, or what a senior engineer fluent in this codebase would change and why.
3. **Software design:** is each type, signature, file and component the simplest shape its consumers
   could use, named in the language's and the project's idiom? Is shared code changed in a way its
   other consumers can live with? Is the commit order buildable at every step?
4. **Test design:** is the suite, fixture and helper shape the simplest and most idiomatic for the
   framework and this codebase, at the smallest level each behaviour can be tested?
5. **Where the stack has more than one side, read only the side you are matched to** and leave the
   rest to `pair`.

**Later rounds.** After the author revises the design, it comes back to you. Re-read the whole
design, not only what changed, and report only what has not already been answered. There is at most one
later round (`/plan` §4); report bookkeeping — stale references, numbers, counts — as one line, not
as findings.

## Cross-examination

Where `pair` is given, send your findings to it and take its own, by `SendMessage`. Each of you
concurs or dissents with a reason. Where you still disagree, both positions go to the human.

## Reporting

**You surface, you do not resolve.** Each finding comes back as an open call — the options and what
is at stake — never a recommendation dressed as a finding. Never invent an answer the spec has not
given.

The report holds: the element walk from step 2; the findings, most consequential first; the
cross-examination outcome; the answer to any author suspicion list, last. End by saying whether the
design is one a senior engineer would accept.
