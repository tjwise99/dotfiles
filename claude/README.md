# Claude Code configuration

`CLAUDE.md` loads into every context of every project, so it holds only rules that change behaviour.
Reference material, consulted rarely rather than applied each session, lives here.

## What deploys where

`CLAUDE.md`, `settings.json`, `agents/`, `skills/`, `commands/`, `mods/` and `reviews/` under
`~/.claude/` are Home Manager out-of-store links that resolve into `~/dotfiles/claude`, so an edit in
the repo is live without a rebuild. The hook scripts below are invoked by absolute path from
`settings.json` and are not linked anywhere. A mod loads only when `settings.json` names its folder in
`CLAUDE_CODE_PLUGIN_DIRS`.

`~/dotfiles` is a public repo. `dotfiles-sync.timer` runs `tools/sync.sh` every 20 minutes, and a
`SessionEnd` hook in `settings.json` runs the same script when a session ends. `sync.sh` takes a lock,
so a timer run and a session-end run never collide; the one that loses skips.

`settings.json` env sets `CLAUDE_CODE_SHELL` to the full path of bash, so the Bash tool runs bash; the tool exports it as `SHELL`, and pkexec refuses one not listed in `/etc/shells`. A `PreToolUse` hook on
`Agent` denies a spawn that names no model, names Fable, or is a fork.

## Hooks

| Script | Event | Does |
|---|---|---|
| `host-facts.sh` | SessionStart | Emits this machine's resolved state as context, and warns when `user.email` comes from a repo-local git config |
| `guard-bash.sh` | PreToolUse / Bash | Gates an actual `gh pr merge` or gh `--admin`: `allow` under an unexpired `merge-authorize.sh` grant, else `ask`; matched per simple command, so mentions do not trip it |
| `guard-publish.sh` | PreToolUse / Edit\|Write\|NotebookEdit | Asks before writing network-identifying detail into the published tree |
| `guard-read.sh` | PreToolUse / Read | Denies oversized image reads, with a downscale remedy (`magick` named only when installed) |
| `guard-agent.sh` | PreToolUse / Agent | Denies a spawn whose `model` is missing, empty or fable, or whose `subagent_type` is `fork` |
| `orchestrator-gate.sh` | PreToolUse / Grep\|Glob; sourced by the three guards, `deliverable-assign.sh` and `deliverable-verify.sh` | In orchestrator mode, denies main-thread content-dumping tools so the driver delegates |
| `orchestrator-toggle.sh` | UserPromptExpansion | Sets or clears the session's orchestrator-mode marker (user-typed `/orchestrate`, `/work-ticket`, `/discover`, `/plan`, `/implement`) |
| `orchestrator-cleanup.sh` | SessionEnd | Removes this session's marker |
| `tools/sync.sh` | SessionEnd | Commits and pushes `~/dotfiles` |
| `deliverable-assign.sh` | SubagentStart | In orchestrator mode, tells each subagent the deliverable file it must write |
| `deliverable-verify.sh` | SubagentStop | In orchestrator mode, blocks a subagent's stop until its deliverable is non-empty (one bounded retry) |

A guard exits silently to allow, or prints a `permissionDecision` JSON envelope. `deny` stops an action
the model must not take and names the way round (`guard-read.sh` on an oversized image: downscale and
re-read, or ask the user for a smaller copy; the orchestrator gate on a main-thread read: delegate). `ask` is for
a remedy that is a human judgement (`guard-publish.sh` on network-shaped detail, `guard-bash.sh` on a
PR merge).

**Input parsing differs per script:**

- `guard-bash.sh`: `jq`, then `python3`, then the raw envelope (a gate that cannot read its input must
  not pass what it exists to catch).
- `guard-publish.sh`: `jq`, then `python3`; with neither, the field reads empty and the write is
  allowed.
- `guard-read.sh`: `jq`, then `python3`; with neither, the path is empty and the read is allowed.
- `orchestrator-gate.sh`, `orchestrator-toggle.sh`, `orchestrator-cleanup.sh`, `deliverable-assign.sh`
  and `deliverable-verify.sh`: `jq` only; without it they exit allowing (fail open), so orchestrator
  mode is inert on a host with no `jq`.
- `host-facts.sh` parses no hook input; it reads `~/.claude.json` with `jq` only when `jq` exists.

**`guard-read.sh`** exists because image reads dominate context cost. It decides on canvas
size where `magick` can measure it and falls back to bytes (800000) only where it cannot. It must not
check both: a downscaled PNG of a dense image stays large on disk, and the guard would reject its own
remedy's output.

**`host-facts.sh`** is why `CLAUDE.md` carries no per-host claims. Which tools exist, how the GitHub
token is stored, whether Docker is installed, whether the sync timer runs and whether the gitleaks hook
is armed differ per machine; resolving them at session start keeps them true on every host.

**`merge-authorize.sh`** writes the ahead-of-time merge grant: `--pr N`, optional `--admin`, `--hours H`
(default any PR, 12h), to `~/.claude/merge-auth` (outside `~/dotfiles`, so never published; it expires
on its own). `--revoke` deletes it, `--show` prints it. Run it as `! claude/merge-authorize.sh ...` or
have a session run it. `--admin` (branch-protection bypass) is authorized only when the grant carries
`admin=1`.

## Orchestrator mode

A session-scoped mode that keeps the main thread a lean orchestrator. While on, content-dumping tools
(`Read`, `Edit`/`Write`/`NotebookEdit`, `Grep`/`Glob`, and `Bash` forms that dump file, diff or tree
content: `git show`/`diff`/`log -p`, `rg`, file readers, `gh pr diff`) are **denied on the main
thread**, so looking at or changing a file means sending a subagent. The gate `deny`s, never `ask`s:
the model gets a reason and delegates.

- **Marker.** `~/.claude/orchestrator-mode/<session_id>` holds an epoch expiry (8h). `orchestrator-toggle.sh`
  sets and clears it on user-typed commands; `SessionEnd` removes it; a stale or corrupt marker is
  pruned on sight. Never published.
- **Exempt:** subagents (the gate exits on `agent_id`, present only inside a subagent), the scratch
  tree, the deliverables tree (`~/.claude/deliverables/`, so the lead can read back what agents wrote
  and recover an unfinished synthesis), the plan store (`~/.claude/plans/`, read and write), and, for
  `Read` only, the files the Artifact tool's `read` saves under
  `~/.claude/projects/<project>/<session>/tool-results/artifact-<name>.html`.
- **Deliverables.** `deliverable-assign.sh` gives each subagent a path that is a pure function of
  `session_id` + `agent_id` under `~/.claude/deliverables` (not `/tmp`, not deleted at `SessionEnd`);
  `deliverable-verify.sh` refuses its stop until the file is non-empty, with one retry
  (`stop_hook_active`) before the harness cap. This makes "a subagent's deliverable is a file it wrote"
  structural.
- **Coverage.** In-process subagents (the `/discover`, `/plan`, `/implement` flow) share the session id,
  carry `agent_id` and stop once, so assign-and-verify fits. Pane teammates (`teammateMode:
  tmux`/`iterm2`) are separate `claude` processes with their own session id and no marker, so they
  escape enforcement; in-process teammates fire `SubagentStop` once per turn, so they are nudged, not
  cleanly enforced. Teammates coordinate by `SendMessage`, not the deliverable file. `teammateMode:
  auto` resolves to in-process only outside tmux/iTerm2; pin `"teammateMode": "in-process"` for
  coverage independent of the terminal (cost: no side-by-side panes). `/implement` and `/pr-ready` run
  implementers and reviewers as teammates that `SendMessage` each other and escalate ambiguity to the
  user; one-shot recon stays unnamed subagents, deliverable-enforced.
- **Off by default.** With no marker the gate is inert. `/orchestrate on|off` toggles it;
  `/work-ticket`, `/discover`, `/plan` and `/implement` turn it on.

## Agents

`agents/` holds the typed engineering agents the commands spawn. Tests and code have separate owners:
`test-writer` owns every test, writing the failing tests before code and writing or repairing tests
after it; `code-monkey` writes production code to make them pass and never writes or edits a test.
`codebase-tutor` and the status-page skills (`self-hosted-status-page`, `job-scheduler`,
`schedule-keeper`) are archived on branch `archive/retired-2026-12`; restore with
`git checkout archive/retired-2026-12 -- <path>`.

## Mods

A mod is a Claude Code plugin with a hooks module, kept in `mods/<name>/` and enabled by listing that
folder in `CLAUDE_CODE_PLUGIN_DIRS` in `settings.json` (folders separated by `:`). Removing the entry
disables it; a running session picks up the change after a restart.

- **`mods/team-watch/`** repairs agent-team message delivery and idle-notification spam: it delivers a
  message to a busy teammate in its next tool result, swallows idle notifications, nudges a teammate
  whose background command finished while idle, tells the lead when teammates stopped silently or the
  team has been quiet for 10 minutes (recommending the `run-watchdog` skill), suggests recycling a
  teammate past 250k context or 120 min, and closes one idle for 30 min. Its own `README.md` has the
  full table, log location and test.
- **`mods/compact-on-request/`** registers the `request_compaction` tool: a call queues a compaction
  that runs when the current turn ends, equivalent to `/compact`, with optional `instructions` naming
  what the summary must keep.

## Review mandates

`reviews/` holds one brief per review a command runs: requirements-first's requirements review (the
requirements mandate `/pr-ready` also runs), design-first's design-quality read, `/plan`'s
completeness and overbuild reads, and `/pr-ready`'s content, documentation-discipline, test-quality
and requirements reviewers. The reviewer reads its own
mandate; the lead's spawn prompt carries only the mandate path and input paths. The author's suspicions
are sent only once the blind report exists.

The bar lives in a mandate file rather than an agent definition so any agent can hold it
(`testing-architect` runs the test-quality mandate). `independent-reviewer` treats a focus list in any
brief, mandate or not, as the author's suspicions rather than its scope, which covers ad hoc reviews.

## Restoring an MCP server

None are configured; `host-facts.sh` reports what is live. GitHub work goes through `gh`, browser
automation through the Playwright CLI.

- **github** needs a PAT minted for it (the keyring token belongs to `gh`):

      claude mcp add --transport http github https://api.githubcopilot.com/mcp \
        --header "Authorization: Bearer <PAT>"

- **playwright**: MCP spawns without a shell, so `command` must be an absolute npx path (there is no
  system node):

      claude mcp add-json playwright \
        '{"type":"stdio","command":"'"$(mise which npx)"'","args":["-y","@playwright/mcp@latest"],"env":{}}'
