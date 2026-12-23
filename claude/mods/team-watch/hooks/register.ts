import type { Register, EngineInterface, AgentInfo } from 'claude-code'

const TICK_MS = 5_000
const BUSY = new Set(['pending', 'running', 'waiting'])
const IDLE_PREFIX = '{"type":"idle_notification"'
const LEAD_NAME = 'team-lead'
const LEAD = new Set([LEAD_NAME, 'main'])

type Bg = { agentId: string; command: string; startedAt: number }
type Parked = { since: number; task: string; outputFile: string }
type Notice = { kind: 'quiet' | 'stall'; text: string; silent: string[]; at: number }
type Timer = ReturnType<EngineInterface['clock']['every']>

let wakeAfterMs = 30_000
let stallAfterMs = 10 * 60_000

// Each default is also a ceiling: an override may lower it, never raise it, so no setting mutes a suggestion.
const RECYCLE_K = 250
const RECYCLE_AGE_MS = 120 * 60_000
const CLOSE_IDLE_MS = 30 * 60_000
let recycleK = RECYCLE_K
let recycleAgeMs = RECYCLE_AGE_MS
let closeAfterMs = CLOSE_IDLE_MS
// One record per teammate life, from its first turn under its agent id: a respawn is a new id.
type Mate = { bornAt: number; context: number; idleSince?: number; recycleSent: boolean; closeSent: boolean }
const mates = new Map<string, Mate>()

type Held = { from: string; text: string }
const heldForMidTurn = new Map<string, Held[]>()
const injected = new Map<string, Held[]>()
const inTransit = new Set<string>()
const bgRunning = new Map<string, Bg>()
const parked = new Map<string, Parked>()
// True only while session.receive swallows idle notices, which carry a teammate's final reply.
const TEAMMATE_RULE = 'Your final reply text at the end of a turn is not delivered to anyone. Anything the team lead must see (a question, a request for a ruling, a result, a blocker) must be sent with SendMessage to team-lead.'

const spokeThisTurn = new Set<string>()
const silentStoppers = new Map<string, { name: string; at: number }>()
let ticker: Timer | undefined
let lastActivity = 0
let quietSent = true
let stallSent = false
let mainRunning = false
let deferred: Notice | undefined

const lines: string[] = []
let logPath: string | undefined
let flushing = Promise.resolve()
function log($: EngineInterface, ...parts: unknown[]) {
  const text = parts.map(p => (typeof p === 'string' ? p : JSON.stringify(p))).join(' ')
  lines.push(`${new Date().toISOString()} ${text.replace(/\s+/g, ' ').slice(0, 300)}`)
  if (lines.length > 2000) lines.splice(0, lines.length - 2000)
  const path = logPath
  if (path) flushing = flushing.then(() => $.fs.write(path, lines.join('\n') + '\n')).catch(() => {})
}

async function teammates($: EngineInterface): Promise<AgentInfo[] | undefined> {
  try {
    return (await $.agent.list()).filter(a => a.teammateId !== undefined)
  } catch {
    return undefined
  }
}

async function isTeammate($: EngineInterface, id: string | undefined) {
  return id !== undefined && (await teammates($) ?? []).some(a => a.id === id)
}

function senderName(team: AgentInfo[], agentId: string | undefined) {
  return agentId === undefined ? LEAD_NAME : (team.find(a => a.id === agentId)?.name ?? agentId)
}

function markBusy(now: number) {
  lastActivity = now
  quietSent = false
  stallSent = false
}

function stillTrue(n: Notice) {
  return n.kind === 'quiet' ? quietSent : stallSent
}

async function notifyLead($: EngineInterface, n: Notice) {
  if (mainRunning) {
    deferred = n
    log($, 'DEFER', n.kind)
    return
  }
  log($, 'NOTIFY', n.text)
  const r = await $.prompt.submit({ text: n.text })
  if (r.drop !== undefined) return log($, 'NOTIFY-DROPPED', r.drop)
  for (const id of n.silent) {
    if ((silentStoppers.get(id)?.at ?? Infinity) <= n.at) silentStoppers.delete(id)
  }
}

function taskDone($: EngineInterface, text: string, now: number) {
  for (const [, task = ''] of text.matchAll(/<task-id>(\w+)<\/task-id>/g)) {
    const bg = bgRunning.get(task)
    if (bg === undefined) continue
    bgRunning.delete(task)
    lastActivity = now
    const outputFile = /<output-file>([^<]+)<\/output-file>/.exec(text)?.[1] ?? 'its output file'
    parked.set(bg.agentId, { since: now, task, outputFile })
    log($, 'BG-DONE', bg.agentId, task)
  }
}

const isLive = (a: AgentInfo) => a.status !== 'completed' && a.status !== 'failed' && a.status !== 'killed'

// Waiting on its own background command, a completion notice not yet picked up, or a message in flight.
const moving = (id: string) => parked.has(id) || inTransit.has(id) || [...bgRunning.values()].some(b => b.agentId === id)

function prune(team: AgentInfo[]) {
  const live = new Set(team.filter(isLive).map(a => a.id))
  for (const id of [...parked.keys(), ...inTransit]) {
    if (live.has(id)) continue
    parked.delete(id)
    inTransit.delete(id)
  }
  for (const id of mates.keys()) if (!live.has(id)) mates.delete(id)
  for (const [task, bg] of bgRunning) if (!live.has(bg.agentId)) bgRunning.delete(task)
}

const inTurn = new Map<string, string>()
function noteDeaths($: EngineInterface, team: AgentInfo[], now: number) {
  for (const [id, name] of inTurn) {
    const status = team.find(a => a.id === id)?.status
    if (status !== undefined && status !== 'failed' && status !== 'killed') continue
    inTurn.delete(id)
    if (spokeThisTurn.delete(id)) continue
    silentStoppers.set(id, { name, at: now })
    log($, 'DIED-MIDTURN', name, status ?? 'gone')
  }
}

let ticks = 0
async function tick($: EngineInterface) {
  const now = await $.clock.now()
  const team = await teammates($)
  if (team === undefined) return
  noteDeaths($, team, now)
  prune(team)
  const name = (id: string) => team.find(a => a.id === id)?.name ?? id
  if (++ticks % 6 === 0) log($, 'TICK', { team: team.map(a => `${a.name}:${a.status}`), bg: [...bgRunning.keys()], parked: [...parked.keys()], inTransit: [...inTransit], silent: [...silentStoppers.values()].map(s => s.name) })

  let woke = false
  for (const [agentId, p] of parked) {
    const status = team.find(a => a.id === agentId)?.status
    if (status !== 'idle' && status !== 'waiting') continue
    if (now - p.since < wakeAfterMs) continue
    parked.delete(agentId)
    inTransit.add(agentId)
    woke = true
    const sent = await $.session.send({ to: { agentId }, text: `team-watch: your background command ${p.task} finished; its output is in ${p.outputFile}. Continue your work.` })
    if (!sent.isDelivered) inTransit.delete(agentId)
    log($, 'WAKE', agentId, p.task, status, sent)
  }
  if (woke || (team.length === 0 && silentStoppers.size === 0)) return

  const busy = team.filter(a => BUSY.has(a.status))
  const quiet = busy.length === 0 && !team.some(a => moving(a.id))

  if (quiet && !quietSent) {
    quietSent = true
    const silent = [...silentStoppers.keys()]
    const label = (id: string) => {
      const status = team.find(a => a.id === id)?.status ?? 'ended'
      const n = silentStoppers.get(id)?.name ?? id
      return status === 'idle' ? n : `${n} (${status})`
    }
    log($, 'QUIET', { silent: silent.map(label) })
    if (silent.length) return notifyLead($, { kind: 'quiet', silent, at: now, text: `team-watch: team quiet (no teammate working, no background command running, no message in flight). Stopped without telling anyone: ${silent.map(label).join(', ')}; recommend setting a watchdog (run-watchdog skill)` })
  }

  if (!quiet && !stallSent && now - lastActivity > stallAfterMs) {
    stallSent = true
    const bgOwners = new Set([...bgRunning.values()].map(b => b.agentId))
    const waits = [
      ...[...bgRunning.entries()].map(([id, b]) => `${name(b.agentId)} on \`${b.command.slice(0, 60)}\` (${id}, ${Math.round((now - b.startedAt) / 60_000)}m)`),
      ...busy.filter(a => !bgOwners.has(a.id)).map(a => `${a.name} (${a.status})`),
      ...[...parked.keys()].map(id => `${name(id)} has an unread completion notice`),
      ...[...inTransit].map(id => `undelivered message to ${name(id)}`),
    ]
    log($, 'STALL', waits)
    return notifyLead($, { kind: 'stall', silent: [], at: now, text: `team-watch: no team activity for ${Math.round(stallAfterMs / 60_000)}m. Waiting: ${waits.join('; ') || 'nothing tracked'}; recommend setting a watchdog (run-watchdog skill)` })
  }

  await closeOrSuggest($, team, now)
}

// Close a teammate idle too long; suggest recycling one too full or too old.
async function closeOrSuggest($: EngineInterface, team: AgentInfo[], now: number) {
  if (mainRunning) return
  const minutes = (ms: number) => Math.floor(ms / 60_000)
  const close: { mate: Mate; id: string; label: string }[] = []
  const recycle: [Mate, string][] = []
  for (const a of team.filter(isLive)) {
    const mate = mates.get(a.id)
    if (mate === undefined) continue
    const name = a.name ?? a.id
    const idle = a.status === 'idle' && mate.idleSince !== undefined && !moving(a.id) ? now - mate.idleSince : 0
    if (idle >= closeAfterMs) {
      if (!mate.closeSent) close.push({ mate, id: a.id, label: `${name} (idle ${minutes(idle)} min)` })
      continue
    }
    const why = [
      ...(mate.context >= recycleK * 1000 ? [`context ${Math.floor(mate.context / 1000)}k, at or over ${recycleK}k`] : []),
      ...(now - mate.bornAt >= recycleAgeMs ? [`${minutes(now - mate.bornAt)} min old, at or over ${recycleAgeMs / 60_000} min`] : []),
    ]
    if (why.length && !mate.recycleSent) recycle.push([mate, `${name} (${why.join('; ')})`])
  }
  if (!recycle.length && !close.length) return
  const closed: string[] = []
  const refused: Mate[] = []
  const refusedLabels: string[] = []
  for (const { mate, id, label } of close) {
    // Each stop is awaited, so the teammate or the lead may have started a turn since the roster was read.
    const idleNow = (await teammates($))?.some(a => a.id === id && a.status === 'idle') ?? false
    if (mainRunning || !idleNow || moving(id)) continue
    const failure = await $.tool.call({ tool: 'TaskStop', task_id: id }).then(r => r.deny, (e: unknown) => String(e))
    if (failure === undefined) {
      mate.closeSent = true
      closed.push(label)
      log($, 'CLOSE', id)
    } else {
      refused.push(mate)
      refusedLabels.push(label)
      log($, 'CLOSE-REFUSED', id, failure)
    }
  }
  if (!recycle.length && !closed.length && !refused.length) return
  const text = [
    ...(recycle.length ? [`Suggest recycling ${recycle.map(r => r[1]).join(', ')}: not now and never mid-task; at its next convenient break point, when it finishes its current step and reports or goes idle, replace each with a fresh teammate, then close the old one with TaskStop(<name>), never by messaging it.`] : []),
    ...(closed.length ? [`Closed ${closed.join(', ')}.`] : []),
    ...(refusedLabels.length ? [`Suggest closing ${refusedLabels.join(', ')}: close each with TaskStop(<name>), never by messaging it.`] : []),
  ].join(' ')
  log($, 'SUGGEST', text)
  const r = await $.prompt.submit({ text: `team-watch: ${text}` })
  if (r.drop !== undefined) return log($, 'SUGGEST-DROPPED', r.drop)
  for (const [mate] of recycle) mate.recycleSent = true
  for (const mate of refused) mate.closeSent = true
}

function lowerOnly($: EngineInterface, name: string, raw: string | undefined, ceiling: number) {
  const value = Number(raw)
  if (!(value > 0)) return ceiling
  if (value > ceiling) log($, 'CLAMP', name, value, ceiling)
  return Math.min(value, ceiling)
}

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    wakeAfterMs = Number(await $.env.get('TEAM_WATCH_WAKE_MS')) || wakeAfterMs
    stallAfterMs = Number(await $.env.get('TEAM_WATCH_STALL_MS')) || stallAfterMs
    recycleK = lowerOnly($, 'TEAM_WATCH_RECYCLE_K', await $.env.get('TEAM_WATCH_RECYCLE_K'), RECYCLE_K)
    recycleAgeMs = lowerOnly($, 'TEAM_WATCH_RECYCLE_MS', await $.env.get('TEAM_WATCH_RECYCLE_MS'), RECYCLE_AGE_MS)
    closeAfterMs = lowerOnly($, 'TEAM_WATCH_CLOSE_MS', await $.env.get('TEAM_WATCH_CLOSE_MS'), CLOSE_IDLE_MS)
    logPath ??= `${(await $.env.get('HOME')) ?? '/tmp'}/.claude/team-watch/${new Date().toISOString().replace(/[:.]/g, '-')}.log`
    lastActivity = await $.clock.now()
    ticker?.cancel()
    ticker = $.clock.every(TICK_MS, () => void tick($).catch(err => log($, 'TICK-ERR', String(err))))
    log($, 'START', { wakeAfterMs, stallAfterMs, recycleK, recycleAgeMs, closeAfterMs })
    return next(e)
  })

  on('turn.start', async ($, e, next) => {
    const id = e.agentId
    if (id === undefined) mainRunning = true
    const me = (await teammates($))?.find(a => a.id === id)
    if (me) {
      const agentId = me.id
      inTurn.set(agentId, me.name ?? agentId)
      log($, 'TURN-START', agentId)
      inTransit.delete(agentId)
      parked.delete(agentId)
      injected.delete(agentId)
      spokeThisTurn.delete(agentId)
      const now = await $.clock.now()
      const mate = mates.get(agentId) ?? { bornAt: now, context: 0, recycleSent: false, closeSent: false }
      mates.set(agentId, { ...mate, idleSince: undefined, closeSent: false })
      const held = (heldForMidTurn.get(agentId) ?? []).filter(h => !e.text.includes(h.text))
      if (held.length) heldForMidTurn.set(agentId, held)
      else heldForMidTurn.delete(agentId)
      markBusy(now)
    }
    return next(e)
  })

  on('turn.complete', async ($, e, next) => {
    const id = e.agentId
    if (id === undefined) {
      mainRunning = false
      const n = deferred
      deferred = undefined
      if (n && stillTrue(n)) void notifyLead($, n)
      else if (n) log($, 'DROP-STALE', n.kind)
    } else {
      const me = (await teammates($))?.find(a => a.id === id)
      if (me) {
        const now = await $.clock.now()
        inTurn.delete(id)
        if (!spokeThisTurn.delete(id)) silentStoppers.set(id, { name: me.name ?? id, at: now })
        lastActivity = now
        const mate = mates.get(id)
        if (mate) mate.idleSince = now
      }
    }
    return next(e)
  })

  on('turn.step', async function* ($, e, next) {
    const r = yield* next(e)
    const mate = e.agentId === undefined ? undefined : mates.get(e.agentId)
    const u = r.usage
    if (mate && u) mate.context = u.input_tokens + u.cache_read_input_tokens + u.cache_creation_input_tokens
    return r
  })

  on('prompt.compose', async ($, e, next) => {
    const r = await next(e)
    if (!e.traits.includes('teammate')) return r
    log($, 'COMPOSE-TEAMMATE', r.sections.length)
    return { sections: [...r.sections, { id: 'team-watch:reporting', text: TEAMMATE_RULE, scope: 'session' as const }] }
  })

  on('session.send', async ($, e, next) => {
    const team = (await teammates($)) ?? []
    const target = team.find(a => a.name === e.to || a.id === e.to)
    const from = senderName(team, e.agentId)
    if (target) inTransit.add(target.id)
    const sent = await next(e)
    log($, 'SEND', { from: e.agentId ?? 'main', to: e.to, delivered: sent.isDelivered, text: e.text.slice(0, 60) })
    if (!sent.isDelivered) {
      if (target) inTransit.delete(target.id)
      return sent
    }
    if (e.agentId !== undefined && (target !== undefined || LEAD.has(e.to))) {
      spokeThisTurn.add(e.agentId)
      silentStoppers.delete(e.agentId)
    }
    if (target === undefined) return sent
    markBusy(await $.clock.now())
    if (e.agentId !== target.id && (target.status === 'running' || target.status === 'pending')) {
      heldForMidTurn.set(target.id, [...(heldForMidTurn.get(target.id) ?? []), { from, text: e.text }])
      log($, 'HELD-FOR-MIDTURN', target.id)
    }
    return sent
  })

  on('tool.call', async ($, e, next) => {
    const r = await next(e)
    if (r.deny !== undefined || !(await isTeammate($, e.agentId))) return r
    const agentId = e.agentId as string
    const now = await $.clock.now()
    lastActivity = now
    if (e.tool === 'SendMessage' && typeof e.message === 'object' && e.message.type === 'shutdown_response' && e.message.approve) {
      spokeThisTurn.add(agentId)
      silentStoppers.delete(agentId)
      log($, 'SHUTDOWN-APPROVED', agentId)
    }
    parked.delete(agentId)
    const res: { backgroundTaskId?: unknown } = r.result ?? {}
    if (e.tool === 'Bash' && typeof res.backgroundTaskId === 'string') {
      bgRunning.set(res.backgroundTaskId, { agentId, command: e.command, startedAt: now })
      log($, 'BG-START', agentId, res.backgroundTaskId)
    }
    const held = heldForMidTurn.get(agentId)
    if (!held?.length) return r
    heldForMidTurn.delete(agentId)
    inTransit.delete(agentId)
    injected.set(agentId, [...(injected.get(agentId) ?? []), ...held])
    log($, 'INJECT', agentId, e.tool)
    const note = held.map(h => `Message from ${h.from}, delivered mid-turn (if it arrives again after your turn, it is a duplicate):\n${h.text}`)
    return { ...r, context: [...(r.context ?? []), ...note] }
  })

  on('session.receive', async ($, e, next) => {
    log($, 'RECV', { to: e.agentId ?? 'main', origin: e.origin.kind, text: e.text.slice(0, 100) })

    if (e.agentId === undefined) {
      if (e.text.trimStart().startsWith(IDLE_PREFIX)) return { consumed: 'team-watch: idle notice suppressed' }
      return next(e)
    }

    const sent = injected.get(e.agentId) ?? []
    const origin = e.origin
    const stamped = 'teammate' in origin ? origin.teammate : undefined
    const dup = origin.kind === 'coordinator' || origin.kind === 'peer'
      ? sent.find(h => e.text.trim() === h.text.trim() && (stamped === undefined || stamped === h.from))
      : undefined
    if (dup !== undefined) {
      injected.set(e.agentId, sent.filter(h => h !== dup))
      inTransit.delete(e.agentId)
      log($, 'CONSUME-DUP', e.agentId)
      return { consumed: 'team-watch: already delivered mid-turn' }
    }

    taskDone($, e.text, await $.clock.now())
    return next(e)
  })

  on('session.append', { door: 'queue' }, async ($, e, next) => {
    const text = e.message.content.map(b => ('text' in b && typeof b.text === 'string' ? b.text : '')).join('\n')
    if (text.includes('<task-id>')) taskDone($, text, await $.clock.now())
    return next(e)
  })
}
