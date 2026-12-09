# Hook Input Schemas

Comprehensive reference for all hook input schemas. Every hook receives JSON via stdin containing common fields plus event-specific fields.

## Common Fields (All Hooks)

Every hook receives these fields:

| Field             | Type   | Description                                                                   |
| ----------------- | ------ | ----------------------------------------------------------------------------- |
| `session_id`      | string | Unique session identifier                                                     |
| `transcript_path` | string | Path to conversation JSON                                                     |
| `cwd`             | string | Current working directory                                                     |
| `hook_event_name` | string | Event that triggered this hook                                                |
| `effort.level`    | string | Active effort level (CC 2.1.133). Also available as `$CLAUDE_EFFORT` env var. |

**Subagent effort after a model fallback (CC 2.1.333).** In a subagent, `effort.level` and `$CLAUDE_EFFORT` report the subagent's own effort level after a model fallback. Before CC 2.1.333 they reported the main conversation's level in that case.

`permission_mode` (string, the session's current permission mode) is present on most events but **not all** — it is absent from SessionStart and InstructionsLoaded. Read it defensively (`jq -r '.permission_mode // empty'`) rather than assuming it is there. See [event-schemas.md](event-schemas.md) for the per-event input blocks.

## Event-Specific Input Fields

### PreToolUse / PostToolUse / PostToolUseFailure / PermissionRequest

| Field                    | Type    | Events                                      | Description                                                                                                    |
| ------------------------ | ------- | ------------------------------------------- | -------------------------------------------------------------------------------------------------------------- |
| `tool_name`              | string  | All four                                    | Name of the tool                                                                                               |
| `tool_input`             | object  | All four                                    | Arguments sent to the tool (see tool schemas)                                                                  |
| `tool_response`          | any     | PostToolUse                                 | Tool's return value                                                                                            |
| `tool_use_id`            | string  | PreToolUse, PostToolUse, PostToolUseFailure | Unique tool use identifier; the same value in the Pre and Post events of one call, so hooks can correlate them |
| `error`                  | string  | PostToolUseFailure                          | Error message from the failed tool                                                                             |
| `is_interrupt`           | boolean | PostToolUseFailure                          | Whether failure was caused by user interrupt                                                                   |
| `permission_suggestions` | array   | PermissionRequest                           | Suggested permission decisions                                                                                 |
| `mcp_server`             | object  | All four                                    | The MCP server behind an `mcp__*` tool (optional)                                                              |

`mcp_server` (CC 2.1.274) is present only when the tool is an MCP tool. PermissionDenied carries it too. It is an object with two strings and, since CC 2.1.337, an optional flag:

- `name`: the server's config key as authored. This is untrusted text, so escape it before display.
- `source`: where the server's definition came from. Values include `sdk`, `plugin`, `user`, `project`, `local`, `dynamic`, `managed`, `enterprise`, `claudeai`, and `agent`. The set is open, so treat an unknown value as an unrecognized configured source, never as `sdk`.
- `built_in` (CC 2.1.337, optional, only `true`): only on tool hook inputs. Claude Desktop or the VS Code extension started this session and says that this server is its own. Some of these servers run commands or control the computer, so check `name` and `tool_name` too before allowing a call. A missing `built_in` means unknown, not "not built in": cloud sessions, most nested sessions, older versions, and some of the app's own servers leave it out.

A hook that trusts or blocks an MCP tool should key the decision on `source`, never on `name` or the `mcp__<server>__` prefix of `tool_name`, because any configuration can pick any server name. The field and its semantics were read from the CC 2.1.280 binary's hook input schemas; `built_in` was read from the CC 2.1.337 binary. Changelog (2.1.337): "Added `built_in` to the MCP server details that hooks receive: Claude Desktop sets it on its own servers, some of which run commands or control the computer".

### PreSkillShellCommand (CC 2.1.332)

| Field                | Type   | Description                                                       |
| -------------------- | ------ | ----------------------------------------------------------------- |
| `tool_name`          | string | Shell that runs the inline command, `Bash` or `PowerShell`; matcher field |
| `tool_input.command` | string | The inline shell command the skill or command is about to run     |
| `tool_use_id`        | string | Identifier for this command run                                   |
| `command_name`       | string | Name of the skill or command being loaded                         |
| `command_source`     | string | Where that skill or command is defined                            |
| `invoked_by`         | string | What invoked the skill or command                                 |

PreToolUse does not fire for these inline commands. Output and blocking rules are in `event-schemas.md` (PreSkillShellCommand).

### PostToolBatch

| Field        | Type  | Description                                                                                                |
| ------------ | ----- | ---------------------------------------------------------------------------------------------------------- |
| `tool_calls` | array | One entry per tool call in the batch: `tool_name`, `tool_input`, `tool_use_id`, `tool_response` (optional) |

### UserPromptSubmit

| Field    | Type   | Description                    |
| -------- | ------ | ------------------------------ |
| `prompt` | string | The user-submitted prompt text |

### UserPromptExpansion

| Field            | Type   | Description                                       |
| ---------------- | ------ | ------------------------------------------------- |
| `expansion_type` | string | `slash_command` or `mcp_prompt`                   |
| `command_name`   | string | Name of the command being expanded; matcher field |
| `command_args`   | string | Arguments typed after the command                 |
| `command_source` | string | Where the command is defined (optional)           |
| `prompt`         | string | The expanded prompt text                          |

### Stop / SubagentStop

| Field                   | Type    | Events       | Description                                     |
| ----------------------- | ------- | ------------ | ----------------------------------------------- |
| `stop_hook_active`      | boolean | Both         | Whether hook is already continuing (loop guard) |
| `background_tasks`      | array   | Both         | In-flight background work in this session       |
| `session_crons`         | array   | Both         | Cron tasks that will wake this session later    |
| `agent_id`              | string  | SubagentStop | Unique subagent identifier                      |
| `agent_type`            | string  | SubagentStop | Agent name                                      |
| `agent_transcript_path` | string  | SubagentStop | Path to subagent transcript                     |

`background_tasks` and `session_crons` are both optional and both empty when there is nothing to report. Together they let a hook tell "the session is done" apart from "the session is paused waiting for background work or a scheduled wakeup". Element fields for each are in `event-schemas.md` (Stop). Since CC 2.1.329 a Monitor's script appears in `background_tasks` with type `monitor`, not `shell`.

### Interrupt (CC 2.1.335)

| Field    | Type   | Description                                                                    |
| -------- | ------ | ------------------------------------------------------------------------------ |
| `source` | string | Who stopped the turn: `user`, `session`, or `system`; matcher field            |
| `reason` | string | What ended it: `stop`, `permission_denied`, `rewind`, or `other`               |
| `via`    | string | How the stop arrived, where known: `terminal` or `client` (optional)           |

Read from the CC 2.1.337 binary; the official hooks reference does not document the event yet. Value meanings are in `event-schemas.md` (Interrupt).

### SubagentStart

| Field        | Type   | Description                |
| ------------ | ------ | -------------------------- |
| `agent_id`   | string | Unique subagent identifier |
| `agent_type` | string | Agent name                 |

### SessionStart

| Field        | Type   | Description                                              |
| ------------ | ------ | -------------------------------------------------------- |
| `source`     | string | Matcher: `startup`, `resume`, `clear`, `compact`, `fork` |
| `model`      | string | Model identifier                                         |
| `agent_type` | string | If running as an agent (optional)                        |
| `agent_id`   | string | After a subagent compacts (`compact` source, CC 2.1.323) |

After a subagent's compaction, `agent_type` names that subagent's type.

### Setup

| Field     | Type   | Description                      |
| --------- | ------ | -------------------------------- |
| `trigger` | string | Matcher: `init` or `maintenance` |

### SessionEnd

| Field    | Type   | Description                                                       |
| -------- | ------ | ----------------------------------------------------------------- |
| `reason` | string | Values: `clear`, `resume`, `logout`, `prompt_input_exit`, `other` |

### PreCompact

| Field                 | Type   | Description                                |
| --------------------- | ------ | ------------------------------------------ |
| `trigger`             | string | `manual` or `auto`                         |
| `custom_instructions` | string | User instructions (manual) or empty (auto) |
| `agent_id`            | string | Subagent compactions only (CC 2.1.323)     |
| `agent_type`          | string | Subagent compactions only (CC 2.1.323)     |

PostCompact carries the same `agent_id` and `agent_type` when a subagent compacts (CC 2.1.323). Before CC 2.1.323 neither event received them.

### Notification

| Field               | Type   | Description                                                                                                                                |
| ------------------- | ------ | ------------------------------------------------------------------------------------------------------------------------------------------ |
| `message`           | string | Notification text                                                                                                                          |
| `title`             | string | Notification title (optional)                                                                                                              |
| `notification_type` | string | `permission_prompt`, `idle_prompt`, `auth_success`, `elicitation_dialog`, `agent_needs_input` (CC 2.1.198), `agent_completed` (CC 2.1.198) |

`idle_prompt` does not fire while background agents are still running (CC 2.1.288).

### TeammateIdle

| Field           | Type   | Description   |
| --------------- | ------ | ------------- |
| `teammate_name` | string | Teammate name |
| `team_name`     | string | Team name     |

### TaskCreated / TaskCompleted

| Field              | Type   | Description                 |
| ------------------ | ------ | --------------------------- |
| `task_id`          | string | Task identifier             |
| `task_subject`     | string | Task subject line           |
| `task_description` | string | Task description (optional) |
| `teammate_name`    | string | Teammate name (optional)    |
| `team_name`        | string | Team name (optional)        |

**Updated subject and description (CC 2.1.334).** When the same task update changes the subject or description and completes the task, TaskCompleted hooks get the new `task_subject` and `task_description`. Before CC 2.1.334 they got the old values.

## Tool Input Schemas (for PreToolUse/PostToolUse)

The `tool_input` object varies by tool. Common tool schemas:

> **CC 2.1.88:** The `file_path` field in PreToolUse/PostToolUse hooks for Write, Edit, and Read tools now provides **absolute paths**. Previously, paths could be relative. Hook scripts that process file paths should expect absolute paths.

> **CC 2.1.236 (Path-Sensitive Read-Before-Edit):** Claude Code's read-before-edit guidance is now path-sensitive. Files inside the current working directory no longer require a prior Read call before Edit or Write operations. However, files **outside** the working directory still require reading first to ensure the model has current content context. Hook developers should note this distinction when validating file modification patterns — blocking edits to files without prior reads is now only necessary for out-of-working-directory paths.

> **CC 2.1.267 (Bash Description Requirement):** The Bash tool's `description` parameter now requires **plain-language command summaries** rather than repeating command text, flags, or file paths. This is because users may not see the command itself in some display modes. Hook developers processing Bash tool input should note that descriptions are now expected to be human-readable explanations of what the command does, not technical command strings. Example: "List files in the project directory" rather than "ls -la /path/to/project".

| Tool         | `tool_input` Fields                                                                                                                                                                                                                                                                                                                                                                                  |
| ------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Bash         | `command` (string), `description` (string, required for clarity), `timeout` (number, optional), `run_in_background` (boolean, optional)                                                                                                                                                                                                                                                              |
| Write        | `file_path` (string), `content` (string)                                                                                                                                                                                                                                                                                                                                                             |
| Edit         | `file_path` (string), `old_string` (string), `new_string` (string), `replace_all` (boolean, optional)                                                                                                                                                                                                                                                                                                |
| Read         | `file_path` (string), `offset` (number, optional), `limit` (number, optional)                                                                                                                                                                                                                                                                                                                        |
| Glob         | `pattern` (string), `path` (string, optional)                                                                                                                                                                                                                                                                                                                                                        |
| Grep         | `pattern` (string), `path` (string, optional), `glob` (string, optional), `output_mode` (string, optional), `-i` (boolean, optional), `multiline` (boolean, optional)                                                                                                                                                                                                                                |
| WebFetch     | `url` (string), `prompt` (string), `offset` (number, optional, CC 2.1.290: where to resume reading page text past the first 100,000 characters)                                                                                                                                                                                                                                                      |
| WebSearch    | `query` (string), `allowed_domains` (array, optional), `blocked_domains` (array, optional)                                                                                                                                                                                                                                                                                                           |
| Agent        | `prompt` (string), `description` (string), `subagent_type` (string), `model` (string, optional), `effort` (string, optional, CC 2.1.292). Match it as `Agent`; `Task` is a legacy alias that only the permission-rule parser normalizes to `Agent`                                                                                                                                                   |
| Skill        | `skill` (string), `args` (string, optional)                                                                                                                                                                                                                                                                                                                                                          |
| NotebookEdit | `notebook_path` (string), `new_source` (string), `cell_id` (string, optional), `cell_number` (number, optional, deprecated), `cell_type` (string, optional), `edit_mode` (string, optional). **CC 2.1.162:** Editing uses `cell_id` from prior Read output; notebooks must be read before editing. Insert mode adds cells after the target cell or at the notebook start if no cell_id is specified. |

## Practical Example

Extracting fields in a bash hook script using `jq`:

```bash
#!/bin/bash
set -euo pipefail

# Read full input from stdin
input=$(cat)

# Extract common fields
session_id=$(echo "$input" | jq -r '.session_id')
hook_event=$(echo "$input" | jq -r '.hook_event_name')

# Extract tool-specific fields (PreToolUse/PostToolUse)
tool_name=$(echo "$input" | jq -r '.tool_name // empty')
file_path=$(echo "$input" | jq -r '.tool_input.file_path // empty')
command=$(echo "$input" | jq -r '.tool_input.command // empty')

# Example: block writes to sensitive paths
if [[ "$tool_name" == "Write" && "$file_path" == *".env"* ]]; then
  echo '{"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "deny", "permissionDecisionReason": "Cannot write to .env files"}}'
  exit 0
fi

# Allow by default
exit 0
```
