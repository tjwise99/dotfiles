import { expect, mock, test } from 'claude-code/testing'

type Status = 'idle' | 'running' | 'pending' | 'completed'
type Row = { id: string; name: string; status: Status }

const agent = ({ id, name, status }: Row) => ({
  id, name, status, teammateId: `${name}@t`, description: name, type: 'teammate',
})

function stub(on: Parameters<Parameters<typeof test>[1]>[1], rows: Row[]) {
  on('agent.list', () => ({ value: rows.map(agent) }) as never)
  mock.clock(on)
  on('env.get', () => ({ value: undefined }) as never)
  on('session.start', (_, e) => ({ cwd: e.cwd }))
  on('session.send', () => ({ isDelivered: true }))
  on('tool.call', () => ({ result: {} }))
}

const send = ($: Parameters<Parameters<typeof test>[1]>[0], to: string, text: string, agentId?: string) =>
  $.session.send({ to, text, origin: { kind: 'model' }, agentId })

const next = async ($: Parameters<Parameters<typeof test>[1]>[0], agentId: string) =>
  (await $.tool.call({ tool: 'Bash', command: 'ls', agentId })).context ?? []

test('a peer message to a running teammate is injected into its next tool call, naming the sender', async ($, on) => {
  stub(on, [
    { id: 'a-impl', name: 'impl', status: 'running' },
    { id: 'a-arch', name: 'arch', status: 'running' },
  ])
  await $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })
  await send($, 'impl', 'stop now', 'a-arch')
  const ctx = await next($, 'a-impl')
  expect(ctx).toEqual(['Message from arch, delivered mid-turn (if it arrives again after your turn, it is a duplicate):\nstop now'])
  expect(await next($, 'a-impl')).toEqual([])
})

test('a lead message to a running teammate is injected, naming team-lead', async ($, on) => {
  stub(on, [{ id: 'b-impl', name: 'impl', status: 'pending' }])
  await $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })
  await send($, 'impl', 'wrap up')
  expect(await next($, 'b-impl')).toEqual(['Message from team-lead, delivered mid-turn (if it arrives again after your turn, it is a duplicate):\nwrap up'])
})

test('a sender missing from the roster is named by its id', async ($, on) => {
  stub(on, [{ id: 'c-impl', name: 'impl', status: 'running' }])
  await $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })
  await send($, 'impl', 'hello', 'ghost-id')
  expect(await next($, 'c-impl')).toEqual(['Message from ghost-id, delivered mid-turn (if it arrives again after your turn, it is a duplicate):\nhello'])
})

test('a message to an idle teammate is not held', async ($, on) => {
  stub(on, [
    { id: 'd-impl', name: 'impl', status: 'idle' },
    { id: 'd-arch', name: 'arch', status: 'running' },
  ])
  await $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })
  await send($, 'impl', 'from peer', 'd-arch')
  await send($, 'impl', 'from lead')
  expect(await next($, 'd-impl')).toEqual([])
})

test('a teammate messaging itself is not held', async ($, on) => {
  stub(on, [{ id: 'e-impl', name: 'impl', status: 'running' }])
  await $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })
  await send($, 'impl', 'note to self', 'e-impl')
  expect(await next($, 'e-impl')).toEqual([])
})

test('the later duplicate of an injected peer message is consumed, once', async ($, on) => {
  stub(on, [
    { id: 'f-impl', name: 'impl', status: 'running' },
    { id: 'f-arch', name: 'arch', status: 'running' },
  ])
  on('session.receive', (_, e) => ({ text: e.text }))
  await $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })
  await send($, 'impl', 'stop now', 'f-arch')
  await next($, 'f-impl')
  const dup = await $.session.receive({ origin: { kind: 'peer' }, text: 'stop now', agentId: 'f-impl' })
  expect(dup.consumed).toBeDefined()
  const again = await $.session.receive({ origin: { kind: 'peer' }, text: 'stop now', agentId: 'f-impl' })
  expect(again.consumed).toBeUndefined()
})

test('the later duplicate of an injected lead message is consumed', async ($, on) => {
  stub(on, [{ id: 'g-impl', name: 'impl', status: 'running' }])
  on('session.receive', (_, e) => ({ text: e.text }))
  await $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })
  await send($, 'impl', 'wrap up')
  await next($, 'g-impl')
  const dup = await $.session.receive({ origin: { kind: 'coordinator' }, text: 'wrap up', agentId: 'g-impl' })
  expect(dup.consumed).toBeDefined()
})

test('a held text already in the turn text is dropped at turn.start', async ($, on) => {
  stub(on, [
    { id: 'h-impl', name: 'impl', status: 'running' },
    { id: 'h-arch', name: 'arch', status: 'running' },
  ])
  on('turn.start', () => ({ turnId: 't' }))
  await $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })
  await send($, 'impl', 'stop now', 'h-arch')
  await $.turn.start({ text: 'envelope: stop now', turnId: 't', agentId: 'h-impl' })
  expect(await next($, 'h-impl')).toEqual([])
})

test('a held text the turn text does not contain survives turn.start and is injected', async ($, on) => {
  stub(on, [
    { id: 'i-impl', name: 'impl', status: 'running' },
    { id: 'i-arch', name: 'arch', status: 'running' },
  ])
  on('turn.start', () => ({ turnId: 't' }))
  await $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })
  await send($, 'impl', 'stop now', 'i-arch')
  await $.turn.start({ text: 'something else entirely', turnId: 't', agentId: 'i-impl' })
  expect(await next($, 'i-impl')).toEqual(['Message from arch, delivered mid-turn (if it arrives again after your turn, it is a duplicate):\nstop now'])
})

test('a peer message with other text, or for another agent, is not consumed', async ($, on) => {
  stub(on, [
    { id: 'j-impl', name: 'impl', status: 'running' },
    { id: 'j-arch', name: 'arch', status: 'running' },
    { id: 'j-other', name: 'other', status: 'running' },
  ])
  on('session.receive', (_, e) => ({ text: e.text }))
  await $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })
  await send($, 'impl', 'stop now', 'j-arch')
  await next($, 'j-impl')
  expect((await $.session.receive({ origin: { kind: 'peer' }, text: 'stop later', agentId: 'j-impl' })).consumed).toBeUndefined()
  expect((await $.session.receive({ origin: { kind: 'peer' }, text: 'stop now', agentId: 'j-other' })).consumed).toBeUndefined()
  expect((await $.session.receive({ origin: { kind: 'peer' }, text: 'stop now', agentId: 'j-impl' })).consumed).toBeDefined()
})

test('the same text from a different sender is not consumed as the duplicate', async ($, on) => {
  stub(on, [
    { id: 'k-impl', name: 'impl', status: 'running' },
    { id: 'k-arch', name: 'arch', status: 'running' },
  ])
  on('session.receive', (_, e) => ({ text: e.text }))
  await $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })
  await send($, 'impl', 'ok', 'k-arch')
  await next($, 'k-impl')
  const from = (teammate: string) => ({ kind: 'peer' as const, teammate, isVerified: true })
  expect((await $.session.receive({ origin: from('someone'), text: 'ok', agentId: 'k-impl' })).consumed).toBeUndefined()
  expect((await $.session.receive({ origin: from('arch'), text: 'ok', agentId: 'k-impl' })).consumed).toBeDefined()
})

test('a lead duplicate stamped team-lead is consumed', async ($, on) => {
  stub(on, [{ id: 'l-impl', name: 'impl', status: 'running' }])
  on('session.receive', (_, e) => ({ text: e.text }))
  await $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })
  await send($, 'impl', 'wrap up')
  await next($, 'l-impl')
  const origin = { kind: 'coordinator' as const, teammate: 'team-lead', isVerified: true }
  expect((await $.session.receive({ origin, text: 'wrap up', agentId: 'l-impl' })).consumed).toBeDefined()
})

type T = Parameters<Parameters<typeof test>[1]>[0]
type On = Parameters<Parameters<typeof test>[1]>[1]
const MIN = 60_000

type Stop = (id: string) => 'ok' | 'deny' | 'throw'

function team(on: On, rows: Row[], env: Record<string, string> = {}, bg = false, stop: Stop = () => 'ok', dropNotices = false) {
  on('agent.list', () => ({ value: rows.map(agent) }) as never)
  const clock = mock.clock(on)
  on('env.get', (_, e) => ({ value: env[(e as { name: string }).name] }) as never)
  on('session.start', (_, e) => ({ cwd: e.cwd }))
  on('session.send', () => ({ isDelivered: true }))
  const stops: string[] = []
  on('tool.call', (_, e) => {
    if (e.tool !== 'TaskStop') return { result: bg ? { backgroundTaskId: 'bg1' } : {} }
    const verdict = stop(String(e.task_id))
    if (verdict === 'deny') return { deny: 'not allowed' }
    if (verdict === 'throw') throw new Error('no such task')
    stops.push(String(e.task_id))
    return { result: {} }
  })
  on('turn.start', () => ({ turnId: 't' }))
  on('turn.complete', (_, e) => ({ text: e.answer }))
  on('session.receive', (_, e) => ({ text: e.text }))
  const notices: string[] = []
  on('prompt.submit', (_, e) => { notices.push(e.text); return dropNotices ? { drop: 'busy' } : { text: e.text } })
  const prompts = new Map<string, number>()
  on('turn.step', async function* (_, e) {
    const prompt = prompts.get(e.agentId ?? '') ?? 0
    return { turnId: e.turnId, index: e.index, answer: '', toolUses: [], stopReason: 'end_turn' as const,
      usage: { input_tokens: 1_000, cache_read_input_tokens: prompt - 1_500, cache_creation_input_tokens: 500, output_tokens: 9_999, model: 'm' } }
  })
  const step = async ($: T, agentId: string, prompt: number) => {
    prompts.set(agentId, prompt)
    const s = $.turn.step({ turnId: 't', index: 0, model: 'm', messageCount: 1, agentId })
    for await (const _ of s);
    await s.result
  }
  return { clock, step, stops, leadNotices: () => notices.filter(n => n.includes('Suggest') || n.includes('Closed')),
    stalls: () => notices.filter(n => n.includes('no team activity')) }
}

const start = ($: T) => $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })
const complete = ($: T, agentId?: string) =>
  $.turn.complete({ answer: 'done', durationMs: 1, isAborted: false, turnId: 't', agentId, reason: 'answer' })
const turn = async ($: T, agentId?: string) => {
  await $.turn.start({ text: 'go', turnId: 't', agentId })
  await complete($, agentId)
}
test('a teammate whose context reaches 250k is suggested for recycling, once', async ($, on) => {
  const { clock, step, leadNotices } = team(on, [{ id: 'r1-impl', name: 'impl', status: 'running' }])
  await start($)
  await $.turn.start({ text: 'go', turnId: 't', agentId: 'r1-impl' })
  await step($, 'r1-impl', 250_000)
  await clock.advance(10_000)
  expect(leadNotices()).toEqual(['team-watch: Suggest recycling impl (context 250k, at or over 250k): not now and never mid-task; at its next convenient break point, when it finishes its current step and reports or goes idle, replace each with a fresh teammate, then close the old one with TaskStop(<name>), never by messaging it.'])
  await clock.advance(10_000)
  expect(leadNotices().length).toBe(1)
})

test('a teammate at 249k context is not suggested for recycling', async ($, on) => {
  const { clock, step, leadNotices } = team(on, [{ id: 'r2-impl', name: 'impl', status: 'running' }])
  await start($)
  await $.turn.start({ text: 'go', turnId: 't', agentId: 'r2-impl' })
  await step($, 'r2-impl', 249_999)
  await clock.advance(10_000)
  expect(leadNotices()).toEqual([])
})

test('a teammate 120 min into its life is suggested for recycling; at 119 min it is not', async ($, on) => {
  const { clock, leadNotices } = team(on, [{ id: 'r3-impl', name: 'impl', status: 'running' }])
  await start($)
  await $.turn.start({ text: 'go', turnId: 't', agentId: 'r3-impl' })
  await clock.advance(119 * MIN)
  expect(leadNotices()).toEqual([])
  await clock.advance(1 * MIN)
  expect(leadNotices()).toEqual(['team-watch: Suggest recycling impl (120 min old, at or over 120 min): not now and never mid-task; at its next convenient break point, when it finishes its current step and reports or goes idle, replace each with a fresh teammate, then close the old one with TaskStop(<name>), never by messaging it.'])
})

test('a teammate idle 30 min is closed and the lead is told, once per idle spell', async ($, on) => {
  const { clock, stops, leadNotices } = team(on, [{ id: 'c1-rev', name: 'rev', status: 'idle' }])
  await start($)
  await turn($, 'c1-rev')
  await clock.advance(29 * MIN)
  expect(leadNotices()).toEqual([])
  expect(stops).toEqual([])
  await clock.advance(1 * MIN)
  expect(stops).toEqual(['c1-rev'])
  expect(leadNotices()).toEqual(['team-watch: Closed rev (idle 30 min).'])
  await clock.advance(30 * MIN)
  expect(stops.length).toBe(1)
  expect(leadNotices().length).toBe(1)
  await turn($, 'c1-rev')
  await clock.advance(30 * MIN)
  expect(stops.length).toBe(2)
  expect(leadNotices().length).toBe(2)
})

test('an idle teammate waiting on its own background command is not closed', async ($, on) => {
  const { clock, stops, leadNotices } = team(on, [{ id: 'c2-impl', name: 'impl', status: 'idle' }], {}, true)
  await start($)
  await $.turn.start({ text: 'go', turnId: 't', agentId: 'c2-impl' })
  await $.tool.call({ tool: 'Bash', command: 'make', agentId: 'c2-impl' })
  await complete($, 'c2-impl')
  await clock.advance(31 * MIN)
  expect(stops).toEqual([])
  expect(leadNotices()).toEqual([])
})

test('closing and leadNotices wait while the lead is mid-turn and happen once it ends', async ($, on) => {
  const { clock, stops, leadNotices } = team(on, [{ id: 'c3-rev', name: 'rev', status: 'idle' }])
  await start($)
  await turn($, 'c3-rev')
  await $.turn.start({ text: 'lead works', turnId: 't' })
  await clock.advance(31 * MIN)
  expect(stops).toEqual([])
  expect(leadNotices()).toEqual([])
  await complete($)
  await clock.advance(10_000)
  expect(stops).toEqual(['c3-rev'])
  expect(leadNotices()).toEqual(['team-watch: Closed rev (idle 31 min).'])
})

test('one tick names every candidate in one notice', async ($, on) => {
  const { clock, step, stops, leadNotices } = team(on, [
    { id: 'c4-a', name: 'a', status: 'idle' },
    { id: 'c4-b', name: 'b', status: 'idle' },
  ])
  await start($)
  await turn($, 'c4-a')
  await turn($, 'c4-b')
  await clock.advance(30 * MIN - 5_000)
  await step($, 'c4-b', 300_000)
  await clock.advance(5_000)
  expect(stops).toEqual(['c4-a', 'c4-b'])
  expect(leadNotices()).toEqual(['team-watch: Closed a (idle 30 min), b (idle 30 min).'])
})

test('an override lowers the recycle thresholds', async ($, on) => {
  const { clock, step, leadNotices } = team(on, [
    { id: 'o1-ctx', name: 'ctx', status: 'running' },
    { id: 'o1-age', name: 'age', status: 'running' },
  ], { TEAM_WATCH_RECYCLE_K: '100', TEAM_WATCH_RECYCLE_MS: String(90_000) })
  await start($)
  await $.turn.start({ text: 'go', turnId: 't', agentId: 'o1-age' })
  await $.turn.start({ text: 'go', turnId: 't', agentId: 'o1-ctx' })
  await step($, 'o1-ctx', 100_000)
  await clock.advance(5_000)
  expect(leadNotices()).toEqual(['team-watch: Suggest recycling ctx (context 100k, at or over 100k): not now and never mid-task; at its next convenient break point, when it finishes its current step and reports or goes idle, replace each with a fresh teammate, then close the old one with TaskStop(<name>), never by messaging it.'])
  await clock.advance(85_000)
  expect(leadNotices().slice(1)).toEqual(['team-watch: Suggest recycling age (1 min old, at or over 1.5 min): not now and never mid-task; at its next convenient break point, when it finishes its current step and reports or goes idle, replace each with a fresh teammate, then close the old one with TaskStop(<name>), never by messaging it.'])
})

test('an override lowers the close threshold', async ($, on) => {
  const { clock, leadNotices } = team(on, [{ id: 'o3-rev', name: 'rev', status: 'idle' }], { TEAM_WATCH_CLOSE_MS: String(2 * MIN) })
  await start($)
  await turn($, 'o3-rev')
  await clock.advance(2 * MIN)
  expect(leadNotices()).toEqual(['team-watch: Closed rev (idle 2 min).'])
})

test('an override cannot raise a threshold past its ceiling', async ($, on) => {
  const { clock, step, leadNotices } = team(on, [
    { id: 'o2-ctx', name: 'ctx', status: 'running' },
    { id: 'o2-age', name: 'age', status: 'running' },
    { id: 'o2-idle', name: 'idle', status: 'idle' },
  ], { TEAM_WATCH_CLOSE_MS: String(999 * MIN), TEAM_WATCH_RECYCLE_K: '999', TEAM_WATCH_RECYCLE_MS: String(999 * MIN) })
  await start($)
  await $.turn.start({ text: 'go', turnId: 't', agentId: 'o2-age' })
  await clock.advance(90 * MIN)
  await turn($, 'o2-idle')
  await $.turn.start({ text: 'go', turnId: 't', agentId: 'o2-ctx' })
  await step($, 'o2-ctx', 250_000)
  await clock.advance(5_000)
  expect(leadNotices()).toEqual(['team-watch: Suggest recycling ctx (context 250k, at or over 250k): not now and never mid-task; at its next convenient break point, when it finishes its current step and reports or goes idle, replace each with a fresh teammate, then close the old one with TaskStop(<name>), never by messaging it.'])
  await clock.advance(30 * MIN - 5_000)
  expect(leadNotices().slice(1)).toEqual([
    'team-watch: Suggest recycling age (120 min old, at or over 120 min): not now and never mid-task; at its next convenient break point, when it finishes its current step and reports or goes idle, replace each with a fresh teammate, then close the old one with TaskStop(<name>), never by messaging it. Closed idle (idle 30 min).',
  ])
})

test('a respawn under the same name starts a new life', async ($, on) => {
  const { clock, leadNotices } = team(on, [
    { id: 'n1-old', name: 'impl', status: 'completed' as Status },
    { id: 'n1-new', name: 'impl', status: 'running' },
  ])
  await start($)
  await $.turn.start({ text: 'go', turnId: 't', agentId: 'n1-old' })
  await clock.advance(119 * MIN)
  await $.turn.start({ text: 'go', turnId: 't', agentId: 'n1-new' })
  await clock.advance(119 * MIN)
  expect(leadNotices()).toEqual([])
})

test('a teammate whose background command just finished is not closed', async ($, on) => {
  const { clock, stops, leadNotices } = team(on, [{ id: 'c6-impl', name: 'impl', status: 'idle' }], {}, true)
  await start($)
  await $.turn.start({ text: 'go', turnId: 't', agentId: 'c6-impl' })
  await $.tool.call({ tool: 'Bash', command: 'make', agentId: 'c6-impl' })
  await complete($, 'c6-impl')
  await clock.advance(40 * MIN)
  await $.session.receive({ origin: { kind: 'task-notification' } as never, text: '<task-id>bg1</task-id><output-file>/out</output-file>', agentId: 'c6-impl' })
  await clock.advance(10 * MIN)
  expect(stops).toEqual([])
  expect(leadNotices()).toEqual([])
})

test('a message injected mid-turn is not reported as undelivered by the stall notice', async ($, on) => {
  const { clock, stalls } = team(on, [{ id: 's1-impl', name: 'impl', status: 'running' }])
  await start($)
  await send($, 'impl', 'new ruling')
  expect(await next($, 's1-impl')).toHaveLength(1)
  await clock.advance(11 * MIN)
  expect(stalls()).toHaveLength(1)
  expect(stalls()[0]).toContain('impl (running)')
  expect(stalls()[0]).not.toContain('undelivered message')
})

test('a message a running teammate has not yet been given is reported as undelivered by the stall notice', async ($, on) => {
  const { clock, stalls } = team(on, [{ id: 's2-impl', name: 'impl', status: 'running' }])
  await start($)
  await send($, 'impl', 'new ruling')
  await clock.advance(11 * MIN)
  expect(stalls()).toHaveLength(1)
  expect(stalls()[0]).toContain('undelivered message to impl')
})

test('a teammate the mod is not allowed to close is suggested for closing instead', async ($, on) => {
  const { clock, stops, leadNotices } = team(on, [{ id: 'c7-rev', name: 'rev', status: 'idle' }], {}, false, () => 'deny')
  await start($)
  await turn($, 'c7-rev')
  await clock.advance(30 * MIN)
  expect(stops).toEqual([])
  expect(leadNotices()).toEqual(['team-watch: Suggest closing rev (idle 30 min): close each with TaskStop(<name>), never by messaging it.'])
})

test('a teammate whose stop is rejected is suggested for closing instead', async ($, on) => {
  const { clock, stops, leadNotices } = team(on, [{ id: 'c8-rev', name: 'rev', status: 'idle' }], {}, false, () => 'throw')
  await start($)
  await turn($, 'c8-rev')
  await clock.advance(30 * MIN)
  expect(stops).toEqual([])
  expect(leadNotices()).toEqual(['team-watch: Suggest closing rev (idle 30 min): close each with TaskStop(<name>), never by messaging it.'])
})

test('one tick closes what it may and suggests closing what it may not, in one notice', async ($, on) => {
  const { clock, stops, leadNotices } = team(on, [
    { id: 'c9-a', name: 'a', status: 'idle' },
    { id: 'c9-b', name: 'b', status: 'idle' },
  ], {}, false, id => id === 'c9-b' ? 'deny' : 'ok')
  await start($)
  await turn($, 'c9-a')
  await turn($, 'c9-b')
  await clock.advance(30 * MIN)
  expect(stops).toEqual(['c9-a'])
  expect(leadNotices()).toEqual(['team-watch: Closed a (idle 30 min). Suggest closing b (idle 30 min): close each with TaskStop(<name>), never by messaging it.'])
})

test('a teammate that starts working while another is being closed is not closed', async ($, on) => {
  const rows: Row[] = [
    { id: 'c10-a', name: 'a', status: 'idle' },
    { id: 'c10-b', name: 'b', status: 'idle' },
  ]
  const { clock, stops, leadNotices } = team(on, rows, {}, false, () => { rows[1]!.status = 'running'; return 'ok' })
  await start($)
  await turn($, 'c10-a')
  await turn($, 'c10-b')
  await clock.advance(30 * MIN)
  expect(stops).toEqual(['c10-a'])
  expect(leadNotices()).toEqual(['team-watch: Closed a (idle 30 min).'])
})

test('a closed teammate is not closed again when its notice to the lead is dropped', async ($, on) => {
  const { clock, stops } = team(on, [{ id: 'c11-rev', name: 'rev', status: 'idle' }], {}, false, () => 'ok', true)
  await start($)
  await turn($, 'c11-rev')
  await clock.advance(31 * MIN)
  expect(stops).toEqual(['c11-rev'])
})
