# Headless & CI Mode Plugin Compatibility

Plugins behave differently in headless mode (`claude -p`) versus interactive sessions. Understanding these differences is critical for building plugins that work reliably across all runtime contexts.

## Headless Mode Basics

Headless mode executes Claude Code as a single-shot command-line tool:

```bash
claude -p "Analyze this codebase for security issues" --allowedTools "Read,Grep,Glob"
```

### What Works in Headless Mode

- **Hooks:** Command hooks execute normally. Prompt hooks work for supported events.
- **MCP servers:** Start and connect as usual. Tools are available once a server has connected. `CLAUDE_CODE_MCP_STARTUP_WAIT_MS` (CC 2.1.274) bounds how long the first turn waits for connecting servers (`0` = don't wait). A server that is still connecting after that joins on a later turn, so keep plugin server startup fast or raise the wait in CI.
- **CLAUDE.md:** Project and user memory files load normally.
- **Agents:** Can be spawned via Task tool during execution.
- **Skills and custom commands (user-invoked):** Start the prompt with `/skill-name`, such as `claude -p "/my-plugin:review"`. Some built-in commands run headless too, including `claude -p "/reload-plugins"` (CC 2.1.260).
- **Skills (automatic use):** Any skill whose description matches the task can be used automatically, whatever `user-invocable` is set to. The description is always in context; the skill body loads only when the skill is invoked.

### What Does NOT Work in Headless Mode

- **Built-in commands that need the terminal interface:** Commands such as `/login` do not run in `-p` mode.
- **Interactive prompts:** `AskUserQuestion` tool is not available — there's no user to answer.

### Internal Errors Exit Non-Zero (CC 2.1.277)

A `claude -p` or Agent SDK session that hits an internal error now reports the error and exits with code 1. Before CC 2.1.277 it could hang with no result. CI steps can rely on the exit code to fail the job, but a job timeout is still worth keeping for older pinned versions.

### Skill and Command Prompt Failures Exit 1 (CC 2.1.346)

With text or JSON output, `claude -p` exits with status 1, not 0, when a skill or custom command cannot build its prompt, such as when one of its inline shell commands fails. A CI step that ran such a skill used to pass; check the exit code so a broken skill fails the job.

### Inline Shell Lines With Piped Arguments (CC 2.1.348)

In `claude -p` and piped runs, a skill's or command's `[BANG]` shell lines that use piped arguments, beyond one plain word, are left for Claude to run instead of running as the skill or command loads. Changelog (2.1.348): "pass arguments you trust in the prompt instead". A skill used in CI should not depend on such a line having run at load.

### Invoking Skills and Commands

Start the prompt with the skill or command name, or describe the task:

```bash
# Invoke a plugin skill or command by name
claude -p "/my-plugin:review"

# Or describe the task and let Claude pick the skill
claude -p "Review the codebase for code quality issues"
```

If the plugin's skill description matches the task, Claude can invoke the skill automatically and load its body, whatever `user-invocable` is set to. That field only hides the skill from the `/` menu and blocks `/name`; it does not change discovery or loading.

## Permission Control

### --allowedTools

Auto-approve specific tools without interactive prompts:

```bash
claude -p "Fix the bug" --allowedTools "Read,Write,Edit,Bash(git *)"
```

**Permission rule syntax:**

| Pattern                | Matches                                                      |
| ---------------------- | ------------------------------------------------------------ |
| `Read`                 | All Read tool calls                                          |
| `Bash(git *)`          | Bash commands starting with "git " (prefix match with space) |
| `mcp__*`               | All MCP tool calls                                           |
| `mcp__plugin_myplug_*` | Tools from a specific plugin's MCP server                    |
| `Write,Edit`           | Multiple tools (comma-separated)                             |

**Pass the list as one value (CC 2.1.333).** `--allowedTools` and `--tools` stop the launch on some lists given as several separate values. Put the whole list in one quoted, comma-separated value, as in the examples above: `--allowedTools "Read,Edit,Write"`, not `--allowedTools Read Edit Write`. A CI script that passed several values can fail to start after upgrading.

**Plugin design tip:** Document recommended `--allowedTools` values in your plugin README for CI usage.

### Default Permission Mode for Headless and SDK Sessions (CC 2.1.285, changed 2.1.302)

Since CC 2.1.302, `claude -p` and Agent SDK sessions with no permission mode start in `default` mode on third-party providers (Bedrock, Vertex, Foundry), with telemetry off, or on a fresh install. Pass `--permission-mode auto` to keep auto mode. From CC 2.1.285 until 2.1.302, `claude -p` and Python Agent SDK sessions on third-party providers or with telemetry off started in auto mode instead, so a CI job that ran unattended under auto on those versions now meets permission prompts it cannot answer. `CLAUDE_CODE_AUTO_MODE_MODEL` (CC 2.1.302) selects the model for the client-side auto mode classifier. A configured permission mode (`--permission-mode`, or `permissions.defaultMode` in settings) still takes precedence, so CI jobs that depend on a specific mode should set it explicitly. Under auto mode, a PreToolUse hook that rewrites a tool's input can leave the classifier with no verdict; see `../../hook-development/references/advanced.md`.

### --max-turns

Limit autonomous tool-use iterations to control cost and runtime:

```bash
claude -p "Run tests and fix failures" --allowedTools "Read,Edit,Bash" --max-turns 10
```

Each tool call counts as one turn. Without this limit, Claude may iterate indefinitely on complex tasks.

**Subagents do not extend a run (CC 2.1.304).** `--max-turns`, Stop, and ended input also end a run whose plugin spawns new subagents or re-runs a finished one. Before CC 2.1.304, a plugin could keep a headless run going past those limits that way. A plugin that relied on it to finish work in headless mode now stops at the limit; split the work into separate runs or raise `--max-turns`.

**Waiting for background subagents (CC 2.1.354).** Before CC 2.1.354, `claude -p` could exit before a background subagent reported back, when the subagent's Monitor or background command ended or it got a message just as it finished. It could also stop background subagents and workflows after 10 minutes while a scheduled wakeup still kept the run open. CI jobs that need a plugin's background subagent results should use CC 2.1.354 or later.

## Structured Output

### JSON Output

Get machine-readable responses:

```bash
claude -p "List all TODO comments" --output-format json
```

Returns:

```json
{
  "result": "Found 5 TODO comments...",
  "session_id": "abc123",
  "metadata": { ... }
}
```

### JSON Schema Validation

Enforce a specific output structure:

```bash
claude -p "Extract function signatures from auth.py" \
  --output-format json \
  --json-schema '{"type":"object","properties":{"functions":{"type":"array","items":{"type":"string"}}},"required":["functions"]}'
```

**Plugin design tip:** If your plugin provides analysis workflows, document example JSON schemas users can use for structured CI output.

**Structured output fixes (CC 2.1.354).** Before CC 2.1.354, `--json-schema` returned no structured output when `--agent` named an agent with a `tools` list, which is a common setup for plugin agents in CI. In CC 2.1.353, a run also reported success when the content filter stopped the reply. Since CC 2.1.354 it does not; workflow agents with a schema had the same fault.

## System Prompt Interaction

### --append-system-prompt

Add instructions alongside the default system prompt (and any loaded plugin content):

```bash
claude -p "Review code" --append-system-prompt "Focus on security vulnerabilities only"
```

Plugin skill content loads before system prompt overrides. The append adds to (not replaces) existing context.

### --system-prompt

Replace the default system prompt entirely:

```bash
claude -p "Analyze" --system-prompt "You are a security auditor..."
```

**Caution:** This replaces the default prompt but plugin content still loads. The interaction between `--system-prompt` and plugin skills may produce unexpected behavior.

### --system-prompt-snapshot off (CC 2.1.267)

Disable system prompt snapshotting to force fresh prompt rendering:

```bash
claude -p "Debug prompt behavior" --system-prompt-snapshot off
```

**Behavior:**

- By default, Claude Code caches/snapshots the system prompt for efficiency
- Setting `--system-prompt-snapshot off` forces the prompt to be re-rendered on each turn
- Useful for debugging when you suspect cached prompts are causing issues

**Use cases:**

- Debugging prompt-related issues where caching may mask changes
- Testing plugin or skill modifications without restarting Claude Code
- Verifying that prompt changes take effect immediately
- Troubleshooting when cached prompts may contain stale content

**Plugin author guidance:**

- Use this flag when debugging plugin skill content that doesn't seem to update
- Helpful during development when iterating on skill or agent system prompts
- Not recommended for production use due to performance overhead

## Session Management

### Continue Last Session

```bash
claude -p "What was the last change you made?" --continue
```

### Resume Specific Session

```bash
claude -p "Continue fixing the auth bug" --resume "$SESSION_ID"
```

Plugin state (hooks, MCP servers, skill context) reloads when resuming a session.

**Deferred tool calls (CC 2.1.328).** A host can set `CLAUDE_CODE_DISABLE_DEFERRED_TOOL_RESUME` to stop `claude -p --resume` and `--continue` from running a tool call that a PreToolUse hook deferred. A plugin whose CI flow relies on `defer` followed by a resume should say so in its README, since the deferred call never runs under that setting. See `../../hook-development/references/event-schemas.md` (PreToolUse, Defer pattern).

## Plugin Design Guidelines for CI Compatibility

### 1. Test in Headless Mode

```bash
# Test your plugin works in non-interactive mode
claude -p "Run the plugin's primary workflow" \
  --plugin-dir /path/to/plugin \
  --allowedTools "Read,Write,Edit,Bash"
```

### 2. Avoid Interactive-Only Patterns

- Don't rely on `AskUserQuestion` for critical workflows
- Provide sensible defaults when user input is unavailable
- Design hooks that work without user confirmation

### 3. Document CI Usage

Include a CI section in your plugin README:

```markdown
## CI/Headless Usage

This plugin works in headless mode. Example:

\`\`\`bash
claude -p "Run security audit" \
 --allowedTools "Read,Grep,Glob,Bash(npm \*)" \
 --max-turns 20 \
 --output-format json
\`\`\`
```

### 4. Supply userConfig Values Non-Interactively

`claude plugin install` never prompts for `userConfig` options. It succeeds with the options unset and prints `<N> userConfig option(s) not yet set — run /plugin configure <plugin> in Claude Code, or pass --config KEY=VALUE.`, which leaves a headless session with no `CLAUDE_PLUGIN_OPTION_*` variables at all. In CI, pass each option at install time:

```bash
claude plugin install my-plugin@my-marketplace \
  --config API_ENDPOINT=https://api.example.com \
  --config API_TOKEN="$MY_PLUGIN_TOKEN"
claude -p "Run security audit" --allowedTools "Read,Grep,Glob"
```

Options declared `sensitive: true` go to secure storage, so pass them from the CI secret store rather than committing them.

To set options after the install, use `claude plugin configure` (CC 2.1.285). Without flags it lists the plugin's options and which are unset, which makes a quick CI check. With `--values-stdin` it saves values read from stdin:

```bash
claude plugin configure my-plugin@my-marketplace --values-stdin < values.json
```

A bundled `.mcpb` MCP server's own settings take the `<server>.<key>=<value>` form of `--config` (CC 2.1.285). See `manifest-reference.md` (userConfig).

**Install command results (CC 2.1.330).** `claude plugin install --json` results carry `commandPrinted`, true when the plugin's install command wrote to stderr, and `commandFailed`, set when that command exited with an error, was killed, or timed out. A CI step can check `commandFailed` to catch a plugin whose install command broke. See `advanced-topics.md` (Machine-Readable Output).

### 5. Handle Missing Environment Gracefully

In CI environments, some tools or context may be unavailable:

- MCP servers may not have authentication tokens
- `userConfig` options may be unset, so `CLAUDE_PLUGIN_OPTION_*` variables are absent
- Git history may be shallow clones
- Environment variables may differ from local dev

Design hooks and skills to handle these cases without failing hard.

### 6. Cost-Conscious Design

CI runs can accumulate significant API costs. Help users control spending:

- Recommend `--max-turns` values for common workflows
- Use `haiku` model for simple analysis skills
- Document expected token usage for key workflows

## Subagent Forking in Headless Mode (CC 2.1.121, updated 2.1.302)

**Note (CC 2.1.302):** Fork subagents (`subagent_type: "fork"`) are on by default in `claude -p`, the Agent SDK, the desktop app, and VS Code, as they already were in the terminal. Before CC 2.1.302, headless and SDK sessions needed `CLAUDE_CODE_FORK_SUBAGENT=1` to offer them. The CC 2.1.232 change made forking the default in the terminal only. Set `CLAUDE_CODE_FORK_SUBAGENT=0` to turn forks off; `claude mcp serve` never offers them. As of CC 2.1.303 the official sub-agents docs still say fork mode is off in `-p` and the Agent SDK unless turned on; the changelog behavior is the current one.

```bash
# Turn fork subagents off for a CI run (CC 2.1.302+)
CLAUDE_CODE_FORK_SUBAGENT=0 claude -p "Run analysis with subagents"

# Turn them on explicitly on versions before CC 2.1.302
CLAUDE_CODE_FORK_SUBAGENT=1 claude -p "Run analysis with subagents"
```

**Nested Agent calls run in the foreground (CC 2.1.302).** In `claude -p`, the Agent SDK, the desktop app, and VS Code, a subagent's own Agent calls now run in the foreground by default. The main conversation's subagents still run in the background.

**Use cases:**

- CI pipelines that spawn specialized agents for parallel work
- Automated workflows requiring multi-agent coordination
- Testing agent-based plugins in headless environments

**Note:** Enabling subagent forking increases resource usage and may extend execution time. Use judiciously in cost-conscious CI environments.

## Subagent Text Forwarding (CC 2.1.211)

The `--forward-subagent-text` flag forwards subagent output text to the stream-json output:

```bash
claude -p "Run analysis with subagents" \
  --output-format stream-json \
  --forward-subagent-text
```

**Behavior:**

- Only applies to `--output-format stream-json` mode
- Forwards text output from background subagents to the main output stream
- Enables real-time visibility into subagent progress in CI pipelines
- Includes subagents spawned by a `context: fork` skill, and forked skills invoked by a subagent or another forked skill (CC 2.1.275; earlier versions dropped their messages)

**Use cases:**

- CI pipelines that need to log subagent activity in real time
- Debugging multi-agent workflows in headless environments
- Monitoring background agent progress without interactive terminal access

**Plugin design tip:** If your plugin spawns background agents, document that users can use `--forward-subagent-text` to capture subagent output in CI logs.

### `permission_denials` in stream-json (CC 2.1.269)

The result object emitted by `--output-format stream-json` carries a `permission_denials` array listing tool calls the permission layer refused. As of CC 2.1.269 it includes `Read`, `Edit`, and `Write` calls blocked by a **path-scoped deny rule**; those were previously omitted, so a CI run could report a clean result while silently skipping file operations.

Useful when validating that a plugin runs within its declared permissions — assert the array is empty, or inspect it to see which rule blocked what:

```bash
claude -p "run the plugin task" --output-format stream-json \
  | jq -s '.[] | select(.type == "result") | .permission_denials'
```

### `plugin_errors` in stream-json `system/init` (CC 2.1.283)

The `system/init` message at the start of a `--output-format stream-json` run carries a `plugin_errors` field. It lists plugins that failed to load or loaded only partially. Each entry has `plugin`, `type` (a failure kind such as `hook-load-failed`; treat an unrecognized value as a generic failure), and `message` (display text). Since CC 2.1.283, an entry for a `--plugin-dir` directory (or an SDK `plugins` entry) that did not load at all also carries `path`, naming that directory. The key is omitted when there are no errors.

Use it as a load check in plugin CI, failing when the array is non-empty:

```bash
claude -p "say ok" --plugin-dir ./plugins/my-plugin --output-format stream-json --verbose \
  | jq -s -e '[.[] | select(.type == "system" and .subtype == "init") | .plugin_errors // [] | length] | add == 0'
```

**Absence is not proof of a clean load.** Remote Control workers always omit the key. Treat a missing `plugin_errors` as "not reported", and confirm the plugin's components are present by other means (for example, the init message's `plugins` list, or a prompt that exercises a component).

## Remote Control Subagent Tool Call Streaming (CC 2.1.251)

Remote Control-connected clients now receive live streaming of subagent tool calls, extending the `--forward-subagent-text` capability to the Remote Control API:

**Behavior:**

- Subagent tool calls stream in real-time to connected Remote Control clients
- Extends visibility beyond text output to include tool invocations
- Enables remote monitoring dashboards to show subagent activity as it happens

**Use cases:**

- Remote monitoring of multi-agent workflows
- CI/CD dashboards that display live subagent tool calls
- Debugging distributed agent operations from a central location

**Plugin design tip:** If your plugin is designed for Remote Control environments, document that subagent activity is now fully visible to connected clients for improved observability.

## SDK Initialize Plugins Parameter (CC 2.1.261)

The SDK initialize request now supports loading session plugins directly, enabling programmatic plugin configuration without command-line expansion:

**Requirements:**

- Start Claude Code with `--await-initialize` flag
- Send plugins in the initialize request payload

**Behavior:**

- `plugins_applied` in the response reports which plugins were successfully loaded
- Does not work with repeated initialization calls or remote transports
- Supports MCP-discovery opt-out for controlled environments

**Use cases:**

- Programmatic control over which plugins load in SDK-driven sessions
- CI/CD pipelines that need to load specific plugin sets dynamically
- Custom integrations that manage plugin configuration at runtime

**Plugin author guidance:**

- If your plugin is primarily used via SDK integrations, document the initialize parameter approach
- Test plugin loading via both CLI (`--plugin-dir`) and SDK initialize paths
- Be aware that initialize-loaded plugins have the same capabilities as CLI-loaded ones

## Plugins Fetched on a Headless First Start (CC 2.1.335)

Plugins that Claude Code fetches during a headless first start (`-p`, Agent SDK) may not load until a later start or an SDK reload. Changelog (2.1.335): "Changed plugins fetched during a headless first start (`-p`, Agent SDK): they may not load until a later start or an SDK reload". A CI job that installs plugins and runs `claude -p` on a fresh machine should not assume the plugins are active in that first run. Run a warm-up start first, reload through the SDK, or use `--plugin-dir`, which loads from disk without a fetch. Check the `system/init` message's `plugin_errors` and plugin list to confirm what loaded.

## /reload-plugins in Headless Sessions (CC 2.1.260)

The `/reload-plugins` command is now available in headless sessions:

```bash
# In a headless context, the command can be invoked programmatically
claude -p "/reload-plugins"
```

**Use cases:**

- Hot-reloading plugins during long-running CI jobs
- Updating plugin configurations without restarting the session
- Testing plugin changes in automated environments

**Behavior:**

- Reloads all plugin configurations from disk
- Re-initializes MCP servers defined by plugins
- Preserves session state while refreshing plugin capabilities

**Note:** This was previously only available in interactive TUI mode.
