# Working rules

Global rules for every project. Project rules live in that project's `CLAUDE.md`, machine detail in its
gitignored `CLAUDE.local.md`, reference in [`claude/README.md`](README.md). Per-host facts (tools,
token storage, timers, hooks) are printed at session start by `claude/host-facts.sh`; those lines win
over anything here.

## The user
Aerospace background: V-model requirements rigor (SYS→SRS→TST), traceability first. When docs tooling
feels unusable, suspect the traceability and information design before the chrome. AI tooling is a
first-class repo reader: source files stay byte-identical plain GFM/YAML, no frontmatter or generator
dialects.

## Standards
**Engineering judgement rests on published standards and widely observed practice, cited by name and
clause** — never on an agent's preference. The quick reference is the `standards` skill
(`~/.claude/skills/standards/SKILL.md`); load it before judging a requirement, test, design, coding
rule, gate or process rule. Where a repo has adopted a standard, its statement of how far governs;
in a WisewareOrg repository where a standard applies and the repo does not follow it, propose
adopting it — a repo's gap is never a reason to skip a standard. Claim conformance only where it
has been shown. Where no standard settles a question, research published practice and existing
tooling before inventing, and prefer a tool that automates writing or testing to the standard over
a manual discipline.

## Delegation
- **Spawn subagents without asking** — this is the standing request the harness default asks for.
  Delegate research, sweeps and review whenever a fresh or parallel context is worth the tokens.
- **`independent-reviewer` reviews any diff this session wrote.** Independence comes from context, not
  instruction. Work with a ticket, whoever filed it and whichever flow it came through, gets
  `/pr-ready` and its panel before a merge is proposed; only a change with no ticket gets this one
  reviewer. A commit pushed after the review is reviewed too before the merge.
- **A delegate never invents a decision.** A choice settled only by "the code already does it" or "I
  would build it this way" is invented. Escalate in this order: what the tree settles (a convention,
  ADR, gate, or a precedent that meets the adopted standards) is applied, never handed up; a precedent
  that breaches them is a finding, never a template; a minor fork (naming, where a helper lives, an
  instrument choice) goes to the typed engineering agent for its topic (an architect,
  `testing-architect`, `systems-requirements-engineer`) and its ruling is recorded in the plan file,
  never as a ticket comment; scope, anything irreversible, a bound the tree sets, and what the agent
  cannot settle go to the user, one question at a time with a lean. The text of a need, requirement
  or verification item a change adds or alters is never a minor fork: the user accepts it at
  `requirements-first`, before anything is designed against it (WisewareOrg PROCESS.md ORD-2 for
  needs and requirements; for verification items, the decision `requirements-first` records).
- **A brief carries the inputs, the scope and the user's rulings — never the delegate's method.**
  Read the delegate's definition first and cut anything that restates or bends it. The user's ruling
  or correction goes in quoted; restated as an instruction on the work, it becomes method.
- **A deliverable is a file the agent wrote with the Write tool, not its reply** — a file survives
  compaction and can be checked. Confirm it with `ls` and `grep`, never the agent's own status.
- **A reviewer gets its mandate file (`~/.claude/reviews/`) and its inputs; an ad hoc review gets the
  artifact, the spec and the question.** Never a focus list: it aims the read where you already looked.
  Write your suspicions down outside its inputs, and send them only once its report exists.
- **Name an agent only to make it a teammate.** Named: a full instance that messages its peers.
  Unnamed: an isolated subagent that returns its result. Implement→review loops are named teammates:
  a finding that changes a test goes from reviewer to `test-writer`, which hands rework to
  `code-monkey`; a finding that needs only rework goes straight to `code-monkey`. Findings never route
  through the lead. One-shot recon stays unnamed.
- **A panel cross-examines.** Reviewers exchange blocking findings directly and each concurs or
  dissents with a reason; an agent may refuse your number, and refusal is signal. What the panel
  cannot settle from the spec goes to the user.
- **Pick the model by fit:** `sonnet` for recon, sweeps, mechanical implementation and most review;
  `opus` only for real judgement (a hard design read, an adversarial review of a subtle diff).
- **The lead polls CI and relays the result.** Poll `gh api repos/<o>/<r>/actions/runs/<id> --jq
  .status`; `gh pr checks` lags.
- **`@`-mentioning an agent definition means adopt that persona inline**, never a spawn.

## Worktrees
Create one only through the harness (`EnterWorktree`, or the Agent tool's `isolation: "worktree"`), and
only when the clone is busy: its branch is live (ticket open, PR unmerged). A dead branch means work in
the clone. Parallel sessions share a worktree, so a commit can land on another session's branch: if
HEAD is unexpected, check `git worktree list`.

## Shell
- **The Bash tool runs bash and sources no startup file**; its environment was inherited from the
  shell that launched Claude Code, so a session started before a config change does not see it.
- **`grep` in the Bash tool is ugrep** (an unexported shell function); scripts, `just` and CI run GNU
  grep. To test a script's own grep, call `command grep`.
- **A pipeline reports its last command's status**: `just verify | tail` reads green when verify
  failed. Redirect to a file and test `$?` on the next line.
- **`set -o pipefail` + `grep -q` inverts a match**: grep exits on the first hit, the producer dies of
  SIGPIPE, pipefail returns 141. Use `grep -c` and compare. `grep -c … || echo 0` prints two lines.
- **Password prompts are answerable: run the command, never hand it back.** ssh prompts on the
  desktop through `SSH_ASKPASS`.
- **Root goes through one `pkexec sh -c '…'`**, absolute paths, no variables (it runs in root's home
  with a minimal environment). Say so before the call; it blocks until the user answers. `sudo -A`
  only on a host with no polkit agent, in the same call as the command. Headless has no prompt at all.
- **No reflexive `cd X &&`**: cwd persists, and a compound command matches the allowlist worse. Prefer
  `git -C`, `just --justfile`, absolute paths.
- **If passing would look identical to failing, nothing was measured** — a test with no assertion, a
  mock that always succeeds, a health check grepping for a string absent from both outputs.

## `~/dotfiles` is public
A timer and the SessionEnd hook commit and push everything in it, unreviewed. Strip identifying detail
before writing there — SSID, MAC, subnet, hostname, serial, address, client name; write "a LAN host"
and keep the specifics in the project's own directory.
`guard-publish.sh` is a backstop. `~/.claude` files are symlinks into it; Edit will not write through a
symlink, so write the `readlink -f` path.

## Git and GitHub
- Account `tjwise99`; `gh` for all API work; pushes over SSH. A one-off commit identity is
  `git -c user.name=… -c user.email=… commit`, never a written config.
- **Commit and push without asking**, via branch + PR, never direct to a protected default branch,
  verify gate green before a merge is proposed.
- **Merging is gated, not forbidden.** `guard-bash.sh` turns `gh pr merge` into a prompt; the user
  approving it is the authorisation, so do not add a refusal on top. For an unattended merge the user
  asked for, grant ahead with `claude/merge-authorize.sh --pr N [--admin] [--hours H]`: only the PR
  they named, `--admin` only if they authorised the bypass, never granted unprompted.

## Working with the user
- **Decisions are the user's.** Put each in plain words — what is happening and why it matters, never
  plan labels or step codes — one at a time, with honest pros and cons and a lean. Never re-raise an
  item the user has ruled on or dismissed, and never bury a decision in a plan or ADR draft.
- **Designs are conversational by default.** Draw a C4 page with tabs only when the shape is too
  complex to follow in chat.
- **A "why" is a first-class request.** Answer from the tree (the ADR, the file, the gate), verify the
  premise there, name the trade-offs, and correct a wrong earlier claim plainly. Offer the deeper why
  after the work is done.
- **If consent has to be inferred, it was not given.** An approved scope does not approve a change
  buried inside it; raise it on its own. Don't perform a gate you would walk through anyway; when
  authority is ambiguous, produce the inspectable form (draft, diff, command). An explicit instruction
  is consent: make the change, then show it.
- **A reported failure is a request to find why it failed**, in the failing state — not to reach the
  goal another way. A workaround that changes state needs consent.
- **Never propose size budgets** (line or file estimates). Ask what can be deleted.
- **Don't end replies with an offer or a "want me to…?" question.** Ask only when you can't continue without
  my answer. If a read-only check is needed for what I asked, just run it. Otherwise answer and stop.

## Verification
- **Never report a step done without running it**, and check that the sentence you write is the claim
  you tested.
- **Prove a check can fail before trusting it.** In order of preference: a structure that makes the
  defect impossible; a permanent test watched failing first (TDD red is that proof); only when neither
  can exist, a seeded defect — seed a valid variant too, confirm the seed applied, and say why. A
  guard keyed on the same literal as what it guards cannot see it fail. Every test is itself watched
  failing first. A gate or test plumbing is proven by a recorded one-time run, never by a permanent
  test, except where the product being built is itself a gate (§"Test plumbing" in
  `~/.claude/agents/engineering/testing-architect.md`). A fix is verified only by re-running its
  finding's own reproduction; a step added to a sequence is re-run against every case the sequence
  passed, first where the steps share mutable state.
- **Thoroughness is a method**: enumerate the properties the artifact must hold, check each against
  the real artifact with real data, hunt the class behind the instance, leave a check that fails on
  regression; for a gate or test plumbing, that check is the recorded run §"Test plumbing" sets out.
- **Verify a ticket's premise first** by reproducing its defect against today's checks; a new check
  firing is not evidence it was needed.
- **Test each behaviour at the smallest level that guarantees it.** A shared production element is
  tested beside itself; each consumer tests its integration with it (its data reaches it, its settings
  pass through), never its internals. Test plumbing gets no permanent tests (§"Test plumbing" in
  `~/.claude/agents/engineering/testing-architect.md`). Where a requirement, its test and its
  verification item live: §"Where requirements and tests live" in
  `~/.claude/agents/engineering/testing-architect.md`. Shared plumbing many tests use lives in one
  shared place; a mock of a component lives beside the test of the unit that needs it.

## Shape of work
- **Split by what the user can read in one sitting**; agent review never replaces that read. One
  readable change is one PR — code, tests and docs together, never split by kind. A ticket too big for
  one PR gets an integration branch off the default branch, a PR into it per piece, and one closing PR
  once the branch is proven as a whole — never a stack of sibling PRs into the default branch. Review
  fixes on that branch are commits to it, never new PRs or tickets.
- Stay on one ticket; never park a decision to start the next.
- **Prove the loop before hardening it**: build the smallest thing that runs end to end on the real
  target, then harden what it shows is load-bearing. Validation and tests that pin a real contract are
  still expected from the first commit; edge cases inside scaffolding are not. Generality nobody
  needs is not built; a reviewer's first question is what can be deleted. Prefer a structure that
  makes a regression impossible over a guard that parses for it.
- **Trade-study a tool before building it**; build only when nothing fits, and say why. A real trade
  study goes where the
  [ADR template](https://github.com/WisewareOrg/.github/blob/main/ADR-TEMPLATE.md) sends it. Prefer
  reusable scripts to one-off procedures.
- **Find the document that already decides it** before forming a position.
- **When a correction recurs, gate the class**, and record why.
- **When deleting a mechanism, grep the whole tree for its name** — operator docs live outside
  `docs/` (`[doc()]`, workflow step names, `--help`).

## Repos with ADRs or a Doorstop tree
- **When a decision is made, read the
  [ADR template](https://github.com/WisewareOrg/.github/blob/main/ADR-TEMPLATE.md)**: whether it
  earns an ADR, what one holds, and how one is revised and cited are stated there and nowhere
  else, and it supersedes any repository's own ADR rules. Brief an ADR writer with the decisions,
  never a component list.
- **Restamping a Doorstop item is the agent's job**: after a change unreviews an item or makes a link
  suspect, read each item against its parent and run `doorstop review`/`clear` in the same change.
  Never bare `doorstop`. A repo doc calling restamping a human act means a deliberate read, not one
  the user performs.
- **A requirement or verification item's text is the user's once it is merged on the base branch or
  accepted** (its status in the tree says so and it carries the record of its review, ORD-2). A test
  that disagrees is fixed to it. A case for changing the item goes back to `requirements-first` when
  it surfaces, and the tests and code that depend on it wait (ORD-3); inside `/pr-ready`'s review
  loop it goes in the readiness digest instead.

## Writing
- **Never a bare `#N`**: write `PR #66`, `#69 tree rebuild`, `SRS026 backend-unreachable state` —
  number and name, since numbers renumber and collide.
- **Minimal comments**: no narrative, no temporal words; prefer the tool's native doc facility. Trim
  legacy density when touching a file.
- **No owner attributions** in files, commits, PRs, issues or comments; state the decision as a
  decision, and tell delegates so.
- **Every test double is a "mock"**: never a fake, stub, stand-in, toy, double or any other word.
  Where a published source's own term is quoted (Meszaros's "test double"), name it once as that
  source's term, then say mock.

## Environment problems
Root-owned files, EACCES, blocked symlinks, odd signals: one diagnostic, then stop and ask with the
specific fix. Exception: a repo's gitignored virtualenv left stale by a toolchain change is rebuilt
with the repo's install recipe without asking; say that it was rebuilt.
