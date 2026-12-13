import type { Register } from 'claude-code'

const TOOL = 'mcp__compact-on-request__request_compaction'

// The request waits here until the main loop's turn ends; compaction runs only between turns.
let pending: { instructions?: string } | undefined

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    await $.tool.register({
      name: 'request_compaction',
      description:
        'Compact this conversation as soon as the current turn ends, the same as /compact. ' +
        'Call it when the person asks to compact after a task, or when a queued work item says to compact, ' +
        'once that task is finished. `instructions` says what the summary must keep.',
      inputSchema: {
        type: 'object',
        properties: { instructions: { type: 'string' } },
      },
      isDeferred: false,
    })
    return next(e)
  })

  on('tool.call', { tool: TOOL }, ($, e) => {
    const instructions = typeof e.instructions === 'string' ? e.instructions : undefined
    pending = { instructions }
    return { result: 'Compaction is queued; it runs when this turn ends.' }
  })

  on('turn.complete', async ($, e, next) => {
    const result = await next(e)
    if (e.agentId === undefined && pending) {
      const request = pending
      pending = undefined
      $.clock.after(1000, () => {
        $.session.compact(request).then(
          compacted => 'skip' in compacted && $.ui.toast(`Compaction skipped: ${compacted.skip}`),
          error => $.ui.toast(`Compaction failed: ${String(error)}`),
        )
      })
    }
    return result
  })
}
