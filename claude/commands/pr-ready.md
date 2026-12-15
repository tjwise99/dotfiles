---
description: Run the merge-readiness checklist for the current PR branch (scope, verify, docs sweep, code review, housekeeping). Works on any repo and any code, whoever wrote it.
---

# Get this PR merge-ready

Work through the steps below for the current branch, in order. **Do the work** — run the commands, make
the doc edits — don't just report on it. Report a short pass/fail summary per section at the end (step 6
reports the content reviewer's two verdicts instead), and stop to flag anything needing a human
decision.

This command is **source-agnostic**: it runs the same way whether the human wrote the code, an agent
wrote it in another context, or you wrote it yourself in this session. The review in step 6 always runs
as dedicated reviewers on disjoint mandates; what changes with authorship is only how they are briefed — see step 6.

**Discover the repo's conventions; don't assume them.** Before starting, skim `CONTRIBUTING.md`,
`CLAUDE.md`, and any docs index (`docs/README.md`) for: the gate commands, the merge strategy, the
doc map, and any documented local-vs-CI divergences. A repo may also ship its own project-scoped
`pr-ready` that overrides this one — if so, that wins.

**If `CONTRIBUTING.md` carries a review checklist, walk it in step 6.** Its questions are additional
to the ones below, not a replacement — a repo's checklist covers what is specific to its artifacts
(a requirements tree, an architecture model), where step 6 covers what holds anywhere.

## 1. Pre-flight (branch & scope)

- Confirm the current branch and its intended base. Get the default branch from
  `gh repo view --json defaultBranchRef --jq .defaultBranchRef.name` rather than assuming `main` or
  `master`; a stacked branch's base may be another feature branch.
- `git fetch origin`, then **rebase onto the latest base**. Use
  `git rebase --onto origin/<base> <old-base> <branch>` when the base has moved. If the repo
  squash-merges, history is rewritten on merge, so a branch cut from a since-merged branch will
  otherwise carry duplicate commits.
- `git diff --stat origin/<base>...HEAD` — confirm the diff is **scoped to intended files only**.
  Watch for local/editor settings, credentials, build output, coverage reports, and anything
  matching the repo's `.gitignore` intent that slipped in anyway.

## 2. Resolve the PR (or open one)

Every later step cites `gh pr checks <n>`. Bind `<n>` now — do not assume a PR exists.

- `gh pr view --json number,state,baseRefName --jq '.number, .state, .baseRefName'` for the current
  branch.
- **If no PR exists** — the normal case when the human wrote the code locally and ran this command
  directly — push the branch and open one: `gh pr create --base <base>`. CI starts immediately and
  its results are ready by the time you reach the review. Draft a description from the actual diff.
- **If the branch is unpushed but a PR exists**, push before reading checks; you would otherwise be
  reading a stale run.
- Use the resolved number wherever this document writes `<n>`.

## 3. Verify — lean on CI, don't re-run the full suite locally

If CI runs the same gate on every push, **that is the authoritative proof**. Push the branch and read
the result (`gh pr checks <n>`) rather than reproducing it locally. Checking CI is nearly free; a
full local run is not, and running it in a subagent as well triples the cost for the same answer.

- **Push early — here, not at the end** — so CI runs while you do the docs sweep and review. Iterate:
  if a job is red, read its log, fix, push, re-check (standalone mode; in team mode the owner who lands a round's last fix runs the gate and pushes).
- **Local runs are for fast, targeted checks only:** one changed unit test, a type-check on touched
  files, a lint of the diff — or a sanity pass before the first push exists. Never the whole gate.
- **Watch for local checks that false-pass.** A package installed in isolation by CI but resolving
  dependencies from a parent directory locally can pass on your machine and fail in CI. Check the
  repo's docs for known cases and use whatever CI-faithful recipe it provides. **Never sign off on a
  check that is known to diverge locally** — read the CI job instead.
- If a push was skipped by path filters (e.g. docs-only), the authoritative run is the last push that
  included code. Say that, rather than reporting "no checks."
- Note which tiers are relevant to this change (runtime/browser, contract/API shape, integration) and
  confirm those specific jobs went green — you are **reading** their status, not re-running them.

## 4. Documentation sweep

Update every doc the change affects. Do not assume "code-only" — most changes touch a documented
fact somewhere.

- **Find the doc map first.** A repo with a docs index has one home for each kind of fact; put the
  update where it belongs rather than restating it wherever is convenient.
- **Architecture/design docs** — if the change altered how pieces fit together.
- **A decision with a genuinely rejected alternative gets a decision record**, not a prose paragraph
  buried in a history file. Record the context, the decision, the alternatives and **why not**, the
  consequences, and the premise that would justify reopening it.
- **Testing docs** — if tiers, gates, or what a component must prove changed.
- **Component/module READMEs** — if configuration or behaviour changed.
- **Task-runner recipes and their comments** — if commands or their behaviour changed.
- **Agent instructions** (`CLAUDE.md`) — only if a *working rule* changed. Durable facts belong in
  docs a human would also read.
- Then **grep the changed area's docs for stale claims** and fix them. **Drop point-in-time numbers**
  (coverage percentages, test counts, file counts) — document the mechanism a reader can re-derive
  the current number from, not a figure that rots.
- **Drop temporal phrasing** — "now", "currently", "no longer", "previously", "recently". Each states
  a fact relative to a moment the reader does not share, and goes stale without anything failing.
  State the timeless fact.

## 5. Housekeeping

- **Save/refresh memory** — record durable, non-obvious decisions or workflow feedback; update any
  memory this PR made stale (branch/PR status especially), and delete ones proven wrong.
- Confirm no secrets, credentials, or machine-specific paths are being committed.

## 6. Code review

Once code and docs are final, review the **full diff** (`git diff origin/<base>...HEAD`).

**Thoroughness is a method, not a resolve.** Enumerate the properties the artifact must hold; check
each against the real artifact with real data, not a fixture; hunt the class behind the instance;
leave each as a check that fails on regression. Not a quota — a clean diff is clean.

**Review runs as separate reviewer agents, in every mode — never one combined pass, never a
review you hold only in your own head.** Comment/documentation discipline and test quality are each
the first thing a correctness-focused read skims past, so each gets its own reviewer with its own
mandate:

- A **content reviewer** — answers two questions, separately: is the code good, and did we build the
  right thing. Mandate: `~/.claude/reviews/pr-content.md`.
- A **comment & documentation-discipline reviewer** — comment and citation hygiene in the code *and*
  the state of the §4 documentation sweep. Mandate: `~/.claude/reviews/pr-docs-discipline.md`.
- A **test-quality reviewer** (the `testing-architect` agent, spawned review-only — no edit tools,
  the same restriction `independent-reviewer` carries by design) — whether the diff's tests
  meaningfully verify behaviour rather than merely execute lines for coverage. Mandate:
  `~/.claude/reviews/pr-test-quality.md`.
- A **requirements reviewer** (the `systems-requirements-engineer` agent, spawned review-only like
  the test-quality reviewer), spawned on **every** PR — whether each requirement or verification item
  the diff adds, edits or deletes is written to the organisation's requirements standard and still
  obliges what it did, and, where the diff touches none, whether it should have. Mandate:
  `~/.claude/reviews/pr-requirements.md`.

All of them read the same diff on disjoint mandates and report independently. Spawning them even
when you could read the diff yourself is deliberate: each lens is one that otherwise vanishes.

**If the plan supplied review params** (the `/work-ticket` flow settles them in `/plan` §3) **use them,
do not re-derive them — before you choose or spawn anything.** The plan already names the
reviewers, the implementer teammate(s) that stay alive to receive findings, the feedback channel, the
briefing row, and the ticket-specific criteria; apply that. The criteria reach the reviewers in the
plan they read, as a floor beneath each mandate — never restate them in a spawn prompt. Deriving your
own reviewer or loop here is exactly how the plan's pinned-down review loop gets silently replaced.

**If an implementer teammate is alive to receive findings, run the review as a team, not a relay** —
whether or not orchestrator mode is on. Orchestrator mode (the `/work-ticket` flow leaves it on
through this step) additionally gates `git diff …`, `Read`, and `Edit` on this thread; without it,
nothing stops you sitting in the loop except this rule, so the rule is the same either way. The
implementer(s) alive to receive findings are named teammates; spawn **every reviewer above** as
teammates too, each with the spawn prompt below — its mandate file and inputs,
not your account of the work. You spawn nothing else and relay nothing during the loop. The test-quality and requirements teammates are spawned review-only (no edit tools), the
same restriction the `independent-reviewer` teammates carry by design. Each reviewer takes its
findings **straight to the implementer** by `SendMessage`; they settle loop findings (below) between
themselves and you neither sit in that loop nor re-dispatch fixes. What reaches **you** is only what is
the human's (below) or a short readiness digest carrying the content
reviewer's final two verdicts word for word, noting any *send back* that was reworked, the delivered
code and test size against the approval sheet's estimate, and any case for changing a merged
requirement or verification item.

**During review you are silent and ask for nothing.** `/implement`'s report-to-lead contract ends when
this command starts: a live implementer reports a fix to the reviewer that raised it, never to you. You
ask no teammate for status or a head sha — read state yourself from git, `gh pr checks` and the
reviewers' report files. The owner who lands a round's last fix runs the gate and pushes; you neither
assign nor relay pushes. Between an escalation and the final digest you post nothing to the human: no
relayed teammate messages, no progress narration.

**One carve-out, on a TDD-paired item: a test-quality finding on a `test-first`-authored test does not
go to the `code-monkey` implementer** — it cannot edit tests, and `test-first` is gone by review time.
If the finding questions whether the test correctly encodes or omits a spec'd contract, it is a fork,
which the test-quality reviewer handles as below (a changed contract goes on to you and the human); if
it is mechanical test repair, the test-quality reviewer spawns `test-writer-fixer` itself to apply it.
This is the routing `/plan` §3 already names for the pairing — apply it, do not re-derive it.

**The peer loop is bounded to fixes that change no interface, contract, shared value, abstraction, or
decision the plan made.** Within that bound the reviewer and implementer resolve directly any
mechanical finding — a local rename, a missing null check, a doc fix, a comment that states a reason
instead of a mechanism, a test that asserts nothing — and **any readability finding, restructures
included**, the implementer returning each fix to the raising reviewer for a re-read. A finding whose
fix would cross the bound is a plan finding: a fork is handled as below, what is the human's goes to you. A finding
whose class is likely to recur also carries a recommendation for a tool that would check it
automatically — a linter rule, a formatter, a gate — recorded in the reviewer's report, which you read
for the human, who decides whether it becomes a ticket or lands in scope. **Everything else is a fork or the human's: any
ambiguity, any design decision, any finding that questions a contract, a shared value, an abstraction,
or the plan itself.** Neither teammate resolves such a finding between
themselves and neither invents an answer — that is the exact defect the review exists to catch.
**A fork** is a finding where the specification is silent and no bound the tree states moves; a finding
that questions a contract, wording or mapping the tree can settle counts as one — except the text of a
merged requirement or verification item, which the loop never changes: a test that disagrees with one
is fixed to it, and a case for changing the item goes in the readiness digest. **Whoever hits
a fork spawns the engineer:** the reviewer or the implementer spawns a fresh engineering agent itself,
typed for the fork's topic and one that raised no finding, handing it the fork as stated, the ticket,
the diff and the plan. The agent rules from the tree and tells the implementer and the raising reviewer directly. The ruling is recorded in the plan file per
`/plan` §5. **What reaches you
is only the human's:** scope or anything irreversible; a moved figure, bound or owner ruling; a fork the
engineering agent cannot settle from the tree; and the final readiness digest. Those go to the human,
one question at a time with a lean. **You spawn nothing and relay nothing during the loop.** Keep a running digest, read from
the reviewers' report files, on the shared
task list as a record the human reads when they choose; it is never a message posted to them.

**Do not write the reviewers' briefs.** Each reviewer's question and method live in its mandate file,
which it reads itself; the spawn prompt is the mandate path and the inputs that file lists, one per
line, and nothing else:

```
mandate: /home/<you>/.claude/reviews/pr-content.md
diff: origin/<base>...HEAD   (in <repo path>)
ticket: <issue number or task text, or omit>
plan: <path to the plan's work order, when the plan has one>
authorship: human | agent-from-lead-plan | lead
send-findings-to: <implementer teammate name, when the review runs as a team>
report: <path, unless the harness assigns a deliverable>
```

Write the mandate path with `~` expanded — the reviewer's Read tool takes only absolute paths.

**No framing, no emphasis, no focus list** — not "be especially sharp on X", not your account of the
work, not the plan's rulings restated as criteria. A list of what to look at is a list of what you
already suspected: it aims the review at the parts you have already examined and waves the rest
through. The spawn prompt is context, and independence is a property of context.

**`authorship` is the briefing row** — who wrote the code decides what the reviewers distrust, and
each mandate spells out what its value means:

| Who wrote it | `authorship:` |
|---|---|
| **The human**, or an agent in a session you had no part in | `human` |
| **An agent in another context, from a plan you wrote** (e.g. the `/work-ticket` flow) — the plan shares your blind spots, so it is suspect too | `agent-from-lead-plan` |
| **You, in this session** — the reviewers are your only independent read | `lead` |

**Your suspicions go in after the blind pass, not before.** If you have them, write them to the
scratch tree before you spawn — so they are on record and cannot be rewritten to match the result —
and send them to a reviewer only once its report exists, asking for each whether its report already
covers it. A suspicion the blind pass missed is a finding about the review as well as the diff; say so
to the human.

Lean on CI for the gate exactly as in step 3 — the mandates tell each reviewer to cite
`gh pr checks <n>` rather than re-running the suite.

### Applying findings

Every reviewer's findings converge on the same diff; apply them the same way.

**When the review runs as a team, fixes happen in the implementer teammate, not on this thread** —
each reviewer sends its findings straight to the implementer, so you neither apply fixes nor relay
them, orchestrator mode or not. A finding inside the loop's bound that reaches you anyway goes back
to the reviewer that raised it, unanswered on its merits; one that crosses the bound is a fork the raiser handles as above; what is the human's
(scope, irreversible, a moved figure, bound or owner ruling, or unsettled by the engineering agent) goes to you. The second-pass rule below holds as a direct reviewer↔implementer
exchange, not a round-trip through you. **Exception, TDD-paired item:** a test-quality fix on a
`test-first`-authored test is not the `code-monkey` implementer's to apply — a spec/contract question
is a fork the test-quality reviewer hands to a fresh engineering agent it spawns (a changed
contract goes from there to the human), and mechanical test repair is applied by a `test-writer-fixer` the test-quality reviewer spawns
(`/plan` §3's routing), since `code-monkey` cannot edit tests and `test-first` does not live into review.

**Running standalone (no implementer teammate to receive findings):**

- **Mechanical fixes** — a local rename, a missing null check, a doc correction, a comment reworded to
  state mechanism — apply them and say you did.
- **A fix touching what a finding was about** — a boundary contract, a shared value, an abstraction the
  content reviewer questioned, a doc-map placement or decision record the discipline reviewer flagged,
  a readability restructure the content reviewer asked for, or a test the test-quality reviewer found
  to be coverage-padding or built on deleted defensive code —
  **goes back to the reviewer that raised it for a second pass** on that fix. This is the class of
  defect the review existed to catch; re-introducing it while patching is the specific risk. Size is
  not the test here; subject matter is.
- **If you wrote the code yourself**, do not apply subject-matter fixes without that second pass —
  patching them yourself puts unreviewed changes back downstream of your only independent read. CI
  passing is not a substitute; CI never reviewed anything.

Commit fixes as their own review-fix commit(s), push, and re-confirm the affected CI job (standalone mode; in team mode the owner who lands a round's last fix runs the gate and pushes).

A clean diff is a clean diff — say so plainly rather than inventing issues to look thorough. **A
passing review is not authorization to merge** (step 7).

## 7. PR hygiene

- Branch pushed with the **final** commits (the branch was pushed in step 2; push again if the docs sweep
  or review fixes added any).
- **PR description matches the final state**, not an earlier draft, and the **base branch is
  correct**.
- **No open item is left in prose.** Every follow-up, limitation, deferral or open-for-the-owner item
  is fixed in this PR, filed as a ticket cited by number and name, or deferred by the human by name —
  that deferral recorded as theirs in the PR body. Do not write such a list as an outcome, and do not
  report merge-ready while one remains undisposed. Into an integration branch this matters most,
  because the branch's landing PR inherits every item its sub-PRs left behind.
- **CI all-green on the final commit** via `gh pr checks <n>`, including any expected bot comments
  (coverage reports and similar).
- Only then is it merge-ready. **Do not merge unless explicitly asked** — the merge is the
  irreversible, human-gated step. If the repo protects its default branch, an admin override bypasses
  a governance control and needs its own explicit go-ahead.
