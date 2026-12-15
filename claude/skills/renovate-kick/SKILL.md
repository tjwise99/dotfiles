---
name: renovate-kick
description: >-
  Make Renovate rebase its open PRs and run now, from a session with no browser: tick a checkbox on
  the repository's Dependency Dashboard issue (rebase all open PRs, or one branch), read it back, and
  dispatch the self-hosted Renovate workflow so the tick is acted on without waiting for its schedule.
  Invoke after a merge that Renovate's PRs must be rebased onto (a toolchain or lockfile change, a
  fix to a gate they all failed), when a Renovate PR is stuck behind a stale base, or when asked to
  "rebase all", "tick the dashboard" or "rerun Renovate".
---

# Kick Renovate

Renovate acts on the Dependency Dashboard's checkboxes only **when it next runs**. The hosted app runs
on the issue edit itself; a self-hosted Renovate (a workflow in a runner repository, on a cron) sees
the tick at its next scheduled run, up to a full cron interval away. So the kick is two steps: tick,
then dispatch the runner.

```sh
~/.claude/skills/renovate-kick/renovate-kick.sh [-R owner/repo] [--all | --branch NAME ...] \
  [--runner owner/repo[:workflow]] [--dry-run]
```

With no `-R` it uses the current checkout's repository; with no target it ticks **rebase all open
PRs**; `--branch` names one of the dashboard's `rebase-branch=` entries as the dashboard spells it
(`renovate/<topic>`), and repeats. Every target is checked before anything is written, so one unknown
branch changes nothing. `--runner` names the repository holding the Renovate workflow (default
`renovate.yml`), and passes `dryRun=none` when the workflow declares that input. Always `--dry-run`
first: it prints the one-line body diff and the dispatch it would send. `--help` prints the usage and
exit codes.

**A dispatch is not scoped to the dashboard's repository.** A self-hosted runner processes every
repository it is configured for, and `dryRun=none` makes it write to all of them. The `gh` token needs
issue write on the dashboard's repository, and `actions: write` on the runner repository for the
dispatch.

## Finding the runner

The dashboard's author shows which Renovate it is: `app/renovate` is the hosted Mend app (no
`--runner`; the edit alone triggers it). Any other author — another app, or a user whose token runs
Renovate — is self-hosted, with a workflow in a runner repository. Find it with
`gh search code --owner <org> 'renovatebot/github-action'`, or the organisation's Renovate README.

## What the output means

- **`ticked: <target>`**: the edit is in the body; Renovate acts on it at its next run.
- **`already ticked: <target>`**: an earlier tick is still pending, so the dispatch alone is the kick.
- **`not ticked on read-back`** (exit 3, no dispatch): either the edit was lost, because Renovate
  rewrote the body between the read and the write, or Renovate already acted and unticked it. Check
  the open Renovate PRs' branches: a new commit on each, based on the default branch's current tip,
  means it acted. Otherwise run it again.
- **`no such checkbox`** (exit 1): the branch has no open PR (merged, closed or not yet created), or
  the dashboard lists it in another section. Read the dashboard.
- **`dispatched: … run <id>`**: a new `workflow_dispatch` run exists. The runner's concurrency group
  may queue it behind a run in progress; that is a wait, not a failure. **`no new run listed`**
  (exit 1) means the dispatch was accepted but not yet seen. Check the run list before sending
  another, or two runs queue.

## Afterwards

Rebased PRs re-run their checks, and those with automerge re-enter a merge queue on their own. Watch
the queue drain, not the dashboard: a rebased PR that fails a check stays open, and the dashboard
says nothing about it.
