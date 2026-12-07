# Mod Development

A **mod** is a Claude Code plugin whose hooks are TypeScript functions instead of shell commands. Its `hooks/hooks.json` holds `{ "modules": ["./register.tsx"] }`, naming a module that exports `register(on, options)`. A mod can draw a pane, a band above the prompt, a status line entry, a toast, or its own drawing of a transcript row (`ui.render`). It can also register tools the model calls (`$.tool.register`), slash commands, and subagent types, and it can block, rewrite, or react to tool calls and prompts.

## Start Every Mod by Loading `plugin-authoring`

Before writing or debugging a hooks module, load Claude Code's built-in `plugin-authoring` skill (the Skill tool, or `/plugin-authoring`). Loading it does two things that this reference cannot:

- **It writes the API types for the running build** into the skill's extracted folder. Once a mod has loaded, `<mod folder>/.claude-plugin/types/` holds the same, with a `tsconfig.json` for `tsc -p <mod folder>`.
- **It starts hot reload.** Claude Code watches the session's mods folder only after the skill loads. In auto mode while its classifier runs, and in bypass mode, the first file written there turns the mods on without asking anyone, unless the person declined earlier; `dontAsk` mode neither asks nor loads them. In any other mode, that first write asks the person once to turn on the session's mods, and only the person can answer. Edits reload when the turn ends. Since CC 2.1.321, headless sessions also reload mods in `.claude/skills` when their files change; `CLAUDE_CODE_PLUGIN_DIR_WATCH=0` turns that off.

Use this reference for what the built-in skill does not have: patterns that worked, gotchas, and when to choose a mod.

**Rule: do not build on an event that a managed machine skips.** On a machine with managed settings, and in Team and Enterprise organizations, a built-in security mod runs first and passes `classic.*`, `prompt.context`, `prompt.compose`, `prompt.section`, `prompt.attachment`, `session.compact`, and three doors of `session.append` (`attachment`, `hook-context`, `compaction`) on past user-installed mods; the hook does not run. Before choosing an event, read `patterns/managed-machine-skips.md`, and run `scripts/probe-skipped-events.sh` to see what runs on the machine at hand.

Since CC 2.1.317 the skill offers once, after a mod the person built works, to help share it; since CC 2.1.319 Claude can package a mod as a plugin on request, in the main session only. Claude Code also records the person's answer when it asks to turn on the mods it writes (CC 2.1.318).

### Changes in CC 2.1.321-2.1.323

- **Permissions (CC 2.1.321).** A mod's own `$.tool.call` and `$.mcp.call` calls raise no permission prompt, even under ask rules or in `dontAsk` and `-p` runs; deny rules and organization policy still apply. Mods Claude writes turn on without asking in auto and bypass modes and do not load in `dontAsk` mode.
- **Panes (CC 2.1.323).** A pane is drawn with `isPromptCovered`, set when a dialog or a field above the prompt covers the prompt. A pane that draws near the prompt can use it to step aside.
- **Tools and prompts (CC 2.1.323).** Tools a `tool.list` hook adds or removes apply to the model and every agent. A `tool.check` prompt names the one plugin that asked. Mods can no longer reword Claude Code's own confirmation questions.
- **`engine.create` (CC 2.1.323).** Only a hook on `engine.create` by name can add or withhold a `$` noun; a `*`, namespace, or negated hook only observes. `claude plugin validate` reports the nouns the hook adds, withholds, or replaces, and fails a hook not written in the one accepted form (installed mods keep loading). The accepted form is in `vendor/reference.md`.
- **Type checks (CC 2.1.323).** `claude plugin validate` type-checks the hooks module; findings are warnings, and `--strict` fails on them.

### Changes in CC 2.1.333-2.1.334

CC 2.1.333 added a large set of `$` methods, events, and render sites; `vendor/types/claude-code.d.ts` and `vendor/reference.md` have them in full. The changes that can break or surprise an existing mod:

- **`/compact` moved doors (CC 2.1.333, breaking).** What `/compact` prints reaches `session.append` by door `compaction`, not `command`. Match it there. A user mod's hook on that door is skipped where the security mod is active (`patterns/managed-machine-skips.md`).
- **Wildcard hooks hear new events (CC 2.1.333).** `session.load` (for `/resume`, `/clear`, `/branch`, `/rewind`; a mod can veto it), `session.state` (busy, waiting, idle), and `session.end` on a self-restart or, with reason `unload`, when the plugin is turned off or uninstalled. A hook on `*` or `session.*` receives them all; check `e` before acting.
- **`next.origin` has more fields (CC 2.1.333).** A mod's own `$` calls carry `pluginId`, and `isOfficial` where it applies. Tests that compare the origin exactly need the new fields.
- **Values that last with the conversation (CC 2.1.333).** `$.state.set(key, value, { lasts: "transcript" })` brings a value back on resume and fork, follows a rewind, and survives compaction. The model can read it in the transcript file, so put no secret in it.
- **`prompt.attachment` on resume (CC 2.1.333-2.1.334).** A resume reuses a hook's earlier rewrite or leave-out of an attachment without asking the hook again, unless a new mod hooks it or the mod calls `$.ui.invalidate('prompt.attachment')`. Since CC 2.1.334 the hook is asked again after its plugin is updated.
- **SessionStart can arrive twice (CC 2.1.334).** A plugin that finishes loading after the session started now gets its SessionStart hook, so a mod on that event can hear it twice. Make the handler idempotent.
- **`ui.key` and Enter (CC 2.1.333).** A `ui.key` hook can take a key pressed at the prompt. `claude plugin validate` lists mods whose `ui.key` hook may take Enter in the prompt box, which can keep the person from sending a prompt.
- **`claude plugin validate` (CC 2.1.333)** lists the commands and servers the plugin's files name (`Runs`) and the names a mod registers at `$.command.register`, `$.tool.register`, and `$.agent.register` (also in `--json`).
- **`$.agent.spawn` `cwd` (CC 2.1.333)** is honored: the subagent runs in that folder, or the spawn is refused with a reason. A mod that passed a `cwd` and relied on it being ignored now gets a different folder.
- **Full-terminal panes (CC 2.1.334).** `placement: "full"` with `Client` `autoFocus` lets a pane fill the terminal in fullscreen mode until the person presses Esc.

### Changes in CC 2.1.335-2.1.337

These additions come from the changelog and were checked against `vendor/types/claude-code.d.ts` and `vendor/reference.md` (refreshed to CC 2.1.337). The ones that change how a mod is written:

- **`on()` inside `session.start` (CC 2.1.335).** A mod can add hooks inside its own `session.start` hook while that hook runs, so it can choose them from a fetch or an MCP call. A hook added there misses what fired before it; a hook that must hear everything from the start belongs in `register`.
- **`session.stop` says who sent the Stop (CC 2.1.335).** Its input carries `source` (`user`, `session`, `system`) and `via` (`terminal`, `client`), beside `isTurnRunning`. The command-hook `Interrupt` event (`../hook-development/references/event-schemas.md`) uses the same `source` and `via` values.
- **Cloud sessions (CC 2.1.335).** Cloud sessions load the plugins and mods in a repository's `.claude/skills`. A hook that reaches out of its plugin's folder with `../` fails there and can block shell commands.
- **`$.process.open` and `view.isScrolledBack` (CC 2.1.336).** `$.process.open` holds a long-lived child process. `view.isScrolledBack` is true while the fullscreen transcript is scrolled away from the bottom, so a render can dim or hide itself then.
- **Panes and drawing (CC 2.1.337).** A pane's `Box` takes `overflowY="scroll"`. `ui.key` accepts chords that are not bound. A running `Progress` shows a spinner. File paths in a mod's Markdown are clickable. In the terminal, a `Button` can hold `Box` and `Image` elements as one control, a picture card (`patterns/links-and-buttons.md`). Pane tabs keep their scroll place, tabs that do not fit are counted (`+5 more`), and PgUp and PgDn scroll while a text field has focus.
- **Input kept while a hook runs (CC 2.1.337).** Before CC 2.1.337, a press, typed text, or pick on a mod's button, link, field, or list could be lost when a hook was still running and the mod redrew.

The full mod version history, including every 2.1.333 addition, is in `../plugin-structure/references/advanced-topics.md`.

## When to Choose a Mod

| Need | Choose |
| --- | --- |
| Draw something in Claude Code's interface: a pane, a band, a row, a picture, a button | A mod |
| A tool whose result the person sees as a rich view and the model sees as one line | A mod (`$.tool.register` plus a `ToolResult` render) |
| React to an event with a shell script, in any host, with no drawing | A classic command hook (`../hook-development/overview.md`) |
| A tool or data source shared with other MCP clients | An MCP server (`../mcp-integration/overview.md`) |
| Instructions or a workflow for the model | A skill (`../skill-development/overview.md`) |

Cross-cutting risks of mods (managed machines that skip some events, fail-closed hand-offs, auto mode) and the version history of the mod API are in `../plugin-structure/references/advanced-topics.md`.

## The Vendored Copy

`vendor/` holds the built-in skill's material for one Claude Code version, copied unchanged; `vendor/README.md` names the version.

- `vendor/plugin-authoring-skill.md`: the skill's main text, as the Skill tool prints it.
- `vendor/reference.md`: the long form: every event, `ui.render` in depth, `$.state` contracts, tests, sharing.
- `vendor/examples/`: complete modules for a pane, a band, and a tool-call hook, with state contracts and a test.
- `vendor/types/claude-code.d.ts`: the full API. Grep it for the name at hand (`'tool.call'`, `Pane: {`, `export type ImageProps`, `ToolResult: {`).

The copy can lag the running build. When a type or rule matters, check it in the running build's types (the paths above). Refresh the copy with `scripts/sync-mod-api.sh` at the repository root.

## Patterns

Each pattern file has the same parts: the problem, the API calls, a code sketch, the minimum Claude Code version, gotchas, and sources. Each one states its confidence: **Live** (ran in a session), **Source** (read in a published mod), or **Types** (read in the API types).

### Tools and transcript rows

- `patterns/tool-with-own-row.md`: a mod tool that draws its own result row.
- `patterns/row-sidecar-on-disk.md`: row data on disk by tool call ID, so rows draw after a resume.
- `patterns/per-row-state.md`: Hide, size, and other state for each row.
- `patterns/copy-button-under-reply.md`: a button under each assistant reply.
- `patterns/jump-to-prompt.md`: move the view to an earlier prompt.

### Pictures, links, and buttons

- `patterns/image-in-terminal.md`: a real picture in the terminal, also inside tmux.
- `patterns/links-and-buttons.md`: `file://` links and buttons in a row.

### The band and panes

- `patterns/band-hotkey-buttons.md`: numbered hotkey buttons above the prompt.
- `patterns/share-the-band.md`: give the band to surveys and to the hint line.
- `patterns/band-styling.md`: spacing, borders, colors, hover.
- `patterns/prompt-list-pane.md`: a pane that lists prompts.
- `patterns/fallback-without-surface.md`: where nothing can be drawn.

### State, timing, and safety

- `patterns/follow-theme.md`: light and dark palettes.
- `patterns/lasting-settings.md`: `$.store` across sessions, `$.state` for the session.
- `patterns/repaint-only-changes.md`: `$.ui.blit` and throttling.
- `patterns/poll-on-change.md`: redraw only when a file changed.
- `patterns/copy-to-clipboard.md`: `$.ui.copy` and a `pbcopy` fallback.
- `patterns/own-commands-passthrough.md`: skip the mod's own commands.
- `patterns/commands-from-timer.md`: run commands and compaction from a timer.
- `patterns/managed-machine-skips.md`: events a managed machine skips for user mods, and what to use in their place.
- `patterns/gotchas.md`: small API rules that cost a turn each.

## Where to Find More

- **Mods docs:** <https://code.claude.com/docs/en/plugins/mods/overview>.
- **Anthropic examples:** <https://github.com/anthropics/claude-code/tree/main/mods> and <https://github.com/anthropics/claude-code-playground/tree/main/claude-code/mods>.
- **Index of community mods:** <https://github.com/karanb192/awesome-claude-code-mods>, browsable at <https://mods.aidojo.si/>. Each entry lists what the mod reads, writes, runs, and sends over the network.
