# Avoid hooks that a managed machine skips

**Confidence:** Live (CC 2.1.337, a laptop with managed settings), plus the code of `cc-plugin-sec-default` in the CC 2.1.337 binary for the events the live session did not raise.

## Problem

The built-in mod `cc-plugin-sec-default` is active on a machine with managed settings, in a Team or Enterprise organization, or where the HIPAA mod is on, unless managed `prependPlugins` leaves it out. It runs before every user-installed mod and passes some events on past them. The user mod's hook does not run. The transcript shows `<mod>: its <event> hook was skipped. "cc-plugin-sec-default" runs first and sent the event on past it.`, and `claude --debug` logs `<mod>: <event> bypassed by cc-plugin-sec-default (tier user); beneath runs`. A mod built on a skipped event works on the author's machine and does nothing where that mod is active.

What a user mod's hook gets there:

| Result | Events |
| --- | --- |
| Skipped | `classic.*` (seen: `classic.SessionStart`, `classic.UserPromptSubmit`, `classic.PreToolUse`, `classic.PostToolUse`, `classic.SubagentStart`, `classic.SubagentStop`, `classic.Stop`, `classic.SessionEnd`), `prompt.context`, `prompt.compose`, `prompt.section`, `prompt.attachment`, `session.compact`, `skill.prompt`, `attribution.text`, `settings.read`, `session.info`, `session.redact`, `session.append` on the doors `attachment`, `hook-context`, `compaction` |
| Skipped for an organization's things only | `tool.describe`, `tool.offer`, `command.describe`, `agent.offer`, `agent.spawn`, `agent.report` when an organization's plugin provides the tool, command, or agent; `session.append` on the door `note` for rows an organization's plugin wrote, and on the door `tool-message` for rows from the Skill tool |
| Runs | `prompt.submit`, `prompt.mention`, `session.start`, `session.state`, `session.measure`, `session.end`, `turn.start`, `turn.complete`, `tool.call`, `tool.check`, `tool.run`, `session.append` on the doors `prompt`, `response`, `tool-result`, `delivery`, `queue`, `notice` |
| Not known | `session.receive`, `session.send`, `session.stop`, `session.append` on the door `command` |

## API calls

- `on('session.append', { door: 'delivery' }, fn)`: the matcher names the doors the hook stands on. A `session.append` hook with no matcher stands on every door, the skipped ones included, and gets the skip notice. A matcher that names only doors that run stops the notice.
- `e.door`, `e.origin.kind`, `e.message.type`, `e.message.name`, `e.message.content` on `session.append`: enough to tell one kind of row from another.
- `../scripts/probe-skipped-events.sh`: lists what runs, what is skipped, and what did not fire on the machine at hand.

## Code sketch

Two rows on the door `delivery` replace hooks that are skipped (an unmatched `session.append`, and `prompt.attachment`):

```tsx
on('session.append', { door: 'delivery' }, async ($, e, next) => {
  if (e.message.type !== 'attachment' || e.message.name !== 'queued_command') return next(e)
  const text = e.message.content.map((b) => (b.type === 'text' ? b.text : '')).join('')

  // A message the person typed while a turn was running.
  if (e.origin?.kind === 'composer') {
    …
  }

  // A background task notification. Its origin kind is `task-notification`,
  // and sometimes `unclassified`, so the text decides.
  if (text.includes('<task-notification>')) {
    …
  }

  return next(e)
})
```

Other replacements, all on events that run:

| Skipped | Use |
| --- | --- |
| `classic.SessionStart` | `session.start` |
| `classic.UserPromptSubmit` | `prompt.submit` |
| `classic.PreToolUse` | `tool.call` or `tool.check` |
| `classic.Stop` | `turn.complete` |
| `classic.SubagentStop` | `turn.complete` with `agentId`, or `agent.report` |
| `classic.SessionEnd` | `session.end` |

## Minimum Claude Code version

2.1.337 (the build the lists were measured on). The skipped set belongs to that mod and can differ by build and by organization; run the probe script on the target machine.

## Gotchas

- No replacement exists for `prompt.context`, `prompt.compose`, or `prompt.section`: a user mod that adds system prompt or context text through them has no effect.
- No compaction event reaches a user mod: `classic.PreCompact`, `classic.PostCompact`, `session.compact`, and the door `compaction` are all skipped.
- `$.session.identity` is refused for a user mod.
- A machine with no managed settings file can still have the mod active, through a Team or Enterprise organization.
- Command hooks in `hooks.json` are not affected. A plain command hook is the fallback for a `classic.*` event with no native event.
- The text of a typed-while-running message arrives inside a `<system-reminder>` wrapper in the `delivery` row. The same text also arrives bare on the door `queue`, as a `user` row with origin kind `engine`.
- The debug log line names the mod and the event but not the door. To find which door a `session.append` hook is skipped on, register one hook per door, each in a mod of its own.
- `on()` needs a string literal event name and an inline function literal. `claude plugin validate <folder>` lists each hook with its matcher. Since CC 2.1.335 a mod can also call `on()` inside its own `session.start` hook; a probe hook registered there misses events that fired before it, so register probe hooks in `register`.
- An event that did not fire in a test session is not known to run. Do not build on it until a session raises it.

## Sources

- `../scripts/probe-skipped-events.sh` (Live): a run on CC 2.1.337 with `/Library/Application Support/ClaudeCode/managed-settings.json` present.
- `cc-plugin-sec-default` in the CC 2.1.337 binary: the hooks it registers that pass an event on (`next.to(e, "append")`), read with `strings`.
