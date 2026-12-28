# Hook Event Schemas Reference

Complete input and output JSON schemas for all 35 Claude Code hook events.

## Common Fields

### Base Input (all events)

```json
{
  "session_id": "string",
  "transcript_path": "string (path to transcript JSONL)",
  "cwd": "string (current working directory)",
  "hook_event_name": "string (event discriminant)",
  "permission_mode": "default|acceptEdits|bypassPermissions|plan|dontAsk|auto",
  "effort": {
    "level": "string (CC 2.1.133)"
  }
}
```

`permission_mode` carries the session's current permission mode: `default` (prompt for permission), `acceptEdits`, `bypassPermissions`, `plan` (read-only exploration: read tools run, edits and commands are proposed rather than executed), `dontAsk` (deny anything not pre-approved), or `auto` (a model classifier approves or denies prompts). The field is typed as an optional string rather than a closed enum, and it is present on most events but not all — notably absent from SessionStart and InstructionsLoaded.

> **CC 2.1.133:** Hooks now receive the active effort level via the `effort.level` JSON input field and `$CLAUDE_EFFORT` environment variable. Enables hooks to adapt behavior based on effort settings.

When running inside a subagent, these additional fields are present:

```json
{
  "agent_id": "string",
  "agent_type": "string"
}
```

### Base Output (all events)

All fields are optional. Omitted fields use defaults.

```json
{
  "continue": true,
  "stopReason": "string (shown when continue is false)",
  "suppressOutput": false,
  "decision": "block",
  "reason": "string (feedback to Claude when decision is block)",
  "systemMessage": "string (warning displayed to user)",
  "hookSpecificOutput": {
    "hookEventName": "string",
    "additionalContext": "string (injected into Claude's context)"
  }
}
```

### Exit Code Semantics

| Code  | Behavior                                                 |
| ----- | -------------------------------------------------------- |
| 0     | Success. stdout parsed as JSON if present                |
| 2     | Blocking error. stderr content fed to Claude or user     |
| Other | Non-blocking error. Shown in verbose/debug mode only     |

**`onFailure: "block"` (CC 2.1.295; `mcp_tool` hooks CC 2.1.328):** on a command, HTTP, or `mcp_tool` hook, this setting makes an "Other" exit code, a timeout, a failure to start, or invalid JSON output count as exit code 2, so the guarded action is blocked. It is ignored for async hooks and on Stop, SubagentStop, TaskCompleted, and TeammateIdle. Without the setting a failure lets the action through. Since CC 2.1.354 an `mcp_tool` hook whose server restarts or whose connection keeps dropping is retried and may run twice, so its MCP tool should be safe to repeat. In CC 2.1.353 only, such a hook blocked the action in some cases without the setting; `"onFailure": "continue"` avoids that there. See `advanced.md` (onFailure).

**SessionStart/Setup/SubagentStart stderr fix (CC 2.1.199):** These hooks now properly show stderr in the transcript when exiting with code 2. Previously, stderr was silently hidden for these specific hooks, making debugging difficult. Error messages now appear correctly in the transcript.

---

## Session Lifecycle

### SessionStart

**When:** New session, resume (`--resume`/`--continue`/`/resume`), `/clear`, fork, or after compaction.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "hook_event_name": "SessionStart",
  "source": "startup|resume|clear|compact|fork",
  "model": "string (model ID)",
  "agent_type": "string (optional, present with --agent)"
}
```

Note: `permission_mode` is not present on SessionStart. After a subagent compacts, the `source: "compact"` SessionStart input also carries the subagent's `agent_id` and `agent_type` (CC 2.1.323; see PreCompact).

> **CC 2.1.214/2.1.218:** SessionStart hooks now report `source: "fork"` when the session begins as a fork (via `/fork` command or programmatic fork). Previously, forked sessions were reported as `"resume"`. This allows hooks to distinguish genuine session resumption from fork-initiated sessions.

**First render on resume (CC 2.1.268):** On `--continue` and `--resume`, the conversation renders immediately instead of waiting for SessionStart hooks to finish. The hooks still run — they just no longer gate the first paint. A SessionStart hook that injects `additionalContext` should not assume its output is in place before the user sees the restored transcript.

**VS Code start-up budget (CC 2.1.304-2.1.305):** in VS Code, time a SessionStart command hook spends running no longer counts toward the 60-second subprocess start limit, up to 10 minutes in total (CC 2.1.304). Before CC 2.1.304 a slow SessionStart hook could make the session fail with "Subprocess initialization did not complete within 60000ms". While SessionStart or Setup hooks run, VS Code shows a "Running start-up hooks" spinner status with a screen reader announcement (CC 2.1.305). A plugin's SessionStart hooks should stay well under that 10-minute total.

**Output:**

```json
{
  "continue": true,
  "stopReason": "string (optional)",
  "suppressOutput": false,
  "systemMessage": "string (optional)",
  "hookSpecificOutput": {
    "hookEventName": "SessionStart",
    "additionalContext": "string (optional)",
    "reloadSkills": false,
    "sessionTitle": "string (optional)"
  }
}
```

- `reloadSkills` (CC 2.1.152): When `true`, triggers skill directory re-scanning. Useful when a hook installs or updates skills at session start.
- `sessionTitle` (CC 2.1.152): Sets the session title. Only applies when `source` is `"startup"` or `"resume"` — ignored on `"clear"`, `"compact"`, and `"fork"`.

**Special behavior:** The `CLAUDE_ENV_FILE` environment variable points to a file where you can write `export VAR=value` lines. These persist as environment variables for subsequent Bash tool calls in the session. Since CC 2.1.295 they also reach the Bash tool after an in-app `/resume` or `/branch`. Since CC 2.1.296, PowerShell commands see them too when the file holds only plain assignments.

**Fixes for SessionStart authors (CC 2.1.295-2.1.296):** an async SessionStart hook's unchanged context is no longer added to the conversation again on every resume (CC 2.1.295). In headless sessions, a late-loading plugin's SessionStart output no longer reaches the new conversation after `/clear`, and a plugin loaded after the session started no longer has its SessionStart hooks skipped because a different plugin with the same name, or another spelling of it, already ran (CC 2.1.296). A prompt sent while SessionStart hooks were still running no longer vanishes when `←` moves the session to the background (CC 2.1.296).

**Plugins that finish loading late (CC 2.1.334).** In terminal and background sessions, a plugin's SessionStart hook now runs when the plugin finishes loading after the session started; before CC 2.1.334 it was skipped. A mod hooked on that event can now hear it twice in one session, so make SessionStart handling idempotent: check whether the work is already done (a marker in `${CLAUDE_PLUGIN_DATA}`, or context already added) before doing it again.

**Read-only config folder (CC 2.1.354):** SessionStart, Setup, CwdChanged, and FileChanged hooks run when the config folder is read-only, as in some containers and CI images. Before CC 2.1.354 they were skipped there.

**Matchers:** `startup`, `resume`, `clear`, `compact`, `fork`
**Hook types:** Command, MCP tool — HTTP hooks are skipped for this event, and prompt and agent hooks have no conversation context to run in. An `mcp_tool` hook here runs only when MCP servers are already available: at launch, including `--continue` and `--resume`, they are not, and the hook is skipped with `no MCP client context`; on `source` `clear` or `compact` they are, and it runs.

---

### InstructionsLoaded

**When:** CLAUDE.md or `.claude/rules/*.md` files are loaded into context (at session start or lazily during traversal).

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "hook_event_name": "InstructionsLoaded",
  "file_path": "string (path to the loaded file)",
  "memory_type": "User|Project|Local|Managed",
  "load_reason": "session_start|nested_traversal|path_glob_match|include|compact",
  "globs": ["string (optional, glob patterns that triggered the load)"],
  "trigger_file_path": "string (optional, file whose access triggered glob match)",
  "parent_file_path": "string (optional, file that included this one)"
}
```

**Output:** Observability only. No decision control. Runs asynchronously.

**Subagent loads and effort (CC 2.1.288).** When a subagent's file access loads a rule or nested CLAUDE.md, the input carries the subagent's `agent_id` and `agent_type` (see Base Input); before CC 2.1.288 they were omitted. Rules and nested CLAUDE.md files loaded on file access also report `effort` now.

**Loads on Write and Edit (CC 2.1.288).** Path-scoped `.claude/rules` and nested CLAUDE.md files load when Write or Edit creates or changes a file in their scope, not only when Read touches one. Expect `path_glob_match` and `nested_traversal` loads after file writes as well.

**Matchers:** `session_start`, `nested_traversal`, `path_glob_match`, `include`, `compact`
**Hook types:** Command, HTTP, MCP tool — this event is dispatched without a live conversation, so prompt and agent hooks cannot run on it.

---

### SessionEnd

**When:** Session terminates.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "hook_event_name": "SessionEnd",
  "reason": "clear|resume|logout|prompt_input_exit|other"
}
```

**Output:** Observability only. No decision control.

**Default timeout:** 1.5 seconds — and it is a **shared budget across all SessionEnd hooks**, not a per-hook allowance. Every SessionEnd hook draws from the same 1.5 seconds.

Two ways to extend it:

- Set a longer per-hook `timeout` in the hook definition. Claude Code raises the shared budget to match, up to a **60-second ceiling** (CC 2.1.268)
- Set `CLAUDE_CODE_SESSIONEND_HOOKS_TIMEOUT_MS` (milliseconds). As of CC 2.1.268 this also extends SessionEnd hooks that declare no per-hook `timeout`; previously those were cancelled at 1.5 seconds regardless. The environment variable is not in the official settings reference

Keep SessionEnd cleanup short. A hook that needs more than a second or two of work is better off handing it to a detached process. On a self-hosted runner, though, a SessionEnd hook that passes its time limit on some Linux hosts also has the background programs it started ended (CC 2.1.333), so there the hook must finish in time or move the work to the runner's post-session hook.

**SessionEnd fixes (CC 2.1.333-2.1.334).** SessionEnd hooks of plugins loaded from a zip file no longer fail at exit with "Plugin directory does not exist" (CC 2.1.333). A cloud session's worker no longer skips SessionEnd hooks when its session is archived (CC 2.1.334).

**Exit with background commands (CC 2.1.300).** SessionEnd hooks now run reliably when the user exits while a background command is still running; before CC 2.1.300 they were sometimes skipped. Exit also force-kills background commands still running 1.5 seconds after being asked to stop, so a cleanup hook should not expect a session's background processes to still be alive when it runs.

**Matchers:** `clear`, `resume`, `logout`, `prompt_input_exit`, `other`
**Hook types:** Command, HTTP, MCP tool — this event is dispatched outside the conversation loop, so prompt and agent hooks cannot run on it.

---

### Setup (CC 2.1.263)

**When:** A repository setup run. The hidden CLI flags `--init` and `--init-only` fire it with `trigger: "init"`; `--maintenance` fires it with `trigger: "maintenance"`. A normal `claude` launch does not fire it — use SessionStart for per-session initialization.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "hook_event_name": "Setup",
  "trigger": "init|maintenance"
}
```

**Output:**

```json
{
  "hookSpecificOutput": {
    "hookEventName": "Setup",
    "additionalContext": "string (optional)"
  }
}
```

Exit code 0 returns `additionalContext` to Claude. Exit code 2 shows stderr to the user only and does not block.

**Use cases:** Install project dependencies on `--init`, refresh generated artifacts or caches on `--maintenance`, report repository state into the session.

**Read-only config folder (CC 2.1.354):** these hooks run when the config folder is read-only; before CC 2.1.354 they were skipped (see SessionStart).

**Matchers:** `init`, `maintenance` (matches on `trigger`)
**Hook types:** Command, MCP tool — HTTP hooks are skipped for this event, and prompt and agent hooks have no conversation context to run in. An `mcp_tool` hook is accepted in config but never runs here: Setup fires before MCP servers are available, so it is always skipped with `no MCP client context`.

---

## User Input

### UserPromptSubmit

**When:** User submits a prompt, before Claude processes it.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "permission_mode": "string",
  "hook_event_name": "UserPromptSubmit",
  "prompt": "string (the user's input)",
  "attachments": "array (CC 2.1.348: images and documents sent with the prompt)"
}
```

- `attachments` (CC 2.1.348): the images and documents sent with the prompt, with a file path for each image, so a hook can inspect a pasted image on disk. The official hooks docs: "On v2.1.348 or later, they receive an `attachments` array for images and documents sent with the prompt". Read the element fields defensively and treat the array as absent on older versions.

**Output:**

```json
{
  "decision": "block",
  "reason": "string (shown to user when blocking)",
  "continue": true,
  "stopReason": "string (optional)",
  "hookSpecificOutput": {
    "hookEventName": "UserPromptSubmit",
    "additionalContext": "string (optional)"
  }
}
```

**Runs before expansion (CC 2.1.299).** When the prompt invokes a skill or custom slash command, UserPromptSubmit runs first and gets the line as typed, before the skill or command expands and before UserPromptExpansion fires. A UserPromptSubmit hook that blocks the prompt therefore also stops the skill's or command's embedded shell commands (the `[BANG]` lines) from running. Before CC 2.1.299 expansion, and those shell commands, came first.

**Skill-scoped UserPromptSubmit (CC 2.1.299).** A `UserPromptSubmit` hook declared in a skill's own frontmatter first runs on the prompt after the one that invokes the skill; it never sees the invoking prompt.

**Matchers:** Not supported (matcher field is silently ignored). Before CC 2.1.334, `/hooks` showed no hooks for an event whose plugin hooks set a matcher it does not take; it now lists them.
**Hook types:** Command, HTTP, MCP tool, Prompt, Agent

---

### UserPromptExpansion (CC 2.1.263)

**When:** A user-typed slash command or MCP prompt expands into a prompt, before Claude processes the expansion.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "permission_mode": "string",
  "hook_event_name": "UserPromptExpansion",
  "expansion_type": "slash_command|mcp_prompt",
  "command_name": "string",
  "command_args": "string",
  "command_source": "string (optional)",
  "prompt": "string (the expanded prompt)"
}
```

**Output:**

```json
{
  "decision": "block",
  "reason": "string (shown to user when blocking)",
  "hookSpecificOutput": {
    "hookEventName": "UserPromptExpansion",
    "additionalContext": "string (optional)",
    "suppressOriginalPrompt": false
  }
}
```

- `suppressOriginalPrompt`: when `decision` is `"block"`, omits the original prompt from the block message.
- Exit code 0 with plain stdout injects that text as `additionalContext`. Exit code 2 blocks the expansion and shows stderr to the user only.

**Ordering:** UserPromptSubmit runs before this event (CC 2.1.299). A UserPromptSubmit block stops the prompt before any expansion, so UserPromptExpansion does not fire and the command's embedded shell commands do not run.

**Use cases:** Gate which slash commands may run, add repository context to a command before Claude sees it, audit MCP prompt usage.

**Matchers:** Command name (matches on `command_name`)
**Hook types:** Command, HTTP, MCP tool, Prompt, Agent

---

## Tool Lifecycle

### PreToolUse

**When:** After Claude creates tool parameters, before execution.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "permission_mode": "string",
  "hook_event_name": "PreToolUse",
  "tool_name": "string",
  "tool_input": {
    "command": "string (Bash)",
    "file_path": "string (Write/Edit/Read)",
    "old_string": "string (Edit)",
    "new_string": "string (Edit)",
    "content": "string (Write)",
    "pattern": "string (Glob/Grep)",
    "url": "string (WebFetch)",
    "query": "string (WebSearch)",
    "prompt": "string (Agent)"
  },
  "tool_use_id": "string",
  "model": "string (CC 2.1.345, model ID)",
  "context_window": {
    "context_window_size": "number (CC 2.1.345)"
  }
}
```

`tool_input` fields vary by tool. The above shows common fields; MCP tools have server-defined inputs.

**`model` and `context_window` (CC 2.1.345).** Tool, permission, and Stop hooks receive the session's `model` and `context_window.context_window_size`. Changelog (2.1.345): "Added `model` and `context_window.context_window_size` to what tool, permission and Stop hooks receive". The schemas here show them on PreToolUse, PermissionRequest, PostToolUse, and Stop; the changelog does not list the events one by one, and the official hooks page lists `model` only for SessionStart. Treat both fields as optional so a hook still runs on older versions.

> **CC 2.1.88:** The `file_path` field for Write, Edit, and Read tools now provides **absolute paths**.

**Output:**

```json
{
  "hookSpecificOutput": {
    "hookEventName": "PreToolUse",
    "permissionDecision": "allow|deny|ask|defer",
    "permissionDecisionReason": "string (optional)",
    "updatedInput": {
      "command": "string (modified tool input)"
    },
    "additionalContext": "string (optional)"
  }
}
```

- `permissionDecision`: `"allow"` approves without prompting, `"deny"` blocks execution, `"ask"` shows permission dialog, `"defer"` pauses execution. An `"allow"` does not skip the prompt for file reads from network (UNC) paths (CC 2.1.292 security fix); auto mode does not skip it either.
- `permissionDecisionReason`: Explanation logged for the decision
- `updatedInput`: Replaces the tool's input: return the complete input object with your changes applied. For `AskUserQuestion` tool calls, return `updatedInput` alongside `permissionDecision: "allow"` to provide answers programmatically (CC 2.1.85), enabling headless integrations that collect answers via their own UI. Permission rules and safety checks apply to the rewritten input (CC 2.1.290 fixed cases where some were skipped), so `updatedInput` cannot move a call past a deny rule. Since CC 2.1.300 the input is validated against the tool's schema, like Claude's own input: unknown keys are dropped silently, and input the tool rejects denies the call; a partial object missing required fields is rejected and the call is denied. PermissionRequest `updatedInput` is validated the same way.
- **Plan mode (CC 2.1.299):** an `"allow"` no longer lets a write (an MCP tool's, a file's, or a shell command's) run in plan mode. Before CC 2.1.299 such a write ran.
- `additionalContext`: Injected into Claude's context for this tool call. `<system-reminder>` tags in it are escaped (CC 2.1.292)

**Defer pattern (CC 2.1.89):** Return `permissionDecision: "defer"` to pause tool execution in headless sessions. The session can be resumed later with `-p --resume`. Use `defer` when you need external approval or want to batch decisions for later processing. If the deferred call's MCP server is missing when the session resumes, `claude -p --resume` exits 1 since CC 2.1.319; before that the deferred call was lost, so a CI flow that resumes deferred MCP calls should keep the server configured and check the exit code. Since CC 2.1.328 a host can set `CLAUDE_CODE_DISABLE_DEFERRED_TOOL_RESUME` to stop `claude -p --resume` and `--continue` from running a call a hook deferred, so a hook that relies on `defer` followed by a resume may never see the call run.

**Several hooks answering (CC 2.1.326).** When more than one hook answers a tool call, a PreToolUse hook's `updatedInput` is kept in more cases, so the rewrite now runs where it used to be dropped.

**Deprecated fields:** Top-level `decision: "approve|block"` still works but `hookSpecificOutput.permissionDecision` takes precedence.

**`updatedInput` under auto mode (CC 2.1.287, CC 2.1.340, CC 2.1.353).** The auto-mode classifier reviews the input the model wrote. From CC 2.1.287, when a hook rewrote it, the review covered different input from what would run, so the classifier gave no verdict; Claude retried once, and if the call was denied again, Claude stopped and told the user that a PreToolUse hook (or a mod) rewrites the call and that they could turn it off or leave auto mode. CC 2.1.340 fixed auto mode refusing many actions a hook had changed, and CC 2.1.353 fixed auto mode refusing a call once, so that Claude had to send it again, after a hook changed that call or an earlier one in the same reply. Since CC 2.1.339 Claude Code warns about hooks that edit tool input after auto mode's built-in safety check ends. Auto mode is the default starting mode for most interactive sessions with no configured permission mode (CC 2.1.284-2.1.285); since CC 2.1.302, `claude -p` and Agent SDK sessions on third-party providers, with telemetry off, or on a fresh install start in `default` mode instead. See `advanced.md` (PreToolUse Decision Control) before shipping an `updatedInput` hook.

**Fails closed on matching errors (CC 2.1.288).** If matching the hook against a call fails, or the tool's input cannot be serialized to JSON, the call is blocked. Before CC 2.1.288 the hook was skipped and the call went ahead. The same applies to PermissionRequest.

**Managed deny ends the turn (CC 2.1.296).** A PreToolUse hook in managed settings that denies a call with `"continue": false`, or a managed `prompt` hook that blocks one, now ends the turn as well as refusing the call. Before CC 2.1.296 the call was refused but the turn went on.

**Monitor commands (CC 2.1.314).** A PreToolUse or PermissionRequest hook with a `Bash` matcher (including `Bash|PowerShell`, `^Bash$`, or `Bash.*`) also runs on shell commands Claude starts with the Monitor tool. It can `deny` or `ask`, but its `allow` and `updatedInput` have no effect on those commands. Before CC 2.1.314 such a hook did not run for Monitor commands at all, so a Bash guard could be bypassed through Monitor. To allow or rewrite a Monitor command, use a matcher that includes Monitor (`Bash|Monitor`, `.*`, or none) and name Monitor in `if`, as in `Monitor(tail *)`. A `Bash` matcher does not run for a Monitor WebSocket watch, and a PostToolUse hook with a `Bash` matcher does not run for Monitor. See `advanced.md` (Declarative `if` Field).

**Frontmatter hooks under auto mode (CC 2.1.345).** Auto mode ignores approvals from hooks declared in a skill's, command's, or agent's frontmatter: their `allow` has no effect, and the classifier or a permission prompt decides. Hooks in settings files and plugins can still approve. The same applies to PermissionRequest. A guard that must approve calls under auto mode, the default starting mode for interactive sessions, belongs in a plugin's `hooks/hooks.json` or in settings.

**Cowork cloud sessions under auto mode (CC 2.1.314).** There, a hook's `allow` of an MCP tool call counts as no answer: the auto-mode classifier or a permission prompt decides. A hook cannot pre-approve an MCP call in that environment.

**`allow` followed by a permission-check error (CC 2.1.323).** When a hook returns `allow` and the tool's own permission check then fails with an error, Claude Code decides the call as if no hook had answered: rules, the mode, and a prompt settle it. An `allow` is therefore not a guarantee that the call runs unprompted.

**`ask` alongside other hooks (CC 2.1.321).** A PreToolUse `ask` is no longer lost when another hook's `defer` finishes first and cannot be honored; the `ask` stands. Apps that embed Claude Code now receive the other hook's `ask` reason when both their own PreToolUse hook and another hook asked (the SDK initialize response reports this as `other_hook_ask_outranks_host`). Before CC 2.1.321 the host saw its own reason instead.

**`mcp_tool` answers over 16 MiB (CC 2.1.321).** A PreToolUse `mcp_tool` hook on a stdio or HTTP MCP server whose answer is larger than 16 MiB now refuses the tool call. Before CC 2.1.321 such a hook was skipped and the call went on unguarded. Keep an `mcp_tool` hook's answer small; return a decision and a short reason, not the data the decision was based on.

**Matchers:** Tool names. Supports regex: `"Write|Edit"`, `"mcp__.*__delete.*"`. A claude.ai connector's tools can also be matched by the connector's terminal name, such as `mcp__claude_ai_Slack`; Claude Desktop ignored such matchers before CC 2.1.319 (see `advanced.md`, Event-Specific Matchers)
**Hook types:** Command, HTTP, MCP tool, Prompt, Agent

---

### PreSkillShellCommand (CC 2.1.332)

**When:** A skill or command is loading and is about to run one of its inline shell commands (the `[BANG]`+backtick form). PreToolUse does not fire for these commands. The event fires for the commands that pass the permission check, so it can log or refuse them.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "permission_mode": "string",
  "hook_event_name": "PreSkillShellCommand",
  "tool_name": "Bash|PowerShell",
  "tool_input": {
    "command": "string (the inline command)"
  },
  "tool_use_id": "string",
  "command_name": "string (the skill or command being loaded)",
  "command_source": "string (where that skill or command is defined)",
  "invoked_by": "string"
}
```

The field list comes from the official hooks reference; it does not enumerate the values of `command_source` or `invoked_by`.

**Output:** Same format as PreToolUse.

```json
{
  "hookSpecificOutput": {
    "hookEventName": "PreSkillShellCommand",
    "permissionDecision": "deny",
    "permissionDecisionReason": "string (optional)"
  }
}
```

- To refuse the command, exit 2, return `permissionDecision: "deny"`, or return top-level `"decision": "block"`. The command does not run, but the skill or command still loads.
- `ask`, `defer`, and any `updatedInput` are treated as `deny`. The hook cannot rewrite an inline command or hand it to the user.

**Compatibility (CC 2.1.331 and older).** A settings file that names `PreSkillShellCommand` opens a dialog at start on CC 2.1.331 and older. The changelog words this for settings files and does not say whether a plugin's `hooks/hooks.json` triggers the same dialog; a plugin whose users may run older clients should leave the event out until they are on CC 2.1.332 or later.

**Use cases:** Audit-log every inline command a skill runs, refuse inline commands from untrusted skill sources, enforce the same Bash policy on skill loading that a PreToolUse guard enforces on tool calls.

**Matchers:** Tool names, `Bash|PowerShell` (the shell that runs the inline command)
**Hook types:** Command, HTTP, MCP tool, Prompt, Agent — the official hooks reference lists only command, HTTP, and `mcp_tool` hooks; the CC 2.1.332 binary dispatches the event with a conversation, so config also accepts prompt and agent hooks.

---

### PermissionRequest

**When:** A permission dialog is about to be shown to the user.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "permission_mode": "string",
  "hook_event_name": "PermissionRequest",
  "tool_name": "string",
  "tool_input": {},
  "permission_suggestions": [
    {
      "type": "addRules|replaceRules|removeRules|setMode|addDirectories|removeDirectories",
      "rules": [],
      "behavior": "allow|deny|ask",
      "destination": "session|localSettings|projectSettings|userSettings",
      "mode": "string (optional)"
    }
  ],
  "model": "string (CC 2.1.345)",
  "context_window": {
    "context_window_size": "number (CC 2.1.345)"
  }
}
```

- `permission_suggestions`: The "always allow" options that would normally be shown to the user in the permission dialog

**Output:**

```json
{
  "hookSpecificOutput": {
    "hookEventName": "PermissionRequest",
    "decision": {
      "behavior": "allow|deny",
      "updatedInput": {},
      "updatedPermissions": [
        {
          "type": "addRules|replaceRules",
          "rules": [],
          "destination": "session|localSettings|projectSettings|userSettings"
        }
      ],
      "message": "string (deny only)",
      "interrupt": false
    }
  }
}
```

- `behavior`: `"allow"` approves, `"deny"` rejects
- `updatedInput`: Modify tool parameters (allow only)
- `updatedPermissions`: Apply permission changes so user isn't prompted again (allow only)
- `message`: Reason for denial, shown to user (deny only)
- `interrupt`: If true, stops Claude entirely (deny only)

**Difference from PreToolUse:** PreToolUse runs before every tool execution regardless of permission status. PermissionRequest runs only when a permission decision is needed — the point at which a dialog would be shown in an interactive session.

**Headless (CC 2.1.268):** PermissionRequest hooks fire in `--print` / `-p` mode. They were previously skipped there. A headless run has no dialog to show, so the hook's own `behavior` decision settles the call — which makes PermissionRequest a usable policy point for CI plugins, not an interactive-only event.

**Known issues:** `additionalContext` is parsed but silently dropped ([anthropics/claude-code#28035](https://github.com/anthropics/claude-code/issues/28035)) — it works in PreToolUse but not here. Race condition where the dialog may briefly show despite returning "allow" ([#12176](https://github.com/anthropics/claude-code/issues/12176)).

**Agent hooks do not run here (CC 2.1.280).** An agent hook answers ok or not ok and cannot return the `allow`/`deny` decision above, so Claude Code refuses to run one on this event. It fails with `agent-type hooks are not supported for PermissionRequest events (an agent hook answers ok or not ok, and cannot return the allow / deny decision a permission request needs). Use a command- or http-type hook instead.` The changelog does not say whether prompt hooks are affected.

**Fails closed on matching errors (CC 2.1.288).** As with PreToolUse, a call is blocked when matching a PermissionRequest hook fails or the tool's input cannot be serialized to JSON. Before CC 2.1.288 the hook was skipped.

**Rewritten input that fails the permission check (CC 2.1.323).** When a PermissionRequest hook returns `updatedInput` and the tool's permission check then fails on the rewritten input, Claude Code asks again, or refuses the call where nobody can answer (for example in `-p` runs). The hook's `allow` does not carry over to input the check rejects.

**Matchers:** Tool names (same as PreToolUse)
**Hook types:** Command, HTTP, MCP tool, Prompt, Agent — an agent hook is accepted in config but fails at run time (CC 2.1.280, see above); use a command or HTTP hook for permission decisions.

---

### PermissionDenied

**When:** After auto mode classifier denies a tool call (CC 2.1.88).

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "permission_mode": "string",
  "hook_event_name": "PermissionDenied",
  "tool_name": "string",
  "tool_input": {}
}
```

**Output:**

```json
{
  "hookSpecificOutput": {
    "hookEventName": "PermissionDenied",
    "retry": true
  }
}
```

- `retry`: If `true`, tells Claude it may make the refused call again. Since CC 2.1.331 the message is conditional: Claude makes the call again only if the user asked for that call. Per the official hooks docs, `retry: true` is ignored when the classifier gave no verdict.

**Difference from PermissionRequest:** PermissionRequest fires when a dialog is about to show; PermissionDenied fires after auto mode has already denied the operation.

**Matchers:** Tool names (same as PreToolUse)
**Hook types:** Command, HTTP, MCP tool, Prompt, Agent

---

### PostToolUse

**When:** After tool execution succeeds.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "permission_mode": "string",
  "hook_event_name": "PostToolUse",
  "tool_name": "string",
  "tool_input": {},
  "tool_response": "any (tool's return value)",
  "tool_use_id": "string",
  "duration_ms": "number (CC 2.1.119, how long the tool execution took)",
  "model": "string (CC 2.1.345)",
  "context_window": {
    "context_window_size": "number (CC 2.1.345)"
  }
}
```

> **CC 2.1.119:** PostToolUse and PostToolUseFailure hooks now include a `duration_ms` field in the input, showing how long the tool execution took. Useful for performance monitoring hooks.

**Output:**

```json
{
  "decision": "block",
  "reason": "string (when blocking)",
  "hookSpecificOutput": {
    "hookEventName": "PostToolUse",
    "additionalContext": "string (optional)",
    "updatedToolOutput": "any (CC 2.1.121, any tool)",
    "updatedMCPToolOutput": "any (MCP tools only, legacy)"
  }
}
```

- `updatedToolOutput`: Replace tool output for **any** tool (CC 2.1.121). Use this for general tool output modification.
- `updatedMCPToolOutput`: Replace tool output for **MCP tools only** (legacy, still works). Prefer `updatedToolOutput` for new hooks. Before CC 2.1.296, PostToolUse hooks in managed settings did not apply it in some sessions.

**Rewrites the tool cannot use (CC 2.1.334).** When a managed `PostToolUse` hook's rewrite does not fit what the tool can use, Claude gets an error that says so instead of the rewrite. Return the tool's own output shape to keep the rewrite applied.

**Failed calls stay failed (CC 2.1.354).** When a managed `PostToolUse` hook rewrites the output of a failed tool call through `updatedToolOutput` or `updatedMCPToolOutput`, the call stays an error, so the hook cannot turn it into a success. The changelog names managed hooks only.

**Results that cannot be replaced (CC 2.1.321-2.1.323).** In Cowork cloud sessions, a PostToolUse hook can no longer replace the answer to `AskUserQuestion` or the plan in `ExitPlanMode`'s result; Claude reads the originals (CC 2.1.321). In cloud scheduled tasks, a PostToolUse hook from the user's own settings can no longer replace the plan in `ExitPlanMode`'s result (CC 2.1.323). A hook that rewrites those results elsewhere should not assume the rewrite applies in these environments.

**Continue on block (CC 2.1.139):** PostToolUse hooks support a `continueOnBlock` option on the hook entry. When set and the hook returns `decision: "block"`, the rejection reason is fed back to Claude as context instead of stopping execution entirely. This lets the hook provide corrective feedback while letting Claude continue working.

```json
{
  "type": "command",
  "command": "bash \"${CLAUDE_PLUGIN_ROOT}/scripts/check-style.sh\"",
  "continueOnBlock": true
}
```

**After an interrupt (CC 2.1.319).** PostToolUse hooks now run on a tool call that finishes after a new message interrupts the turn, with up to 10 seconds to finish. Per the official hooks docs, which key the user pressed decides what happens:

- **`Ctrl+Enter`** ends the turn while the tool runs. When the tool finishes, PostToolUse hooks run on its result with a 10-second window; a command hook still running after 10 seconds is killed, whatever its `timeout`.
- **`Enter`** queues the message without interrupting the turn, so the hooks keep their usual `timeout`.
- **`Esc`** cancels the hooks at once.

A PostToolUse hook that must finish longer work after an interrupt should run with `async: true`, which means it cannot block or rewrite the result. Before CC 2.1.319, PostToolUse did not run on calls that finished after an interrupt.

**Commands moved to the background (CC 2.1.349, CC 2.1.352).** When a Bash command, such as one with `sleep`, moves to the background, PostToolUse hooks get little or no output from it (CC 2.1.349), and since CC 2.1.352 they see an empty success with no output. A hook that checks a command's output cannot rely on it for such calls. `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1` avoids this but turns off all background tasks.

**Managed hooks and refused calls (CC 2.1.328).** PostToolUse hooks from managed settings no longer fire for calls that were refused before they ran, so they write no log entry, rewrite, block, or stop for those calls. PostToolBatch receives most of those calls, and does not mark them as refused. A managed audit hook should not count on PostToolUse to see refused calls.

**Read's PDF page images (CC 2.1.335).** When Read returns page images from a PDF, a hook or script that needs them must read them while the call and the PostToolUse hooks it waits for are running, not later. Changelog (2.1.335): "Changed Read's PDF page images: hooks and scripts should read them while the call and the `PostToolUse` hooks it waits for run, not later".

**Windows cloud sessions (CC 2.1.337).** In a Windows cloud session, approving a tool through that session's consent prompt replaces some PreToolUse hooks and skips their PostToolUse hooks. Local deny rules still apply. The source is the bundled prompt text for CC 2.1.337 ("approval replaces some before-action hooks and skips their after-action hooks"). The official docs do not describe it and do not say which hooks are replaced. A hook pair that expects a PostToolUse after every PreToolUse it allowed should not rely on that pairing there.

**Matchers:** Tool names (same as PreToolUse)
**Hook types:** Command, HTTP, MCP tool, Prompt, Agent

---

### PostToolUseFailure

**When:** After tool execution fails.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "permission_mode": "string",
  "hook_event_name": "PostToolUseFailure",
  "tool_name": "string",
  "tool_input": {},
  "tool_use_id": "string",
  "error": "string (error message)",
  "is_interrupt": false,
  "duration_ms": "number (CC 2.1.119, how long the tool ran before failing)"
}
```

**Output:**

```json
{
  "hookSpecificOutput": {
    "hookEventName": "PostToolUseFailure",
    "additionalContext": "string (optional)"
  }
}
```

**Matchers:** Tool names (same as PreToolUse)
**Hook types:** Command, HTTP, MCP tool, Prompt, Agent

---

### PostToolBatch (CC 2.1.263)

**When:** Once after every tool call in a batch has resolved, before the next model request. PostToolUse fires per tool and may run concurrently for parallel tool calls; PostToolBatch fires exactly once with the full batch.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "permission_mode": "string",
  "hook_event_name": "PostToolBatch",
  "tool_calls": [
    {
      "tool_name": "string",
      "tool_input": {},
      "tool_use_id": "string",
      "tool_response": "any (optional)"
    }
  ]
}
```

**Output:**

```json
{
  "hookSpecificOutput": {
    "hookEventName": "PostToolBatch",
    "additionalContext": "string (optional)"
  }
}
```

`additionalContext` is injected once for the whole batch. Exit code 2 stops the agentic loop, with stderr shown to the user only. A block decision is discarded when the turn has already ended without a further model request. Since CC 2.1.328, `tool_calls` includes most calls that were refused before they ran, without marking them as refused, while managed PostToolUse hooks no longer fire for those calls.

**Use cases:** Run a single lint or type-check pass after a batch of edits, summarize a batch of reads into one context injection, halt a runaway loop after a batch fails.

**Matchers:** Not supported
**Hook types:** Command, HTTP, MCP tool, Prompt, Agent

---

## Turn Control

### Stop

**When:** Main agent finishes responding (not fired on user interrupt). A turn that an interrupt ends fires [Interrupt](#interrupt-cc-21335) instead (CC 2.1.335).

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "permission_mode": "string",
  "hook_event_name": "Stop",
  "stop_hook_active": true,
  "last_assistant_message": "string",
  "background_tasks": [
    {
      "id": "string",
      "type": "string (friendly task-type label: shell, subagent, monitor, workflow)",
      "status": "string",
      "description": "string (capped at 1000 chars)",
      "command": "string (optional, shell tasks only)",
      "agent_type": "string (optional, subagent tasks only)",
      "server": "string (optional, monitor/MCP tasks only)",
      "tool": "string (optional, monitor/MCP tasks only)",
      "name": "string (optional, workflow tasks only)"
    }
  ],
  "session_crons": [
    {
      "id": "string",
      "schedule": "string (cron expression, e.g. \"0 9 * * 1-5\")",
      "recurring": true,
      "prompt": "string (submitted when the cron fires, capped at 1000 chars)"
    }
  ],
  "model": "string (CC 2.1.345)",
  "context_window": {
    "context_window_size": "number (CC 2.1.345)"
  }
}
```

- `stop_hook_active`: Whether a Stop hook is currently processing (prevents infinite recursion)
- `model` and `context_window.context_window_size` (CC 2.1.345): the session's model and context window size; see PreToolUse
- `background_tasks` (optional): in-flight background work — running, pending, or backgrounded — registered in this session. It lets a hook tell "the session is done" apart from "the session is paused waiting for background work to wake it". The array is empty when nothing is in flight. Values capped at 1000 characters carry an in-string `… [+N chars]` marker. Since CC 2.1.329 a Monitor's script is listed with `type: "monitor"`; before that it appeared as `shell`.
- `session_crons` (optional): session-scoped cron tasks (CronCreate, ScheduleWakeup, `/loop`) that will wake this session later. Empty when none are scheduled. `recurring` is `false` for one-shot wakeups whose `schedule` encodes a single fire time, and `true` for tasks that re-fire on every match.

**Output:**

```json
{
  "decision": "block",
  "reason": "string (required when blocking -- fed back to Claude as instructions)"
}
```

When `decision` is `"block"`, Claude receives `reason` as feedback and attempts another turn.

**Additional context return (CC 2.1.163):** Stop and SubagentStop hooks can return `hookSpecificOutput.additionalContext` to inject context into Claude's next turn without blocking:

```json
{
  "hookSpecificOutput": {
    "hookEventName": "Stop",
    "additionalContext": "Remember to update the documentation after this change."
  }
}
```

**Impossible response (CC 2.1.143):** Stop condition evaluators can return a third response shape for conditions that can never be satisfied:

```json
{
  "ok": false,
  "impossible": true,
  "reason": "The required API endpoint does not exist in this codebase"
}
```

Use `impossible` when the goal is self-contradictory, requires a missing capability, or the assistant has exhausted all approaches. The evaluator independently verifies impossibility rather than trusting the assistant's self-assessment.

**Block cap (CC 2.1.143):** Stop hooks have an 8-block safety cap. Turns end with a warning after 8 consecutive blocks to prevent infinite loops. Override with the `CLAUDE_CODE_STOP_HOOK_BLOCK_CAP` environment variable if needed. Since CC 2.1.333 the same cap, and the same variable, also stop an `asyncRewake` hook from waking Claude more than 8 times in a row (see `advanced.md`, asyncRewake). Since CC 2.1.353 the cap also limits SubagentStop blocks of a subagent that reports through `SubagentHandback` (see SubagentStop).

**Matchers:** Not supported.
**Hook types:** Command, HTTP, MCP tool, Prompt, Agent

---

### StopFailure

**When:** Turn ends due to an API error (rate limit, auth failure, billing, server error).

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "hook_event_name": "StopFailure",
  "error": "string (error category)",
  "error_details": "string (optional, detailed error message)",
  "last_assistant_message": "string"
}
```

**Output:** Ignored. This is an observability-only event. Output and exit codes have no effect.

StopFailure covers turns that an API error ends. A turn that a person, another session, or the system stops fires [Interrupt](#interrupt-cc-21335) (CC 2.1.335).

**Matchers:** `rate_limit`, `authentication_failed`, `billing_error`, `invalid_request`, `server_error`, `max_output_tokens`, `unknown`
**Hook types:** Command, HTTP, MCP tool — this event is dispatched without a live conversation, so prompt and agent hooks cannot run on it.

---

### Interrupt (CC 2.1.335)

**When:** An interrupt ends the main conversation's turn. It fires once per interrupted turn. It does not fire where the work goes on by itself or when Claude Code is exiting. Stop does not fire for these turns, so Interrupt is the event that sees them. Changelog (2.1.335): "Added an `Interrupt` hook event that fires when a turn is interrupted and says whether a person, another session or the system stopped it".

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "hook_event_name": "Interrupt",
  "source": "user | session | system",
  "reason": "stop | permission_denied | rewind | other",
  "via": "terminal | client (optional)"
}
```

- `source`: who stopped the turn. `user` is a person, and also any client request or denial that does not say who sent it, such as an SDK program's `interrupt()`. `session` is another session's Claude. `system` is a PermissionRequest hook, a plugin, a permission check, or an app or service that says it acted by itself.
- `reason`: what ended the turn. `stop` is a Stop (Esc, Ctrl+C, or an interrupt request), `permission_denied` is a denied permission, `rewind` is a return to an earlier message or to edit the prompt, and `other` is anything else.
- `via` (optional): how the stop arrived, where that is known. `terminal` is this terminal; `client` is a request from an app, a phone, an SDK program, or a service.

The official hooks reference does not document this event yet. The field names, values, and descriptions above were read from the CC 2.1.337 binary's hook input schema and match `InterruptHookInput` in the vendored mod types (`../../mod-development/vendor/types/claude-code.d.ts`). Those types build it on the common base input, where `permission_mode` and `effort` are optional; whether a live Interrupt input carries them was not confirmed. The binary also skips the event inside subagents, and gives the dispatch a 30-second timeout. How that timeout combines with a hook's own `timeout` is not confirmed.

**Output:** Ignored. Interrupt is an observability event: output and exit codes have no effect, so it cannot restart or continue the turn.

**Use cases:** Log who or what stopped a turn, tell a person's Esc apart from a permission denial or a rewind, alert when another session or an automated check keeps stopping work.

**Matchers:** `source` values: `user`, `session`, `system`
**Hook types:** Command, HTTP, MCP tool — this event is dispatched without a live conversation, so prompt and agent hooks cannot run on it.

---

## Subagents

### SubagentStart

**When:** A subagent is spawned via the Agent tool.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "hook_event_name": "SubagentStart",
  "agent_id": "string",
  "agent_type": "string"
}
```

**Output:**

```json
{
  "hookSpecificOutput": {
    "hookEventName": "SubagentStart",
    "additionalContext": "string (optional, injected into subagent context)"
  }
}
```

**Matchers:** Agent type names (`Bash`, `Explore`, `Plan`, or custom agent names from plugins)
**Hook types:** Command, HTTP, MCP tool — this event is dispatched without conversation context, so prompt and agent hooks cannot run on it.

---

### SubagentStop

**When:** A subagent finishes responding.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "permission_mode": "string",
  "hook_event_name": "SubagentStop",
  "stop_hook_active": true,
  "agent_id": "string",
  "agent_type": "string",
  "agent_transcript_path": "string (path to subagent's transcript)",
  "last_assistant_message": "string",
  "background_tasks": [],
  "session_crons": []
}
```

- `background_tasks` and `session_crons` (both optional): same shape and meaning as on Stop — in-flight background work and session-scoped cron wakeups, each empty when there are none.

**Output:**

```json
{
  "decision": "block",
  "reason": "string (required when blocking -- fed back to subagent)"
}
```

Same semantics as Stop: blocking causes the subagent to continue working with `reason` as feedback.

**Note:** Stop hooks defined in a subagent context automatically convert to SubagentStop events.

**Runs once per subagent (CC 2.1.311):** A SubagentStop hook runs once, when the subagent finishes. Before CC 2.1.311 it ran about twice a minute for each running subagent. That was a bug, but keep handlers idempotent when supporting older versions.

**Subagents that report through `SubagentHandback` (CC 2.1.353):** A SubagentStop hook can block a subagent that ends by handing its report back through the `SubagentHandback` tool, up to `CLAUDE_CODE_STOP_HOOK_BLOCK_CAP` times (the Stop block cap). For such a subagent, `last_assistant_message` now holds the handback report. Before CC 2.1.353 the hook could not block it, and `last_assistant_message` held the subagent's closing text, not the delivered report; the official hooks page still describes that older behavior. A hook that checks the delivered result can read it from `last_assistant_message` on CC 2.1.353 and later.

**Structured output is excluded (CC 2.1.354):** A SubagentStop hook cannot block a subagent's structured output or read it in `last_assistant_message`. CC 2.1.353 allowed both, and CC 2.1.354 reverted it. To check structured output, use a PreToolUse hook with the matcher `StructuredOutput`.

**Empty agent type (CC 2.1.275):** A SubagentStop hook with a specific `matcher` fires only for subagents whose `agent_type` matches it. Before CC 2.1.275, such a hook also fired for every stopping subagent whose agent type was empty. To handle those subagents, register the hook with no matcher (or `*`) and branch on `agent_type` in the script.

**Matchers:** Agent type names (same as SubagentStart)
**Hook types:** Command, HTTP, MCP tool, Prompt, Agent

---

## Teams

### TeammateIdle

**When:** An agent team teammate is about to go idle. Since CC 2.1.290 it fires only for the teammate itself, not from the teammate's own subagents or forks. In Agent results, an in-process teammate's `agent_id` is now its agent ID, and its `name@team` address is in `teammate_id` (CC 2.1.290).

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "permission_mode": "string",
  "hook_event_name": "TeammateIdle",
  "teammate_name": "string",
  "team_name": "string"
}
```

**Output:** Two feedback mechanisms:

1. **Exit code 2:** Teammate receives stderr as feedback and continues working (does not go idle)
2. **JSON `{"continue": false, "stopReason": "..."}`:** Teammate stops entirely

Normal exit (code 0) with no blocking output allows the teammate to go idle.

**Matchers:** Not supported.
**Hook types:** Command, HTTP, MCP tool, Prompt, Agent

---

### TaskCreated (CC 2.1.263)

**When:** A task is being created, before it is registered.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "permission_mode": "string",
  "hook_event_name": "TaskCreated",
  "task_id": "string",
  "task_subject": "string",
  "task_description": "string (optional)",
  "teammate_name": "string (optional)",
  "team_name": "string (optional, deprecated — sessions have a single implicit team)"
}
```

**Output:** Exit code 2 prevents the task from being created and feeds stderr back to the model. Exit code 0 with no blocking output allows creation to proceed.

**Use cases:** Enforce a task-naming or description standard, reject tasks that duplicate existing work, log task creation to an external tracker.

**Matchers:** Not supported.
**Hook types:** Command, HTTP, MCP tool, Prompt, Agent

---

### TaskCompleted

**When:** A task is marked as completed (explicitly or at end-of-turn).

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "permission_mode": "string",
  "hook_event_name": "TaskCompleted",
  "task_id": "string",
  "task_subject": "string",
  "task_description": "string (optional)",
  "teammate_name": "string (optional)",
  "team_name": "string (optional)"
}
```

**Output:** Two feedback mechanisms (same as TeammateIdle):

1. **Exit code 2:** Task NOT marked complete. stderr fed back as feedback; agent continues working
2. **JSON `{"continue": false, "stopReason": "..."}`:** Teammate stops entirely. TaskCompleted ignores it when the `TaskUpdate` tool triggered the event

Normal exit allows the task completion to proceed.

**Updated subject and description (CC 2.1.334).** When one task update both changes the subject or description and completes the task, the hook gets the new `task_subject` and `task_description`; before CC 2.1.334 it got the old ones. Teammates reading the task got the same fix.

**Matchers:** Not supported.
**Hook types:** Command, HTTP, MCP tool, Prompt, Agent

---

## Context Management

### PreCompact

**When:** Before context compaction starts.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "hook_event_name": "PreCompact",
  "trigger": "manual|auto",
  "custom_instructions": "string (user-provided compaction instructions, if any)"
}
```

**Output:**

As of CC 2.1.105, PreCompact supports blocking compaction:

- Exit code 2 or `{"decision": "block"}` blocks compaction
- Use to preserve critical context when compaction would lose important state
- `additionalContext` injects information to be considered during compaction

**Subagent compaction (CC 2.1.323).** When a subagent's context compacts, the PreCompact input carries that subagent's `agent_id` and `agent_type` (see Base Input), and so do PostCompact and the SessionStart hook that runs after compaction (`source: "compact"`). Before CC 2.1.323 those fields were missing, so a compaction hook could not tell a subagent's compaction from the main session's. A hook that must work on older versions should treat a missing `agent_id` as "unknown", not as "main session".

**Output size (CC 2.1.314).** When a PreCompact hook exits 0 without blocking, its stdout becomes instructions for the compaction summary. Each hook's output is cut at 10,000 characters, with a marker appended. Before CC 2.1.314, very large output could make compaction fail or repeat. Keep a PreCompact hook's stdout under 10,000 characters. PreCompact ignores `systemMessage` and `continue`.

> **CC 2.1.88:** Added partial compaction capability. Claude Code can now compact only a portion of the conversation rather than the entire context, with a structured summary format and analysis process.

**Matchers:** `manual`, `auto`
**Hook types:** Command, HTTP, MCP tool — this event is dispatched outside the conversation loop, so prompt and agent hooks cannot run on it.

---

### PostCompact

**When:** After context compaction completes.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "hook_event_name": "PostCompact",
  "trigger": "manual|auto",
  "compact_summary": "string (the compaction result summary)"
}
```

When a subagent compacts, the input also carries its `agent_id` and `agent_type` (CC 2.1.323; see PreCompact).

**Output:** Observability only. No decision control.

Use to verify what survived compaction, log compaction results, or send alerts if critical context was lost.

**Matchers:** `manual`, `auto`
**Hook types:** Command, HTTP, MCP tool — this event is dispatched outside the conversation loop, so prompt and agent hooks cannot run on it.

---

## Configuration

### ConfigChange

**When:** A configuration file changes during a session.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "hook_event_name": "ConfigChange",
  "source": "user_settings|project_settings|local_settings|policy_settings|skills",
  "file_path": "string (optional, path to the changed file)"
}
```

**Output:**

```json
{
  "decision": "block",
  "reason": "string (when blocking)"
}
```

**Important:** Block decisions for `policy_settings` source are silently ignored. Policy changes cannot be blocked.

**No spurious firings from sandboxed Bash (CC 2.1.290).** On Linux, sandboxed Bash commands no longer run `ConfigChange` hooks or reload settings mid-command when `.claude/settings.json` or `.claude/settings.local.json` does not exist. A hook that saw `project_settings` or `local_settings` events with no real edit behind them will stop seeing those.

**Matchers:** `user_settings`, `project_settings`, `local_settings`, `policy_settings`, `skills`
**Hook types:** Command, HTTP, MCP tool — this event is dispatched outside the conversation loop, so prompt and agent hooks cannot run on it.

---

## Environment

### CwdChanged

**When:** The working directory changes during a session (e.g., Claude runs `cd`).

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "hook_event_name": "CwdChanged",
  "old_cwd": "string",
  "new_cwd": "string"
}
```

**Output:** Cannot block directory changes. Special capabilities:

- Supports `$CLAUDE_ENV_FILE` — write `export VAR=value` to persist env vars into subsequent Bash commands
- Can return a `watchPaths` array to dynamically update file monitoring

**`watchPaths` fixes (CC 2.1.334).** `watchPaths` returned by HTTP hooks on CwdChanged and FileChanged are honored; before CC 2.1.334 they were ignored, so only command hooks could set them. A slower hook from an earlier `cd` no longer replaces the paths a later one returned.

**Use case:** Reactive environment management with tools like direnv — reload env vars, activate project-specific toolchains, or run setup scripts on directory change.

**Read-only config folder (CC 2.1.354):** these hooks run when the config folder is read-only; before CC 2.1.354 they were skipped (see SessionStart).

**Matchers:** Not supported (fires on every directory change).
**Hook types:** Command, HTTP, MCP tool — this event is dispatched without a live conversation, so prompt and agent hooks cannot run on it.

---

### FileChanged

**When:** A watched file changes on disk.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "hook_event_name": "FileChanged",
  "file_path": "string (absolute)",
  "event": "change|add|unlink"
}
```

**Output:** Cannot block file changes. Special capabilities:

- Supports `$CLAUDE_ENV_FILE` for persisting environment variable changes
- Can return a `watchPaths` array to dynamically update monitored paths (from HTTP hooks too since CC 2.1.334; see CwdChanged)

**Watching fixes (CC 2.1.333).** FileChanged fires for each watched file when several watched files in the same folder did not exist at startup; before CC 2.1.333 it fired for only one of them. Watching a folder created after startup, or a missing path in a busy folder, no longer causes high CPU use.

**File modification budget-exceeded reminder (CC 2.1.124):** When a user or linter changes a file but the diff is omitted because other modified files exceeded the snippet budget, Claude receives a system reminder directing it to read the file if current content is needed. Hooks processing FileChanged events should be aware that detailed diff content may not always be available in Claude's context.

**Use case:** Reloading environment variables when config files change, triggering rebuilds on config modifications.

**Read-only config folder (CC 2.1.354):** these hooks run when the config folder is read-only; before CC 2.1.354 they were skipped (see SessionStart).

**Matchers:** Pipe-separated basenames (filenames without directory paths), e.g. `".envrc|.env"`.
**Hook types:** Command, HTTP, MCP tool — this event is dispatched without a live conversation, so prompt and agent hooks cannot run on it.

---

## Worktrees

### WorktreeCreate

**When:** A git worktree is created via `--worktree` flag or subagent with `isolation: "worktree"`.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "hook_event_name": "WorktreeCreate",
  "name": "string (worktree identifier)"
}
```

**Output:** The hook must return the **absolute path** to the created worktree directory.

- **Command hooks:** print the path on stdout. Exit code 0 succeeds using the printed path; non-zero exit code fails. This is the only command hook where stdout is a plain path string rather than JSON. Per the official hooks docs, Claude Code reads the last non-empty line of stdout; redirect any other output, such as that of `git worktree add` or a package manager, to stderr with `>&2`.
- **Real paths only (CC 2.1.325).** EnterWorktree refuses a returned path that goes through a symlink inside the project; print the resolved real path. Per the official hooks docs it also refuses an absolute path that contains `.` or `..` segments.
- **HTTP hooks:** return the path via `hookSpecificOutput.worktreePath`:

```json
{
  "hookSpecificOutput": {
    "hookEventName": "WorktreeCreate",
    "worktreePath": "/absolute/path/to/worktree"
  }
}
```

> **worktree.baseRef setting (CC 2.1.133):** The `worktree.baseRef` setting controls the base reference for new worktrees. Options are `fresh` (default, branch from `origin/<default-branch>`) and `head` (branch from current local HEAD). Hooks processing WorktreeCreate events can check this setting to understand the worktree's origin point.

**Plugin hooks and `--worktree` (CC 2.1.300).** Plugin WorktreeCreate and WorktreeRemove hooks run when Claude Code starts with `--worktree`; before CC 2.1.300 they did not. They still do not run under `--tmux`. Since CC 2.1.301, quitting asks before removing a worktree made by a WorktreeCreate hook when it may hold unpushed commits; before that it was removed without asking.

**Folders kept after a failed Remote Control start (CC 2.1.354).** When a Remote Control start fails, a returning session's worktree, including a folder from a WorktreeCreate hook, is no longer deleted. The hook can therefore meet a folder left from an earlier start, so handle an existing folder. If the hook then fails, back up and remove the folder.

**Matchers:** Not supported.
**Hook types:** Command, HTTP, MCP tool — this event is dispatched outside the conversation loop, so prompt and agent hooks cannot run on it.

---

### WorktreeRemove

**When:** A worktree is being removed (session exit or subagent finish).

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "hook_event_name": "WorktreeRemove",
  "worktree_path": "string (absolute path to worktree being removed)"
}
```

**Output:** Cleanup only. Output and exit code are ignored.

**Matchers:** Not supported.
**Hook types:** Command, HTTP, MCP tool — this event is dispatched outside the conversation loop, so prompt and agent hooks cannot run on it.

---

## MCP Elicitation

### Elicitation

**When:** An MCP server requests user input mid-task via the elicitation protocol.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "permission_mode": "string",
  "hook_event_name": "Elicitation",
  "mcp_server_name": "string",
  "message": "string (prompt from the MCP server)",
  "mode": "form|url (optional)",
  "url": "string (optional, for URL-mode elicitations)",
  "elicitation_id": "string (optional)",
  "requested_schema": {
    "type": "object",
    "properties": {},
    "required": []
  }
}
```

- `mode`: `"form"` for structured input, `"url"` for URL-based authentication flows
- `requested_schema`: JSON Schema describing what the MCP server expects back

**Output:**

```json
{
  "hookSpecificOutput": {
    "hookEventName": "Elicitation",
    "action": "accept|decline|cancel",
    "content": {
      "field_name": "value"
    }
  }
}
```

- `accept`: Provide response matching `requested_schema` via `content`
- `decline`: Reject the elicitation request
- `cancel`: Cancel the entire MCP operation

**`{"decision": "block"}` declines (CC 2.1.284).** A top-level `{"decision": "block"}` from an Elicitation or ElicitationResult hook declines the MCP elicitation, the same as exit code 2. Before CC 2.1.284 it was ignored. `hookSpecificOutput.action` stays the way to accept, decline, or cancel explicitly.

**Matchers:** MCP server name
**Hook types:** Command, HTTP, MCP tool — this event is dispatched outside the conversation loop, so prompt and agent hooks cannot run on it.

---

### ElicitationResult

**When:** After a user responds to an MCP elicitation, before the response is sent back to the MCP server.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "permission_mode": "string",
  "hook_event_name": "ElicitationResult",
  "mcp_server_name": "string",
  "elicitation_id": "string",
  "mode": "form|url",
  "action": "accept|decline|cancel",
  "content": {
    "field_name": "value"
  }
}
```

`elicitation_id`, `mode`, and `content` are optional.

**Output:**

```json
{
  "hookSpecificOutput": {
    "hookEventName": "ElicitationResult",
    "action": "accept|decline|cancel",
    "content": {
      "field_name": "overridden value"
    }
  }
}
```

- `accept` with `content`: Override the user's response
- `accept` without `content`: Pass through user's response unchanged
- `decline` or `cancel`: Reject or cancel the operation
- Top-level `{"decision": "block"}` declines the elicitation, as exit code 2 does (CC 2.1.284; ignored before)

**Matchers:** MCP server name
**Hook types:** Command, HTTP, MCP tool — this event is dispatched outside the conversation loop, so prompt and agent hooks cannot run on it.

---

## Notifications

### Notification

**When:** Claude Code sends a notification (permission prompt, idle prompt, auth event, elicitation dialog).

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "hook_event_name": "Notification",
  "message": "string",
  "title": "string (optional)",
  "notification_type": "string"
}
```

**Output:**

```json
{
  "hookSpecificOutput": {
    "hookEventName": "Notification",
    "additionalContext": "string (optional)"
  }
}
```

Observability only. No decision control.

**Background Agent Notifications (CC 2.1.198):** Added matchers for background agent lifecycle events — `agent_needs_input` (background agent is blocked waiting for user input) and `agent_completed` (background agent has finished its work). These enable hooks to respond when background agents reach completion or need attention, facilitating automated workflows and external alerting for background agent status.

**Desktop/VS Code fix (CC 2.1.233):** Fixed Notification hooks not firing for permission prompts under Desktop and VS Code environments. Plugin developers using the `permission_prompt` matcher should now see consistent behavior across all Claude Code interfaces (CLI, Desktop, VS Code).

**`idle_prompt` waits for background agents (CC 2.1.288):** `idle_prompt` notifications no longer fire while background agents are still running. Before CC 2.1.288 an idle hook could alert while work was still in progress.

**Matchers:** `permission_prompt`, `idle_prompt`, `auth_success`, `elicitation_dialog`, `agent_needs_input` (CC 2.1.198), `agent_completed` (CC 2.1.198)
**Hook types:** Command, HTTP, MCP tool — this event is dispatched without a live conversation, so prompt and agent hooks cannot run on it.

---

## Message Display

### MessageDisplay

**When:** While assistant message text streams (CC 2.1.152).

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "hook_event_name": "MessageDisplay",
  "turn_id": "string (UUID of the current turn)",
  "message_id": "string (UUID of the assistant message)",
  "index": "number (position of this delta in the message, from 0)",
  "final": "boolean (true on the message's last delta)",
  "delta": "string (the newly completed lines, not the whole text so far)"
}
```

**Output:**

```json
{
  "hookSpecificOutput": {
    "hookEventName": "MessageDisplay",
    "displayContent": "string (replacement text to display)"
  }
}
```

- `displayContent`: Replaces displayed text on screen. This is display-only — the transcript and what Claude sees retain the original text.

**Key limitations:**

- Cannot block operations (display-only hook)
- Matchers are not supported
- Does not affect what Claude sees or the transcript record
- Fires during streaming, may be called multiple times per message

**Use cases:** Custom message formatting or styling, redacting sensitive information from display, logging assistant output in real-time, observability and monitoring.

**Matchers:** Not supported
**Hook types:** Command, HTTP, MCP tool — this event is dispatched without a live conversation, so prompt and agent hooks cannot run on it.

---

## Directory Lifecycle

### DirectoryAdded (CC 2.1.219)

**When:** After a new directory is registered mid-session via `/add-dir` command or SDK `register_repo_root` requests.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "hook_event_name": "DirectoryAdded",
  "directory": "string (absolute path of the directory that was added)",
  "source": "slash_command|register_repo_root"
}
```

**Output:** Observability only. No decision control.

**Key behaviors:**

- Fires **after** the directory is successfully registered and sandbox is refreshed
- `source` is `slash_command` for `/add-dir` and `register_repo_root` for the SDK control request
- Useful for loading project-specific context, triggering workspace indexing, or notifying external systems of new project scope

**Use cases:**

- Automatically load CLAUDE.md or project configuration from newly added directories
- Trigger LSP server initialization for new workspaces
- Update monitoring or logging systems with new project scope
- Run initialization scripts for newly added project directories

**Matchers:** `slash_command`, `register_repo_root`
**Hook types:** Command, HTTP, MCP tool — this event is dispatched outside the conversation loop, so prompt and agent hooks cannot run on it.

---

## Model Switching

### PreModelSwitch (CC 2.1.251)

**When:** Before a model switch is executed (via `/model` command, settings change, or programmatic switch).

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "permission_mode": "string",
  "hook_event_name": "PreModelSwitch",
  "from_model": "string (resolved model ID before the switch)",
  "to_model": "string (resolved model ID after the switch)",
  "requested_model": "string or null (what was asked for, such as an alias; null for the default)",
  "source": "command|picker|sdk"
}
```

**Output:**

```json
{
  "hookSpecificOutput": {
    "hookEventName": "PreModelSwitch",
    "permissionDecision": "allow|deny|ask",
    "permissionDecisionReason": "string (optional, shown when denying or asking)"
  }
}
```

- `permissionDecision`: `"allow"` proceeds with the switch, `"deny"` cancels it, `"ask"` prompts the user for confirmation
- `permissionDecisionReason`: explanation for a deny or ask decision
- Exit code 2 or a top-level `"decision": "block"` also cancels the switch
- `additionalContext` is not accepted here. To add context after a switch, use PostModelSwitch

**Use cases:**

- Enforce model policies (e.g., require Opus for certain projects)
- Log model switching for compliance tracking
- Require confirmation before switching to expensive models

**Matchers:** Model names, tested against the name derived from `to_model`
**Hook types:** Command, HTTP, MCP tool — this event is dispatched without a live conversation, so prompt and agent hooks cannot run on it.

---

### PostModelSwitch (CC 2.1.251)

**When:** After a model switch completes successfully.

**Input:**

```json
{
  "session_id": "string",
  "transcript_path": "string",
  "cwd": "string",
  "permission_mode": "string",
  "hook_event_name": "PostModelSwitch",
  "from_model": "string (resolved model ID before the switch)",
  "to_model": "string (resolved model ID after the switch)",
  "requested_model": "string or null (what was asked for, such as an alias; null for the default)",
  "source": "command|picker|sdk|auto|resume"
}
```

**Output:** Observability only. No decision control.

**Key behaviors:**

- Fires only after successful model switches (not when PreModelSwitch blocks)
- Useful for logging, metrics, and post-switch context injection
- Can inject `additionalContext` to provide model-specific instructions

**Use cases:**

- Log model usage for cost tracking
- Send notifications when switching to specific models
- Update metrics or dashboards
- Inject model-specific context after switch

**Matchers:** Model names (previous or current)
**Hook types:** Command, HTTP, MCP tool — this event is dispatched without a live conversation, so prompt and agent hooks cannot run on it.

---

## SDK Parity Notes

The CLI supports all 35 events. The TypeScript SDK types all of them and the Python SDK does not, so an event that works in a `hooks.json` may have no type in the Python SDK.

**Python SDK** (`claude-agent-sdk`) types exactly 10, as the `HookEvent` union in `types.py`: PreToolUse, PostToolUse, PostToolUseFailure, UserPromptSubmit, Stop, SubagentStop, PreCompact, Notification, SubagentStart, PermissionRequest. The other 25 events are untyped there.

**TypeScript SDK** (`@anthropic-ai/claude-agent-sdk`) types all 35 events, as `HOOK_EVENTS` (checked in 0.3.358). An older package version may lack recent events; check its own type declarations.

**`onFailure: "block"` for SDK hook callbacks (CC 2.1.317).** An Agent SDK hook callback that fails (throws, returns nothing, or returns output that fails validation) normally lets the action go ahead. Setting `onFailure: "block"` on the matcher (`on_failure="block"` in Python) makes the failure block the action instead. It needs TypeScript Agent SDK 0.3.317+ or Python Agent SDK 0.2.177+, and hosts can check the initialize response's `hook_on_failure_supported` field. Stop, SubagentStop, TaskCompleted, and TeammateIdle ignore it. `onFailure` on command and HTTP hooks dates from CC 2.1.295; see `advanced.md` (onFailure).
