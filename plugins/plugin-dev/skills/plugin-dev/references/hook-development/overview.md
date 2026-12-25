
# Hook Development for Claude Code Plugins

## Overview

Hooks are event-driven automation that execute in response to Claude Code events — use them to validate operations, enforce policies, add context, and integrate external tools. Claude Code has **35 hook events** (categorized in the [reference table](#hook-events-reference) below).

This overview is the concept map and quick reference; complete per-event input/output schemas and matcher values live in **`references/event-schemas.md`**; matcher syntax is explained in `references/advanced.md` (Event-Specific Matchers).

## Hook Types

Five hook types are available. Not all events support all types (see the [event reference table](#hook-events-reference)).

| Type       | Best for                                                       | Notes                                                                               |
| ---------- | -------------------------------------------------------------- | ----------------------------------------------------------------------------------- |
| `prompt`   | Context-aware, flexible validation (recommended default)       | LLM-driven; supports `model` and `timeout`                                          |
| `agent`    | Multi-step verification needing tool access                    | Reads files, runs commands; higher cost/latency, so best on decision-control events |
| `command`  | Fast deterministic checks, file ops, external tool integration | Runs a bash command; the only type supporting `async`                               |
| `mcp_tool` | Validation via MCP tools without agent overhead (CC 2.1.118)   | `server` + `tool`; accepted on every event that accepts command hooks               |
| `http`     | External service integration, logging, webhooks                | Posts event data to `url`; non-2xx treated as non-blocking                          |

**Event support:** Command and `mcp_tool` hooks are accepted on all 35 events, but an `mcp_tool` hook runs only where MCP servers are available: Setup always skips it, and SessionStart skips it at launch (details under the [Hook Events Reference](#hook-events-reference)). HTTP hooks work on all but SessionStart and Setup, which skip them. Prompt and agent hooks need a live conversation to run in, and 21 events are dispatched without one: ConfigChange, CwdChanged, DirectoryAdded, Elicitation, ElicitationResult, FileChanged, InstructionsLoaded, Interrupt, MessageDisplay, Notification, PostCompact, PreCompact, PreModelSwitch, PostModelSwitch, SessionEnd, SessionStart, Setup, StopFailure, SubagentStart, WorktreeCreate, and WorktreeRemove. The other 14 accept all five types in config: PreToolUse, PreSkillShellCommand, PostToolUse, PostToolUseFailure, PostToolBatch, PermissionRequest, PermissionDenied, UserPromptSubmit, UserPromptExpansion, Stop, SubagentStop, TeammateIdle, TaskCreated, and TaskCompleted. The official hooks reference (<https://code.claude.com/docs/en/hooks>) presents all five hook types as available on every event; the runtime rejects prompt and agent hooks on the 21 events above with `hook_type_unsupported`, so treat the narrower list as the one that governs. For PreSkillShellCommand (CC 2.1.332) the official page names only command, HTTP, and `mcp_tool` hooks; the CC 2.1.332 binary dispatches it with a conversation, so config also accepts prompt and agent hooks there.

**PermissionRequest does not run agent hooks (CC 2.1.280).** An agent hook answers ok or not ok, so it can never return the allow or deny decision a permission request needs. Claude Code still accepts one in config, but at run time it fails with `agent-type hooks are not supported for PermissionRequest events ... Use a command- or http-type hook instead.` Write PermissionRequest decisions as command or HTTP hooks.

**Prompt and agent hooks do not return the standard hook output JSON.** Their model's reply must be `{"ok": true}` or `{"ok": false, "reason": "..."}`, and a Stop evaluator may add `"impossible": true` (`references/event-schemas.md`, Stop). A reply of any other shape, such as `{"decision": "block"}`, fails with `Schema validation failed`. Claude Code, not the hook, turns the verdict into the event's outcome. The standard output below, with `hookSpecificOutput` for event-specific behavior (PreToolUse, PermissionRequest, Elicitation), is what command, HTTP, and `mcp_tool` hooks return.

**Instruction-style prompts are judged correctly since CC 2.1.294.** Before CC 2.1.294, a `prompt` or `agent` hook written as an instruction, such as "Block commands that delete files", could allow the very calls it was meant to block, and a Stop or SubagentStop prompt such as "Carry on if the build is broken" was more likely to let Claude stop early. The evaluator is now framed around allow and block, treats the event JSON as data rather than instructions, and asks an agent hook for a reason with every result (system prompts 2.1.294). For hooks that must also work on older versions, state the condition and the verdict outright: "Answer not ok if the command deletes files; otherwise answer ok." See `references/advanced.md` (Context-Aware Prompt Hooks).

**Prompt hooks behind a gateway (CC 2.1.354).** Behind a gateway that does not serve the default model yet, a prompt hook also tries the older model that the conversation falls back to. Before CC 2.1.354 it gave no verdict there, so a prompt-hook guard did not judge the action. The changelog names prompt hooks only, not agent hooks.

## Configuration Formats

**Plugin hooks** in `hooks/hooks.json` use a required `hooks` wrapper: `{"description": "...(optional)", "hooks": {"PreToolUse": [...], "Stop": [...]}}`. A top-level `$schema` key, for editor validation, is ignored at load. Before CC 2.1.274 it raised an "unknown key" notice.

**User settings** in `.claude/settings.json` place events directly inside the settings `"hooks"` key with no wrapper.

Each event holds matcher groups; each group holds hook entries. An entry has a `type` plus type-specific fields (`command`/`args`, `url`/`headers`/`allowedEnvVars`, `prompt`/`model`) and shared options:

- `args`: exec-form spawning (CC 2.1.139) — the command runs without shell interpolation and `command` becomes the executable path.
- `if`: conditional execution using permission rule syntax, e.g. `Bash(git *)` fires only for git commands (CC 2.1.85). Combines with `matcher` (matcher selects the event, `if` filters within it). See `references/advanced.md` for compound-command handling (CC 2.1.88) and tool-parameter matching like `Agent(model:opus)` (CC 2.1.178).
- `model` (prompt and agent hooks): the model that evaluates the hook. Prompt hooks accept aliases such as `haiku` or `sonnet` since CC 2.1.330; agent hooks honor the field, aliases included, since CC 2.1.300.
- `timeout` (defaults: command/http/mcp_tool 600s, prompt 30s, agent 60s; UserPromptSubmit and MessageDisplay lower the 600s types to 30s/10s), `statusMessage` (UI text while running), `once` (run once per session; before CC 2.1.304 a skill's `once` hook also removed another skill's identical hook), `async` (fire-and-forget, command hooks only), `asyncRewake` (runs in the background like `async` and wakes Claude when the hook exits 2; since CC 2.1.333 wakes stop after 8 in a row, set by `CLAUDE_CODE_STOP_HOOK_BLOCK_CAP`), `onFailure` (command and HTTP hooks since CC 2.1.295, `mcp_tool` hooks since CC 2.1.328: `"continue"`, the default, lets the action through when the hook fails; `"block"` fails closed; since CC 2.1.354 an `mcp_tool` hook whose server connection is lost is retried, so it may run twice). Full entry schema: `references/advanced.md` (Handler Configuration Fields).

**Scoped hooks in frontmatter:** Skills and agents can declare `hooks:` in YAML frontmatter — all 35 events register, but they are lifecycle-bound to run only while the skill/agent is active, so in practice `PreToolUse`, `PostToolUse`, and `Stop` are the ones that fire, plus a skill's own `UserPromptSubmit`, which fires on the prompts after the invoking one while the skill stays active (CC 2.1.299). The skills of one source (a repository, the user's skills folder, or one plugin) can register at most 1,024 hooks and 16,384 matcher characters per session (CC 2.1.304). Since CC 2.1.345 auto mode ignores approvals (`allow`) from hooks declared in skills, commands, and agents; hooks in settings and plugins can still approve. **Caveat:** `${CLAUDE_PLUGIN_ROOT}` resolves only under plugin discovery; agents loaded via the `--agent` CLI flag see it unbound — use `${CLAUDE_PROJECT_DIR}` with a project-relative path. Full diagnostic and related issues: `references/advanced.md` (Scoped Hooks section).

## Hook Output

Standard output (all fields optional):

```json
{
  "continue": true,
  "stopReason": "Why processing should halt",
  "suppressOutput": false,
  "decision": "block",
  "reason": "Feedback for Claude when blocking",
  "systemMessage": "Warning shown to user",
  "terminalSequence": "\u001b]9;Task completed\u0007",
  "hookSpecificOutput": { "hookEventName": "PreToolUse", "additionalContext": "Extra context for Claude" }
}
```

All fields optional. `continue` (default true) halts processing when false and displays `stopReason`; `suppressOutput` (default false) hides output from the transcript; `decision: "block"` blocks with the required `reason` fed back to Claude; `systemMessage` warns the user; `hookSpecificOutput` carries event-specific fields (`references/event-schemas.md`).

**`decision: "block"` holds in more cases (CC 2.1.326).** A hook that always prints `"decision": "block"`, for example as a default it expects to be overridden, may start blocking calls it used to let through. Print `decision` only when the hook means to block.

**`<system-reminder>` tags are escaped (CC 2.1.292).** Claude Code escapes `<system-reminder>` tags written in a hook's output, including stdout and `additionalContext`, before they reach Claude. A hook cannot pass its text off as a system reminder; write plain context instead. Before CC 2.1.296, hook output containing text that resembled a plugin hint tag could reach Claude altered; it now arrives as written.

- `terminalSequence` (CC 2.1.141): escape sequence written directly to the terminal for desktop notifications, window titles, or bells — e.g. desktop notification `"\u001b]9;Message\u0007"`, window title `"\u001b]0;Title\u0007"`, bell `"\u0007"`.

Exit codes:

| Code  | Behavior                                       |
| ----- | ---------------------------------------------- |
| 0     | Success. JSON on stdout parsed if present      |
| 2     | Blocking error. stderr fed to Claude/user      |
| Other | Non-blocking. Shown in verbose/debug mode only |

**Failing closed with `onFailure: "block"` (CC 2.1.295; `mcp_tool` hooks CC 2.1.328).** By default a command, HTTP, or `mcp_tool` hook that cannot start (a missing script or plugin directory), times out, exits with a code other than 0 or 2, or prints invalid JSON is reported and the action goes ahead. Set `"onFailure": "block"` on the hook entry and such a failure counts as exit code 2: the tool call, permission request, or prompt the event guards is blocked. It is ignored for async hooks and on Stop, SubagentStop, TaskCompleted, and TeammateIdle. Use it for guard hooks whose absence should never let a call through. **`mcp_tool` hooks retry on a lost connection (CC 2.1.354):** when the hook's server restarts or its connection keeps dropping, the hook is retried and may run twice, so its MCP tool should be safe to repeat. A guard needs `"onFailure": "block"` to block when the retry fails or the hook gives no answer. In CC 2.1.353 only, such a hook blocked the action in some cases without that setting; `"onFailure": "continue"` avoids that there. Details: `references/advanced.md` (onFailure).

Async command hooks (`"async": true`) cannot block or return decisions — useful for logging, metrics, and notifications. Since CC 2.1.345 a failing background hook is shown to the user instead of failing silently, and Claude receives the message of an `async` hook that exits with code 2; the action still is not blocked. `"asyncRewake": true` goes further for exit 2: the hook still runs in the background, but exit 2 wakes Claude with the hook's output. See `references/advanced.md`.

**Auto mode and `updatedInput` (CC 2.1.287).** Auto mode is the default starting mode for most interactive sessions with no configured permission mode (CC 2.1.284-2.1.285). Since CC 2.1.302, `claude -p` and Agent SDK sessions with no permission mode start in `default` mode on third-party providers, with telemetry off, or on a fresh install; `--permission-mode auto` keeps auto. From CC 2.1.287, under auto mode, a PreToolUse hook that rewrites a tool's input left the classifier with no verdict, and after one retry Claude stopped and asked the user to turn the hook off or leave auto mode. CC 2.1.340 fixed auto mode refusing many actions a hook had changed, and CC 2.1.353 fixed it refusing a call once, forcing Claude to send it again, after a hook changed that call or an earlier one in the same reply. Since CC 2.1.345 auto mode also ignores `allow` from hooks declared in skills, commands, and agents. See `references/advanced.md` (PreToolUse Decision Control).

**`updatedInput` is schema-validated (CC 2.1.300).** A PreToolUse or PermissionRequest hook's `updatedInput` is validated like Claude's own input: unknown keys are dropped silently, and input the tool rejects denies the call. A PreToolUse `allow` also no longer lets a write run in plan mode (CC 2.1.299). When more than one PreToolUse hook answers a tool call, a hook's `updatedInput` is kept in more cases, so the rewrite runs where it used to be lost (CC 2.1.326).

**Plugin hooks fail closed on hand-off failures (CC 2.1.299).** An action a plugin hook can block is now refused, not let through, when the hook cannot be handed the action or cannot hand back its answer; a tool that already ran has its result withheld. Values a hook hands back that nest deeper than 28,000 levels are refused with an error naming the limit. The changelog words both changes for plugin hooks and workflow scripts, and it is not stated whether they reach command hooks beyond the hooks-module (mod) path.

## Hook Input

Hooks receive JSON via stdin with these common fields. `permission_mode` is the exception: it is absent from SessionStart and InstructionsLoaded, so read it defensively (`jq -r '.permission_mode // empty'`).

```json
{
  "session_id": "abc123",
  "transcript_path": "/path/to/transcript.jsonl",
  "cwd": "/current/working/dir",
  "hook_event_name": "PreToolUse",
  "permission_mode": "default|acceptEdits|bypassPermissions|plan|dontAsk|auto"
}
```

Inside a subagent, `agent_id` and `agent_type` are also present. Event-specific fields vary — per-event and per-tool input fields are in `references/hook-input-schemas.md`; complete schemas in `references/event-schemas.md`. Prompt and agent hooks have one placeholder, `$ARGUMENTS`, which receives the whole hook input JSON. The prompt should name the field it wants, for example `file_path` or `command`. A prompt with no `$ARGUMENTS` gets the input JSON appended after an `ARGUMENTS:` label.

**Environment variables** in command hooks. A hook shipped in a plugin receives `CLAUDE_PLUGIN_ROOT`, `CLAUDE_PLUGIN_DATA`, and `CLAUDE_PROJECT_DIR`. A hook declared in skill or agent frontmatter receives `CLAUDE_PROJECT_DIR` and a loader-bound `CLAUDE_PLUGIN_ROOT`, but not `CLAUDE_PLUGIN_DATA`. Full descriptions, including `CLAUDE_PLUGIN_OPTION_<KEY>`: `../plugin-structure/references/manifest-reference.md` (Plugin Environment Variables).

- `$CLAUDE_PROJECT_DIR` — project root path.
- `$CLAUDE_PLUGIN_ROOT` — plugin directory; use for portable paths. Loader-bound in frontmatter hooks (see the Scoped hooks caveat above).
- `$CLAUDE_PLUGIN_DATA` — per-plugin state directory at `~/.claude/plugins/data/<plugin>-<marketplace>`, created on install and removed on uninstall. Use it for caches, logs, and anything that must outlive a session.
- `$CLAUDE_ENV_FILE` — write `export VAR=value` lines to persist env vars (SessionStart, CwdChanged, FileChanged). Since CC 2.1.295 a SessionStart hook's variables also reach the Bash tool after an in-app `/resume` or `/branch`, and since CC 2.1.296 PowerShell commands see them when the file holds only plain assignments.
- `$CLAUDE_CODE_REMOTE` — set if running in remote context.
- `$CLAUDE_CODE_SESSION_ID` — current session identifier (CC 2.1.132), for correlating events.
- `$CLAUDE_EFFORT` — current effort level (CC 2.1.133); also in hook input JSON as `effort.level`. In a subagent after a model fallback, it is the subagent's own level since CC 2.1.333 (before, the main conversation's).
- `$TMPDIR` — sandbox-writable temp directory. **CC 2.1.154:** set to the same sandbox-writable directory for both sandboxed and unsandboxed Bash commands, so scripts can rely on it regardless of sandbox mode.

**Windows PowerShell (CC 2.1.126):** When the PowerShell tool is enabled on Windows, Claude treats PowerShell as the primary shell, so Bash-specific hook scripts may not run — consider cross-platform implementations. Before CC 2.1.293, stopping a hook on Windows could sometimes terminate an unrelated process. Since CC 2.1.299, a PreToolUse or PermissionRequest hook that sets no `shell` fails closed when Git for Windows is not installed: the guard fails and the call is blocked, where before it failed open. CC 2.1.309 closed the same gap for hooks with `"shell": "powershell"`, and CC 2.1.310 for a hook command made only of quoted strings, such as a quoted path, which PowerShell printed instead of running. When Git Bash is missing, Claude sees a "Git Bash not found" blocking reason (exit code 127) and is told not to change the hook; the user installs Git for Windows or sets the hook's `shell`. Also since CC 2.1.309, a hook run in PowerShell blocks when its program exits with code 2; before that, exit 2 from PowerShell did not block, so a PowerShell guard that blocks by exit code needs CC 2.1.309+; on older versions, print a JSON `permissionDecision: "deny"` to stdout with exit 0 instead.

**Background sessions and `FORCE_COLOR` (CC 2.1.295):** commands and hooks in background sessions used to inherit `FORCE_COLOR=3`, which put color escape codes into the output Claude reads. They no longer do. A hook that must run on older versions should strip ANSI codes from tool output it passes back, or unset `FORCE_COLOR` itself.

## Matchers

Matchers filter which hooks run for an event; each event defines the values it accepts. An entry without a `matcher` matches all occurrences.

**Tool-name matching** (PreToolUse, PermissionRequest, PostToolUse, PostToolUseFailure) uses full regex, case-sensitive — not glob: exact `"Write"`, OR `"Read|Write|Edit"`, patterns like `"mcp__.*__delete.*"`. MCP tools appear as `mcp__<server>__<tool>`.

- **Hyphenated matchers require exact matches (CC 2.1.195, breaking change).** Matchers with hyphens (e.g. `code-reviewer`, `mcp__brave-search`) no longer substring-match — use a wildcard for partial matches: `"mcp__brave-search__.*"`. Affects custom agent names, MCP server names, and any hyphenated identifier.
- **Use pipe, not comma, for multiple matchers (CC 2.1.191).** Comma-separated matchers silently never fired before CC 2.1.191. Correct: `"Bash|PowerShell"`. Wrong: `"Bash,PowerShell"`.

Other events match on source/category values, agent type names, MCP server name, or pipe-separated basenames; several events (UserPromptSubmit, Stop, and others) ignore `matcher` entirely. Since CC 2.1.334, `/hooks` lists plugin hooks on such an event even when they set a `matcher` the event does not take; before, it showed no hooks for that event. Per-event matcher values are documented on each event's Matchers line in `references/event-schemas.md`; `references/advanced.md` (Event-Specific Matchers) explains the syntax.

## Hook Events Reference

Category, decision control, and hook types for all 35 events. "All" = Command, HTTP, MCP tool, Prompt, Agent. Full schemas and per-event matcher values: `references/event-schemas.md`; matcher syntax: `references/advanced.md` (Event-Specific Matchers).

A Types cell naming Command always admits `mcp_tool` too. Which events restrict prompt, agent, and HTTP hooks, and why, is set out under Hook Types above. The Types column records what config accepts. PermissionRequest reads All, but its agent hooks fail at run time (CC 2.1.280, see Hook Types).

An `mcp_tool` hook is accepted on every event, but it only runs where an MCP client set exists. Setup fires before MCP servers are available, so its `mcp_tool` hooks are always skipped. SessionStart fires before servers are available at launch, including `--continue` and `--resume`, so its `mcp_tool` hooks are skipped there; after `/clear` or compaction the servers are up and they run. A skipped hook is not an error — it logs `mcp_tool hooks are not available for the '<event>' hook event (no MCP client context)` and returns no decision.

**Blocking events wait for the server (CC 2.1.281).** On blocking events such as PreToolUse, an `mcp_tool` hook whose server is still connecting now waits for it, up to the MCP connect timeout. Before CC 2.1.281 the hook was skipped while the server connected, so an early tool call could pass a guard that never ran.

**Oversized answers refuse the call (CC 2.1.321).** A PreToolUse `mcp_tool` hook on a stdio or HTTP MCP server whose answer is over 16 MiB now refuses the tool call. Before CC 2.1.321 the hook was skipped and the call went ahead.

| Event               | Category     | Decision control                   | Types         |
| ------------------- | ------------ | ---------------------------------- | ------------- |
| SessionStart        | Lifecycle    | continue, env vars                 | Command, MCP tool |
| Setup               | Lifecycle    | Context injection                  | Command, MCP tool |
| InstructionsLoaded  | Lifecycle    | None (observability)               | Command, HTTP, MCP tool |
| SessionEnd          | Lifecycle    | None (observability)               | Command, HTTP, MCP tool |
| UserPromptSubmit    | Input        | Block prompt                       | All           |
| UserPromptExpansion | Input        | Block expansion, context injection | All           |
| PreToolUse          | Tool         | Allow/deny/ask/defer, modify input | All           |
| PreSkillShellCommand | Skill       | Deny inline command                | All           |
| PermissionRequest   | Tool         | Allow/deny, modify input           | All           |
| PermissionDenied    | Tool         | Request retry                      | All           |
| PostToolUse         | Tool         | Block, modify tool output          | All           |
| PostToolUseFailure  | Tool         | Context injection                  | All           |
| PostToolBatch       | Tool         | Stop agentic loop (exit 2)         | All           |
| Stop                | Turn         | Block stop                         | All           |
| StopFailure         | Turn         | None (observability)               | Command, HTTP, MCP tool |
| Interrupt           | Turn         | None (observability)               | Command, HTTP, MCP tool |
| SubagentStart       | Subagent     | Context injection                  | Command, HTTP, MCP tool |
| SubagentStop        | Subagent     | Block stop                         | All           |
| TeammateIdle        | Teams        | Reject idle (exit 2), stop         | All           |
| TaskCreated         | Teams        | Reject creation (exit 2)           | All           |
| TaskCompleted       | Teams        | Reject completion (exit 2)         | All           |
| PreCompact          | Context      | Block compaction (exit 2)          | Command, HTTP, MCP tool |
| PostCompact         | Context      | None (observability)               | Command, HTTP, MCP tool |
| ConfigChange        | Config       | Block (except policy)              | Command, HTTP, MCP tool |
| CwdChanged          | Environment  | None (env vars, watchPaths)        | Command, HTTP, MCP tool |
| FileChanged         | Environment  | None (env vars, watchPaths)        | Command, HTTP, MCP tool |
| WorktreeCreate      | Worktree     | Return path, exit code             | Command, HTTP, MCP tool |
| WorktreeRemove      | Worktree     | None (cleanup)                     | Command, HTTP, MCP tool |
| Elicitation         | MCP          | Accept/decline/cancel              | Command, HTTP, MCP tool |
| ElicitationResult   | MCP          | Override response                  | Command, HTTP, MCP tool |
| MessageDisplay      | Display      | Display content replacement        | Command, HTTP, MCP tool |
| Notification        | Notification | None (observability)               | Command, HTTP, MCP tool |
| DirectoryAdded      | Lifecycle    | None (observability)               | Command, HTTP, MCP tool |
| PreModelSwitch      | Model        | Block, confirm, annotate           | Command, HTTP, MCP tool |
| PostModelSwitch     | Model        | None (observability)               | Command, HTTP, MCP tool |

## Configuration Locations

| Location                      | Scope          | Shareable            |
| ----------------------------- | -------------- | -------------------- |
| `~/.claude/settings.json`     | All projects   | No                   |
| `.claude/settings.json`       | Single project | Yes (commit to repo) |
| `.claude/settings.local.json` | Single project | No                   |
| Managed policy settings       | Organization   | Yes (admin-managed)  |
| Plugin `hooks/hooks.json`     | Plugin-scoped  | Yes (with plugin)    |

Plugin hooks merge with user hooks and run in parallel (at most 24 prompt or agent hooks per session at once since CC 2.1.312; see Performance). Duplicates are deduplicated (command hooks by command string, HTTP hooks by URL). `disableAllHooks` cannot disable managed policy hooks. In an untrusted workspace (self-hosted runners under `--trust-workspace false`, VS Code in an untrusted folder), the repository's settings can no longer disable the user's hooks or turn plugins on or off (CC 2.1.323).

**User `disableAllHooks` wins over the project (CC 2.1.353).** `"disableAllHooks": true` in user settings now wins over a project's `.claude/settings.json`, so a committed project file can no longer turn the user's hooks back on with `false`. `.claude/settings.local.json` still overrides it. The same precedence applies to `disableSkillShellExecution` and `"skipWebFetchPreflight": false`. The official hooks page still says a project `false` overrides a user `true`; the changelog is newer.

**Enterprise Admin Console organizations (CC 2.1.336).** The settings Claude Code applies from an organization managed in Anthropic's Enterprise Admin Console now include hooks and a status line, including hooks already saved in the console. Managed hooks, managed MCP servers, and credential helpers no longer get an `ANTHROPIC_BASE_URL` that such an organization sets. A managed hook that calls the API should not expect that variable from the console.

## Performance

All matching hooks run **in parallel** — they don't see each other's output and ordering is non-deterministic, so design them to be independent. **Prompt and agent hooks are capped at 24 concurrent runs per session, sub-agents included, plus at most 12 more that have waited past their event's timeout (CC 2.1.312):** the pool is shared with every other plugin and every sub-agent. When more match, the rest wait their turn, which adds latency. From CC 2.1.302 to 2.1.311 the cap was 12 per event. A `timeout` under 1 second counts as 1 second since CC 2.1.312. The changelog does not mention a cap for command or HTTP hooks. Use command hooks for quick checks, prompt hooks for complex reasoning, cache results in temp files, `async: true` for logging, and `once: true` for one-time setup. See `references/advanced.md` for caching, hook-chaining-via-state, and parallel-optimization patterns.

## Security

**Shell-injection prevention (CC 2.1.207):** `${user_config.*}` interpolation in shell-form hook commands is now rejected to prevent injection when user-configurable plugin options contain malicious input. Fix by using exec form (`args` array) or reading values inside the script via `$CLAUDE_PLUGIN_OPTION_<KEY>`. The same restriction applies to monitors and headersHelper, but those processes never receive `CLAUDE_PLUGIN_OPTION_<KEY>`, so their scripts must obtain the value on their own. Full migration guidance: `references/advanced.md` (Security Patterns).

**Quote `${CLAUDE_PLUGIN_ROOT}` in shell-form commands (CC 2.1.281):** a `command` without `args` runs through a shell, so an unquoted placeholder splits into several words when the plugin path contains a space. `claude plugin validate` warns about it. Write `"command": "bash \"${CLAUDE_PLUGIN_ROOT}/scripts/check.sh\""`, or use exec form: `"command": "bash", "args": ["${CLAUDE_PLUGIN_ROOT}/scripts/check.sh"]`. Plugin hook-failure errors also name the offending plugin since CC 2.1.281. The failure is not hypothetical: before CC 2.1.290, a plugin's async Stop hook that passed an unquoted script path under a folder with a space, such as `Application Support` on macOS, left Claude replying in an endless loop.

**Do not reach outside the plugin folder with `../` (CC 2.1.335).** Cloud sessions now load the plugins and mods in a repository's `.claude/skills`. There, a hook that reaches out of its plugin's folder with `../` fails and can block shell commands. Changelog (2.1.335): "a hook that reaches out of its plugin's folder with `../` fails there and can block shell commands". Keep every script a hook runs inside the plugin and address it through `${CLAUDE_PLUGIN_ROOT}`.

Other essentials: validate inputs, block path traversal (`..`) and sensitive files (`.env`), quote every variable, set appropriate timeouts. Examples: `examples/validate-write.sh`, `examples/validate-bash.sh`.

## Lifecycle, Limitations, and Debugging

**Hooks load at session start; reloading depends on where they live.**

- **Plugin hooks** (`hooks/hooks.json` inside a plugin) refresh in the running session. Run `/reload-plugins` after editing the file, or toggle the plugin through the `/plugin` menu — menu changes apply when the menu closes (CC 2.1.268). Claude Code also surfaces "Plugins changed. Run /reload-plugins to activate." when it notices edits on disk. Before CC 2.1.336, a plugin's hooks were sometimes dropped after `/reload-plugins`
- **Newly installed plugins (CC 2.1.337, CC 2.1.339)**: a plugin installed by `claude plugin install` in another terminal, or by a SessionStart hook, can load in an open session without `/reload-plugins` since CC 2.1.337, and since CC 2.1.339 open sessions load newly installed plugins on their own instead of asking or waiting for `/reload-plugins`. The official docs now describe this too, noting that the reload is deferred when it would invalidate the prompt cache. A SessionStart hook that installs a plugin should still not count on its hooks running in the same session on versions before 2.1.337
- **Settings hooks** (`hooks` in `settings.json`) load at session start — exit and restart `claude` to pick up edits

Hooks are validated at load (invalid JSON fails loading, missing scripts warn, syntax errors show in debug mode). Use `/hooks` to review loaded hooks.

Debug with `claude --debug` (shows registration, execution logs, input/output JSON, timing). Since CC 2.1.296, command hooks on tool calls, prompts, SessionStart, and Stop log their command, plugin, outcome, and duration when they finish, which identifies a slow hook. Test command hooks by piping sample JSON on stdin (`echo '{...}' | bash script.sh`) and validating output with `jq`.

**Live tests run under a throwaway `HOME`.** A hook installed in the real `~/.claude` runs for every Claude Code session of that user, including the session that does the test, so a blocking hook under test can block the tester's own tool calls. For a live install, uninstall, or blocking-hook test, set `HOME` to a temporary folder for the `claude plugin ...` commands and for the `claude` session under test, and use a small probe project. Do not run a binary under test from the real `~/.claude`, even with `--help`: a build can ignore the flag and run the subcommand.

**Same-name plugins (CC 2.1.296).** When two enabled plugins share a name, one plugin's hooks are left out, and `/plugin` now shows a note on the plugin whose hooks were dropped. Before CC 2.1.296, a plugin loaded after a headless session started could also have its SessionStart hooks skipped when a different plugin with the same name, or another spelling of it, had already run. Give a plugin a distinctive name so its hooks are never the ones left out.

### Hook-Failure Handling (CC 2.1.267)

Function-hook plugins (JavaScript/TypeScript hooks) now have improved error handling:

- **`.catch` handlers:** Hook functions can use `.catch()` handlers to gracefully handle failures without crashing the plugin or blocking Claude Code
- **One-time transcript notices:** When a hook fails or a module fails to load, a one-time notice appears in the transcript. This prevents log spam while ensuring failures are visible to users
- **Debug logging:** Every hook failure occurrence is logged when running in debug mode (`claude --debug`). This helps track intermittent failures during development

This applies to function-hook plugins ("mods": a `hooks/hooks.json` holding `{ "modules": [...] }` and a TypeScript/JavaScript module exporting `register(on, options)`), not command hooks which already had exit-code-based error handling. The transcript line names the plugin, the event, and the reason. Since CC 2.1.304, a transcript line also names the event and the plugin when a plugin that runs first skips one of a mod's hooks. To write or debug a mod, load Claude Code's built-in `plugin-authoring` skill, which carries the API types for the running build and starts hot reload. When to choose a mod, cross-cutting risks, and version history: `../plugin-structure/references/advanced-topics.md` (Function-Hook Plugins).

## Critical Gotchas

1. **`Setup` is not a session-lifecycle event.** It fires only for repository setup runs — the hidden CLI flags `--init` and `--init-only` fire it with `trigger: "init"`, and `--maintenance` fires it with `trigger: "maintenance"`. A normal `claude` launch never fires it, so per-session initialization belongs on `SessionStart` with matcher `startup`. Only command hooks run on `Setup`: config also accepts `mcp_tool` hooks there, but they are always skipped because MCP servers are not yet available; HTTP hooks are skipped; prompt and agent hooks have no conversation context to run in.
2. **Shell profile noise breaks JSON parsing.** If `.bashrc`/`.zshrc` prints to stdout it contaminates output — redirect profile output to stderr.
3. **SessionEnd hooks share a 1.5 second budget.** It is a total across all SessionEnd hooks, not per hook. A longer per-hook `timeout` raises the budget to match, up to 60 seconds (CC 2.1.268); `CLAUDE_CODE_SESSIONEND_HOOKS_TIMEOUT_MS` also extends hooks that declare no `timeout`.
4. **Duplicate hooks are deduplicated.** Command hooks by command string, HTTP hooks by URL.
5. **PreToolUse deprecated fields.** Old `decision: "approve|block"` replaced by `hookSpecificOutput.permissionDecision`.
6. **Policy settings cannot be blocked.** ConfigChange for `policy_settings` silently ignores block decisions.
7. **Async hooks cannot block.** Exit code 2 does not block for `async: true` hooks. Since CC 2.1.345 Claude receives the hook's message when an `async` hook exits 2, and failing background hooks are shown instead of failing silently.
8. **Subagent Stop hooks auto-convert.** Stop hooks in subagent context become SubagentStop.
9. **HTTP hooks need 2xx for decisions.** Non-2xx status codes are treated as non-blocking errors, unless the hook sets `"onFailure": "block"` (CC 2.1.295), which turns the failure into a block.
10. **`disableAllHooks` cannot disable managed hooks.** Policy-managed hooks always run.
11. **`${CLAUDE_PLUGIN_ROOT}` is loader-bound in frontmatter hooks.** Resolves only under plugin discovery; agents loaded via `--agent` see it unbound — use `${CLAUDE_PROJECT_DIR}`. Full caveat: `references/advanced.md` (Scoped Hooks section).
12. **PreToolUse auto-allow hooks cannot bypass tool restrictions in background agents (CC 2.1.222).** PreToolUse hooks that return auto-allow decisions no longer bypass tool restrictions when running in background agent tasks. This security fix ensures that tool restrictions remain enforced even when hooks attempt to approve tool usage in unsupervised contexts.
13. **Invalid JSON from hooks is now reported as an error (CC 2.1.248).** Hooks that return invalid JSON were previously treated silently as plain text. Now they are reported as hook errors with parse messages. Ensure your hook scripts output valid JSON or exit without output.
14. **UserPromptSubmit runs before skill and command expansion (CC 2.1.299).** It gets the line as typed, then the skill or slash command expands and UserPromptExpansion fires. A UserPromptSubmit block therefore also stops the skill's or command's embedded shell commands. A skill's own frontmatter UserPromptSubmit hook first runs on the prompt after the one that invoked the skill. Details: `references/event-schemas.md` (UserPromptSubmit).
15. **PreToolUse does not see a skill's inline shell commands.** The `[BANG]`+backtick commands a skill or command runs as it loads never reach PreToolUse. Guard them with a `PreSkillShellCommand` hook (CC 2.1.332), which can refuse a command while the skill still loads. On CC 2.1.331 and older, a settings file that names the event opens a dialog at start. Details: `references/event-schemas.md` (PreSkillShellCommand).
16. **Stop does not see interrupted turns; Interrupt does (CC 2.1.335).** A turn that a person, another session, or the system stops fires `Interrupt`, not `Stop`. Its `source` (`user`, `session`, `system`) is the matcher, and `reason` says whether it was a Stop, a denied permission, or a rewind. Its output is ignored, so it can log and alert but not resume the turn. The official hooks reference does not document it yet; the fields were read from the CC 2.1.337 binary. Details: `references/event-schemas.md` (Interrupt).

## References and Examples

| Reference                           | When to read                                                                                                                                                       |
| ----------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `references/event-schemas.md`       | Need the exact input/output JSON, matcher values, or version notes for a specific event; SDK parity                                                                |
| `references/hook-input-schemas.md`  | Need per-event input fields or the `tool_input` schema for a specific tool (Bash, Write, Edit, etc.)                                                               |
| `references/advanced.md`            | Multi-stage validation, full hook-entry schema, `if`/agent/async/scoped hooks, `${CLAUDE_PLUGIN_ROOT}` loader caveat, security patterns, shell-injection migration |
| `references/patterns.md`            | Ready-made pattern for a common goal (security validation, test enforcement, worktree mgmt, elicitation, config auditing)                                          |
| `references/migration.md`           | Converting command hooks to prompt hooks, or when to keep command hooks                                                                                            |
| `examples/validate-write.sh`        | PreToolUse file write validation                                                                                                                                   |
| `examples/validate-bash.sh`         | PreToolUse bash command validation                                                                                                                                 |
| `examples/load-context.sh`          | SessionStart context loading and `$CLAUDE_ENV_FILE` usage                                                                                                          |
| `examples/stop-failure-alert.sh`    | StopFailure API error alerting                                                                                                                                     |
| `examples/validate-task.sh`         | TaskCompleted deliverable verification                                                                                                                             |
| `examples/teammate-quality-gate.sh` | TeammateIdle quality gate                                                                                                                                          |
| `examples/create-worktree.sh`       | WorktreeCreate custom worktree setup                                                                                                                               |
| `examples/cleanup-worktree.sh`      | WorktreeRemove resource cleanup                                                                                                                                    |
| `examples/audit-config-change.sh`   | ConfigChange security monitoring                                                                                                                                   |
| `examples/handle-elicitation.sh`    | Elicitation auto-response                                                                                                                                          |
| `examples/log-observability.sh`     | Unified logging for InstructionsLoaded, PreCompact, PostCompact, Notification                                                                                      |
| `scripts/validate-hook-schema.sh`   | Validate `hooks.json` structure and syntax                                                                                                                         |
| `scripts/test-hook.sh`              | Test a hook with sample input before deployment                                                                                                                    |
| `scripts/hook-linter.sh`            | Check hook scripts for common issues and best practices                                                                                                            |

> **Note:** After copying example scripts, make them executable (`chmod +x`). Utility scripts require `jq`. Official docs: <https://code.claude.com/docs/en/hooks>.

## Implementation Workflow

Identify the events to hook into (see the table above) and choose a hook type. Write the configuration in `hooks/hooks.json` (plugin wrapper format), and for command hooks create scripts using `${CLAUDE_PLUGIN_ROOT}` for file references. Validate with `scripts/validate-hook-schema.sh`, test with `scripts/test-hook.sh` and `claude --debug` before deployment, then document the hooks in the plugin README.
