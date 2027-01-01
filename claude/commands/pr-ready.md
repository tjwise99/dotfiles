---
description: Run the merge-readiness checklist for the current PR branch (scope, verify, docs sweep, code review, hygiene). Works on any repo and any code, whoever wrote it.
---

# Get this PR merge-ready

Work through the steps below for the current branch, in order. **Do the work**: run the commands,
make the doc edits. End with a short pass/fail per section (step 6 reports the content reviewer's two
verdicts instead), and stop on anything needing the user's decision.

**Two paths, decided by whether a ticket exists.** **Ticketed work** (the branch names a ticket or the
PR closes one, whoever filed it, whichever flow it came through and however small the diff) runs
the four-reviewer panel against live `test-writer` and `code-monkey` teammates. **A one-off session**
(no ticket at all, whoever wrote the code) gets one `independent-reviewer` on the
`pr-content` mandate, and this session applies its findings.

**Discover the repo's conventions first.** Skim `CONTRIBUTING.md`, `CLAUDE.md` and any docs index
(`docs/README.md`) for the gate commands, merge strategy, doc map and documented local-vs-CI
divergences. A project-scoped `pr-ready` overrides this one. A review checklist in `CONTRIBUTING.md` is
walked in step 6, on top of the questions below.

## 1. Pre-flight (branch and scope)

- Confirm the branch and its intended base. Get the default branch from
  `gh repo view --json defaultBranchRef --jq .defaultBranchRef.name`; a stacked branch's base may be
  another feature branch.
- `git fetch origin`, then **rebase onto the latest base**, with
  `git rebase --onto origin/<base> <old-base> <branch>` when the base moved: in a squash-merging repo a
  branch cut from a since-merged branch otherwise carries duplicate commits.
- `git diff --stat origin/<base>...HEAD`: the diff holds **intended files only**, with no local or
  editor settings, credentials, build output, coverage reports or anything the `.gitignore` intends to
  keep out.

## 2. Resolve the PR (or open one)

- `gh pr view --json number,state,baseRefName --jq '.number, .state, .baseRefName'`; use the number
  as `<n>` below.
- **No PR**: push and `gh pr create --base <base>`, with a description drafted from the actual diff.
- **Unpushed branch with a PR**: push before reading checks, or you read a stale run.

## 3. Verify: lean on CI

Where CI runs the gate on every push, **CI is the proof**: push and read `gh pr checks <n>`; do not
reproduce it locally or in a subagent.

- **Push early**, so CI runs during the sweep and review. A red job: read its log, fix, push,
  re-check. On ticketed work the teammate who lands a round's last fix pushes; the lead reads CI.
- **Local runs are targeted only**: one changed unit test, a type-check on touched files, a lint of the
  diff, or a sanity pass before the first push. Never the whole gate.
- **Never sign off on a local check known to diverge from CI** (a package CI installs in isolation
  that resolves from a parent directory locally); use the repo's CI-faithful recipe or read the CI job.
- A push skipped by path filters: the authoritative run is the last push that included code. Say so,
  rather than "no checks".
- Name the tiers this change touches (runtime, contract, integration) and confirm those jobs are
  green.

## 4. Documentation sweep

Update every doc the change affects; most changes touch a documented fact somewhere.

- **Find the doc map first** and put each update in the one home it assigns.
- **Architecture and design docs**, if how pieces fit together changed.
- **A decision the change makes** (WisewareOrg repositories): read the [ADR
  template](https://github.com/WisewareOrg/.github/blob/main/ADR-TEMPLATE.md); one that meets its
  bar gets an ADR, and one below it gets none.
- **Testing docs**, if tiers, gates or what a component must prove changed.
- **Component READMEs**, if configuration or behaviour changed.
- **Task-runner recipes and their docs**, if commands changed.
- **`CLAUDE.md`** only if a working rule changed; durable facts go in docs a human also reads.
- **Grep the changed area's docs for stale claims.** Drop point-in-time numbers (coverage, test or
  file counts) for the mechanism that re-derives them, and temporal phrasing ("now", "currently", "no
  longer", "previously", "recently") for the timeless fact.

## 5. Housekeeping

- No secrets, credentials or machine-specific paths are committed.

## 6. Code review

Once code and docs are final, review the **full diff** (`git diff origin/<base>...HEAD`). The review
always runs in separate reviewer agents, never in your own head.

**Thoroughness is a method, not a resolve.** Enumerate the properties the artifact must hold; check
each against the real artifact with real data, not a fixture; hunt the class behind the instance;
leave each as a check that fails on regression. A clean diff is clean.

### The reviewers

**Ticketed work: the panel**, each on its own mandate, all on every PR:

- **Content** (`independent-reviewer`): is the code good, and did we build the right thing.
  Mandate: `~/.claude/reviews/pr-content.md`.
- **Comment and documentation discipline** (`independent-reviewer`): comment and citation hygiene,
  and the state of the §4 sweep. Mandate: `~/.claude/reviews/pr-docs-discipline.md`.
- **Test quality** (`testing-architect`, spawned review-only): whether the tests verify behaviour
  rather than execute lines. Mandate: `~/.claude/reviews/pr-test-quality.md`.
- **Requirements** (every repository, with the mandate's `scope:` input;
  `systems-requirements-engineer`, spawned review-only): whether each requirement or verification item
  the diff touches meets the organisation's standard and still obliges what it did, and, where it
  touches none, whether it should have. Mandate: `~/.claude/reviews/pr-requirements.md`.

**A one-off session: one `independent-reviewer`** on `~/.claude/reviews/pr-content.md`.

### Briefing

**Ticketed work with no `/plan`** (it skipped `/work-ticket`): spawn the `test-writer` and `code-monkey`
teammates yourself beside the panel, and omit `plan:`. The missing plan never downgrades the review.

**Where `/plan` ran, it already settled the review params** (reviewers, live teammates, routing,
briefing row, ticket-specific criteria). Use them; derive nothing. The criteria reach the reviewers in
the plan they read, never in a spawn prompt.

**Do not write the reviewers' briefs.** The spawn prompt is the mandate path (`~` expanded; the Read
tool takes only absolute paths) and its inputs, one per line, nothing else:

```
mandate: /home/<you>/.claude/reviews/pr-content.md
diff: origin/<base>...HEAD   (in <repo path>)
ticket: <issue number or task text, or omit>
plan: <path to the plan's work order, when there is one>
authorship: human | agent-from-lead-plan | lead
scope: org | repo   (requirements reviewer only)
send-findings-to: <test-writer name>, <code-monkey name>   (ticketed work only)
report: <path, unless the harness assigns a deliverable>
```

**No framing, emphasis or focus list**, and not the plan's rulings restated as criteria: a list of
what to look at aims the review away from what you missed.

**`authorship` is the briefing row**; each mandate says what its value tells the reviewer to distrust:

| Who wrote it | `authorship:` |
|---|---|
| **The user**, or an agent in a session you had no part in | `human` |
| **An agent in another context, from a plan you wrote** (the `/work-ticket` flow); the plan shares your blind spots | `agent-from-lead-plan` |
| **You, in this session**; the reviewers are your only independent read | `lead` |

**Your suspicions go in after the blind pass.** Write them to the scratch tree before you spawn; send
them to a reviewer only once its report exists, asking whether its report covers each. A suspicion the
blind pass missed is a finding about the review too; tell the user.

### Ticketed work: the loop runs without you

Spawn every panel reviewer as a named teammate beside the live `test-writer` and `code-monkey`. You
spawn nothing else and relay nothing.

- **Routing.** A finding whose fix changes a test goes to `test-writer`, which hands any resulting
  rework to `code-monkey`; a finding needing only code, comment or doc rework goes straight to
  `code-monkey`. A finding never passes through you; one that reaches you anyway goes back to its
  reviewer unanswered.
- **The peer bound.** Within a fix that changes no interface, contract, shared value, abstraction or
  plan decision, the reviewer and the fixer settle any mechanical finding (a local rename, a missing
  null check, a doc fix, a comment stating a reason instead of a mechanism, a test that asserts
  nothing) and **any readability finding, restructures included**; the fixer returns each fix to the
  raising reviewer for a re-read.
- **Forks.** Anything beyond the bound (an ambiguity, a design decision, a finding that questions a
  contract, a shared value, an abstraction or the plan) is never settled between teammates. Where the
  specification is silent and no bound the tree states moves, it is a fork: **the reviewer that raised the finding spawns
  a fresh engineering agent**, typed for its topic and one that raised no finding, with the fork as
  stated, the ticket, the diff and the plan; it rules from the tree and tells the fixer and the raising
  reviewer directly, and the ruling is recorded in the plan file per `/plan` §5, or in the reviewer's
  report on a one-off session. A standards breach is ruled only on how it is fixed, never whether;
  only the user may waive one. The text of a merged or accepted requirement or verification item
  never changes in the loop: a test that disagrees with one is fixed to it, and a case for changing
  the item goes in the readiness digest, and from there through `requirements-first` before any test
  or code moves (WisewareOrg PROCESS.md ORD-3).
- **A recurring class.** A finding whose class is likely to recur also names the tool that would catch
  it automatically (a linter rule, a formatter, a gate) in the reviewer's report, for the user to
  ticket or take in scope.
- **What reaches you is only the user's**: scope or anything irreversible; a moved figure, bound or
  user ruling; an item not accepted, which goes through `requirements-first` (a base item's on its
  own `bug` issue and PR, which this one waits for); a fork the engineering agent cannot settle from
  the tree; and the final readiness digest. Take each to the user, one question at a time with a
  lean.
- **During review you are silent.** Ask no teammate for status or a head sha; read state from git,
  `gh pr checks` and the reviewers' report files. Post nothing to the user between an escalation and
  the digest. Keep a running digest from the report files on the shared task list, for the user to
  read when they choose.
- **The readiness digest** carries the content reviewer's two final verdicts word for word, any *send
  back* that was reworked, and any case for changing a merged or accepted requirement or verification
  item.

### One-off session: you apply the findings

- **Mechanical fixes** (a local rename, a missing null check, a doc correction, a comment reworded to
  state mechanism): apply them and say so.
- **A fix touching what a finding was about** (a boundary contract, a shared value, a questioned
  abstraction, a doc-map placement or decision record, a readability restructure, a padded test) goes
  back to the reviewer for **a second pass** on that fix. Subject matter, not size, decides. If you
  wrote the code, never apply such a fix without that pass; CI passing is no substitute.
- Commit fixes as their own review-fix commits, push, and re-confirm the affected CI job.

A clean diff is a clean diff; never invent issues to look thorough. **A passing review is not
authorisation to merge** (step 7).

## 7. PR hygiene

- The branch is pushed with the **final** commits.
- **The PR description matches the final state**, and the **base branch is correct**.
- **No open item is left in prose.** Every follow-up, limitation, deferral or item open for the user is
  fixed in this PR, filed as a ticket cited by number and name, or deferred by the user by name, that
  deferral recorded in the PR body. Never report merge-ready while one remains, least of all into an
  integration branch, whose landing PR inherits every item its sub-PRs leave.
- **The review covers the final commit.** A commit the reviewers have not read, a one-line config change
  included, goes back to them before the PR is called merge-ready or queued; a merge authorisation
  already given does not waive it.
- **CI is all green on the final commit** (`gh pr checks <n>`), expected bot comments included.
- Only then is it merge-ready. **Do not merge unless explicitly asked.** An admin override of branch
  protection needs its own explicit go-ahead.
