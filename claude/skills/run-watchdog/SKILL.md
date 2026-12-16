---
name: run-watchdog
description: >-
  Recurring watchdog for long-running work: detached builds, test runs, device test chains, soaks and
  captures. Schedules a 30-minute check that verifies progress from files and processes (never from an
  agent's status claim), fixes mechanical stalls, and reports one line per tick. Invoke at the moment
  you start any build, test run, capture or background wait expected to take more than about 10
  minutes, whether or not the user is present, and when the user asks to "keep an eye on", "watch",
  or "babysit" a run. Covers every long run, whoever started it; a teammate's run is armed by the lead, never by the teammate; the team-watch plugin reports team silence and recommends this skill, but arms nothing.
---

# Run watchdog

Unattended work stalls quietly (a chain waits on a marker nobody writes, a build hangs with a frozen
log, a full disk turns results into zeros). Each tick checks evidence, never the narrative.

## Set up (once per session)

The watchdog lives in the lead's session, never a teammate's. A teammate that starts a long run
reports its pid and log to the lead, which arms the watchdog; a tick never wakes an agent to read a
log.

1. **Write down what to watch** before scheduling; the tick prompt names it concretely:
   - log/marker directories and naming (`<job>.log`, `<job>.log.done`);
   - each job type's progress line (e.g. a build's task counter) and failure markers;
   - evidence directories whose mtimes prove a capture or soak is advancing;
   - capture destinations to check for free space, and which are RAM-backed (`tmpfs`);
   - invariants for the whole run (a pipeline paused, a lock held by one job at a time);
   - where stage-transition notes go (a ticket comment).
2. **Schedule it** with `CronCreate`, recurring, on an off-minute pair (e.g. `13,43 * * * *`). Put the
   whole checklist in the prompt; the tick has no other memory. The scheduler offsets each job, so
   report the next-run time the `CronCreate` result gives and the interval from there, never the
   expression's minutes. Tell the user recurring jobs expire after 7 days.
3. **Arm an end-waiter per detached chain** besides the tick: a background `until ! kill -0 <pid>; do
   sleep 60; done`, so the end is seen within a minute. Wait on the pid, never `pgrep -f <name>`: the
   waiter's own command line matches the name and it never exits.

## Each tick

Read only counts, last lines and mtimes; never dump a log into context.

1. **Jobs.** Per log: last progress line, `grep -c` of failure markers, mtime. A log ending in its
   exit line (e.g. `BUILD_EXIT=0`) with no `.done` marker is a stall: downstream waits forever.
2. **Processes.** `ps -eo pid,etime,args | grep -E '[o]rchestrate'` (the bracket keeps grep from
   matching itself), or `kill -0 <pid>` each known pid. Trust this over any agent's account.
3. **Space.** `df` every capture destination; a full RAM-backed `/tmp` truncates evidence and squeezes
   the host.
4. **Invariants.** Each by its own command, e.g. `systemctl --user is-active <timer>` printing
   `inactive` or `failed`.

## Acting on what you find

- **Missing marker:** confirm from the exit line that the job finished, `touch` the marker, check the
  downstream chain moves. Tell the script's owner to write markers from an `EXIT` trap inside each
  orchestrator, not an outer wrapper.
- **Disk filling:** move *finished* evidence to real disk and leave symlinks so paths resolve; never
  move a directory still being written. Every capture loop checks free space before each batch and
  aborts cleanly below a floor.
- **Results that may have lost data:** analysis over captured data reports frames found against
  expected and marks a short batch VOID; a lost burst never reads as "0 found". Re-check earlier
  results once that holds.
- **Agent claims a chain is still running:** check `ps`; correct the agent so it does not act on a
  stale report.
- **Environment problem** (root-owned files, EACCES, odd signals): one diagnostic, report, stop. No
  workarounds.

## Reporting

- One progress note per tick: what is running, any stall found and the action taken; a quiet tick
  says so in a line.
- A ticket comment only on a stage transition, never per tick.
- Never ask the user what they saw on a device. A volunteered sighting is a lead: note the time and
  the board state from the logs, then design a measurement that captures it.
