import type { EngineInterface, Register } from 'claude-code'

const prettyModel = (id: string) =>
  id
    .replace(/^claude-/, '')
    .replace(/-(\d+)-(\d+)(?=$|-)/, ' $1.$2')
    .replace(/^./, c => c.toUpperCase())

// Writes the session's model, context use and id to ~/.cache/herdr-claude/$HC_TERMINAL_ID.json
// for the herdr pane bar. No-op outside a herdr terminal. One write at a time; a call that lands
// mid-write folds into one more.
let isBusy = false
let isStale = false

async function refresh($: EngineInterface) {
  if (isBusy) {
    isStale = true
    return
  }
  isBusy = true
  try {
    do {
      isStale = false
      const [model, sessionId, usage] = await Promise.all([$.session.model(), $.session.id(), $.session.usage()])
      const json = JSON.stringify({
        session_id: sessionId,
        model: { id: model, display_name: prettyModel(model) },
        context_window: {
          context_window_size: usage.context.window,
          current_usage: { input_tokens: usage.context.tokens ?? 0 },
        },
      })
      await $.process.run(
        ['sh', '-c', '[ -n "$HC_TERMINAL_ID" ] && mkdir -p "$HOME/.cache/herdr-claude" && printf %s "$1" > "$HOME/.cache/herdr-claude/$HC_TERMINAL_ID.json"', '_', json],
        {},
      )
    } while (isStale)
  } catch (err) {
    $.ui.log(`herdr-status: ${String(err)}`, { to: 'debug' })
  } finally {
    isBusy = false
  }
}

export const registerHerdrStatus = (on: Parameters<Register>[0]) => {
  on('session.measure', ($, e, next) => (void refresh($), next(e)))
  on('turn.complete', ($, e, next) => (void refresh($), next(e)))
  on('tool.call', async ($, e, next) => {
    const result = await next(e)
    if (e.tool === 'Bash' || e.tool === 'Edit' || e.tool === 'Write') void refresh($)
    return result
  })
}
