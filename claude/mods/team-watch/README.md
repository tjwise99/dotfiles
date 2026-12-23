# team-watch

A Claude Code mod (hooks module) for agent-team sessions with in-process teammates. It works around
harness behaviour that makes a lead either deaf to its team or flooded by it.

| Harness behaviour | What the mod does |
|---|---|
| A SendMessage from the lead or another teammate to a busy teammate is held until the teammate's turn ends (anthropics/claude-code issue #99111 mid-turn delivery) | Adds the message to the teammate's next tool result as context; drops the harness's later duplicate |
| Every teammate turn end sends the lead an idle notification, which wakes it and stays in its context | Swallows idle notifications before they are queued |
| A background command finishing while its teammate is idle never starts the teammate's turn | Nudges the teammate 30 s after the completion notice if it has not run |
| A teammate that stops, fails or is killed without reporting is never surfaced | When nothing in the team is moving, sends the lead one line naming every teammate that stopped without telling anyone, and recommends setting a watchdog (run-watchdog skill) |
| A long wait gives the lead no signal | After 10 min with no team activity, sends the lead one line naming what is outstanding and recommends setting a watchdog (run-watchdog skill) |
| A teammate's context and age grow with no limit the lead can see | Suggests recycling a teammate (replace it with a fresh one, then close the old) once its context reaches 250k or its life reaches 120 min; once per teammate life |
| An idle teammate stays open until someone closes it, and a stray message makes it reread its whole context | Closes a teammate idle and not moving for 30 min with TaskStop and tells the lead in one line, instead of recycling it. A teammate it is refused permission to close is suggested for closing, once per idle spell |

Closing and suggestions happen only while the lead's own turn is not running, and every candidate of
one tick goes in one line. Context is the prompt size of the teammate's latest model call; its life
starts at its first turn under its agent id, so a respawn starts a new one. team-watch closes an idle
teammate itself; recycling stays a suggestion, and the lead decides it. A closed teammate keeps its
transcript, and a message to its name starts it again.

"Moving" means a teammate mid-turn, a teammate waiting on its own background command, a completion
notice not yet picked up, or a message sent to a teammate that has not started its turn. A teammate
waiting on a peer therefore never reads as quiet. A turn that ended with a message to anyone (lead or
peer), or with approval of a `shutdown_request`, is not silent.

Swallowing idle notifications also drops a teammate's final reply text, which reached the lead only
inside them. The mod adds one line to every teammate's system prompt saying that anything the lead
must see goes through SendMessage.

## Where it loads

`CLAUDE_CODE_PLUGIN_DIRS` in `claude/settings.json` names this folder. Remove the entry to disable
it; sessions already running keep their copy until restarted.

## Logs

One file per session at `~/.claude/team-watch/<session start>.log`, outside the repo. The log holds
message excerpts, so it must never move under `~/dotfiles`.

## Testing

`TEAM_WATCH_WAKE_MS` and `TEAM_WATCH_STALL_MS` override the 30 s nudge and the 10 min stall
threshold, so a live test of every path takes minutes. `TEAM_WATCH_RECYCLE_K`, `TEAM_WATCH_RECYCLE_MS`
and `TEAM_WATCH_CLOSE_MS` lower the 250k, 120 min and 30 min thresholds. Each of those three defaults
is also its ceiling: a larger value is clamped and logged, so no setting can mute a suggestion. Load a
copy for one session only with `claude --plugin-dir <folder>`.

## Known gaps

- A teammate's `shutdown_approved` reply and the harness's `teammate_terminated` notice are not
  swallowed: the session logs show no `session.receive` entry for them (idle notifications have
  one), and the lead still reads them. The delivery route of the two notices is not yet identified.
- Approval of a `shutdown_request` is recognised from the teammate's own `SendMessage`
  `shutdown_response` call at `tool.call`. That path is not yet seen live: it was exercised only by
  the test kit's synthetic call. An approval whose delivery fails still counts as spoken.
- State is in memory: if the hooks module reloads mid-session, held messages and tracked background
  commands are forgotten, and each teammate's age restarts from its next turn.
- A teammate's context is known only after its first model call under team-watch.
- If the harness ever delivers a held message mid-turn on its own, the teammate sees it twice.
- Timing windows of one `$.agent.list()` call can misread a just-spawned teammate.
- `turn.start` drops a held message when the turn's text contains it as a substring. A short
  message that appears in the turn text by chance is dropped from the hold, so the harness delivers
  it once the turn ends instead. A message the harness re-wraps or escapes misses the match and is
  delivered twice.
