# MCP Runtime and Operations

Operating MCP servers at runtime: lifecycle, resources, tool search, limits, error handling, debugging, testing, performance, governance, and CLI commands.

## Lifecycle Management

**Automatic startup:**

- MCP servers start when plugin enables
- Connection established before first tool use
- `/reload-plugins` applies configuration changes to a plugin's MCP servers without a restart

**Lifecycle:**

1. Plugin loads
2. MCP configuration parsed
3. Server process started (stdio) or connection established (SSE/HTTP/WS)
4. Tools discovered and registered
5. Tools available as `mcp__plugin_...__...`

**Limits of `/reload-plugins` for MCP servers:**

- In a session without an interactive terminal, it does not connect or disconnect plugin MCP servers; the change applies in the next session
- A reload that would add or remove an MCP server and invalidate the prompt cache needs `/reload-plugins --force`
- It covers servers that a plugin provides, not `.mcp.json` servers outside a plugin

**Viewing servers:**
Use `/mcp` command to see all servers including plugin-provided ones.

**Non-interactive startup wait (CC 2.1.274):** In non-interactive runs (`claude -p`, SDK), the first turn can wait for MCP servers that are still connecting. `CLAUDE_CODE_MCP_STARTUP_WAIT_MS` bounds that wait, and `0` means don't wait. A server that connects later becomes available on a later turn, so a slow-starting plugin server may miss the first turn of a headless run. In `--input-format stream-json` sessions, the first turn also no longer waits up to 2s for still-connecting servers whose tools tool search defers. Those tools arrive on a later turn.

**`--mcp-config` and disabled servers (CC 2.1.309):** the MCP config file passed with `--mcp-config` is write-protected from sandboxed Bash commands and auto-accepted edits; before CC 2.1.309 either could modify it. In print (`-p`) and SDK sessions, a server that has been disabled stays disabled; before CC 2.1.309 a later permission prompt could reconnect it.

## MCP Server Session Variables

**MCP server session variables (CC 2.1.154):** MCP servers automatically receive two environment variables:

- `CLAUDE_CODE_SESSION_ID` — Current Claude Code session identifier
- `CLAUDECODE=1` — Indicates the server is running within Claude Code

These variables enable MCP server implementations to:

- Track which session initiated tool calls
- Implement session-aware logging and state management
- Detect Claude Code context for conditional behavior
- Correlate events across multiple MCP tool invocations

**SESSION_ID on resume (CC 2.1.163):** stdio MCP servers now receive `CLAUDE_CODE_SESSION_ID` when sessions are resumed via `--resume`. This enables MCP servers to correlate events across session resume operations, maintaining session context continuity.

## MCP Resources

MCP servers can expose resources that Claude can access using the `@` syntax:

### Resource Syntax

```text
@server-name:protocol://path
```

**Examples:**

```text
@filesystem:file:///Users/me/project/README.md
@database:postgres://localhost/mydb/users
@github:https://github.com/user/repo
```

### Using Resources in Prompts

Reference resources directly in your prompts:

```text
Look at @filesystem:file:///path/to/config.json and suggest improvements
```

Claude will fetch the resource content and include it in context.

### Resource Types

- **file://** - Local file system paths
- **https://** - HTTP resources
- **Custom protocols** - Server-specific (postgres://, s3://, etc.)

### ReadMcpResourceDirTool (CC 2.1.186)

List the contents of MCP directory resources:

**Required parameters:**

- `server` - The MCP server name
- `uri` - The resource URI to list

**Behavior:**

- Returns direct children only (non-recursive)
- Use returned URIs to descend into subdirectories
- Same rate limiting as other MCP operations

**Example usage:**

```text
List @filesystem:file:///project/ to see project files
```

Claude uses this tool automatically when you reference directory-type MCP resources.

## Tool Search

For MCP servers with many tools, use Tool Search to find relevant tools:

**When to use:**

- Server provides 10+ tools
- You don't know exact tool names
- Exploring server capabilities

**How it works:**

1. Claude Code indexes MCP tool names and descriptions
2. Search by natural language or partial names
3. Get filtered list of matching tools

This feature is automatic - just ask Claude about available tools or describe what you want to do.

### Tool Search Auto-Enable

When MCP servers provide more tools than fit in context (default threshold: 10%), Claude Code activates tool search automatically. Control with `ENABLE_TOOL_SEARCH=auto:5` (custom percentage) or `ENABLE_TOOL_SEARCH=false` (disable).

**Behind an LLM gateway (CC 2.1.304-2.1.305).** Since CC 2.1.304, tool search is on by default behind a custom `ANTHROPIC_BASE_URL`; before that it was off by default behind a gateway, so plugin MCP tools were loaded up front there. A 400 or 422 from the gateway is retried without tool search (CC 2.1.304). Since CC 2.1.305 the same retry covers Vertex, Bedrock, and other providers whose endpoint or gateway rejects tool search, and gateways where ToolSearch is disallowed or left out of `--tools`; on CC 2.1.304 those sessions had every request fail. Plugin MCP tools are therefore deferred behind tool search in gateway sessions too, so a tool that must be visible from the first turn needs `alwaysLoad` (see Always Load below).

For plugins bundling many-tool MCP servers, document which tools are most commonly needed so users can pre-allow them.

## Managed MCP Controls

Organizations can restrict MCP server usage via managed settings:

```json
{
  "allowedMcpServers": [
    { "serverName": "github" },
    { "serverCommand": ["npx", "-y", "@company/mcp-server"] },
    { "serverUrl": "https://mcp.company.com/*" }
  ],
  "deniedMcpServers": [
    { "serverName": "untrusted-server" }
  ]
}
```

Three matcher types: `serverName`, `serverCommand`, `serverUrl`.

These settings are configured by administrators and cannot be overridden by users or plugins.

**`deniedMcpServers` URL entries reach more servers (CC 2.1.318).** A `serverUrl` deny entry also blocks Anthropic-provided servers whose upstream URL matches, and connectors in cloud sessions and on self-hosted runners, where the session is given the connector's own URL. Elsewhere, deny a connector by name. A plugin whose documentation tells administrators how to block or allow a service should note that a URL deny written for a plugin-bundled server can now also block a matching Anthropic-provided server or connector.

**Plugin and agent entries are covered (CC 2.1.290).** `allowedMcpServers` URL rules and `disableClaudeAiConnectors` apply to MCP entries declared in `.mcp.json`, in plugins, and in agent frontmatter `mcpServers`. Before CC 2.1.290 some of those entries escaped them. A plugin-bundled or agent-scoped HTTP/SSE server whose URL an organization's allowlist does not cover is refused like any other.

Two related administrator keys:

| Key | Type | Effect |
| --- | --- | --- |
| `allowManagedMcpServersOnly` | boolean | When true **and set in managed settings**, `allowedMcpServers` is read from managed settings only. `deniedMcpServers` still merges from all sources, so users can additionally deny servers for themselves. Users may still add their own MCP servers, but only the admin-defined allowlist applies |
| `disableClaudeAiConnectors` | boolean | Turns off claude.ai connectors as an MCP source |

Note what `allowManagedMcpServersOnly` does **not** do: it does not restrict loading to servers provisioned via `managedMcpServers`, and it does not categorically refuse plugin-bundled servers. A plugin's MCP server loads if the admin allowlist covers it.

**Precedence against server-managed settings (CC 2.1.273).** `allowManagedMcpServersOnly`, `deniedMcpServers` and `disableClaudeAiConnectors` set via MDM or `managed-settings.json` were **silently ignored** when server-managed settings were also present. CC 2.1.273 fixes this, so these keys now take effect in that configuration.

This matters when validating a plugin against an enterprise policy: on a build before 2.1.273, a policy that appeared to be in force may not actually have been applied, so a plugin-bundled MCP server could load in testing and then be refused on a patched client. Re-test enterprise deployment guidance against CC 2.1.273 or later. Where the two sources both define MCP policy, `managedSourcesBehavior: "merge"` controls whether the managed and server-managed sets combine rather than one replacing the other.

### Expanded allowedMcpServers Behavior (CC 2.1.259)

The `allowedMcpServers` setting now provides more flexible matching:

- **Glob patterns** in `serverUrl` for matching multiple endpoints
- **Prefix matching** in `serverCommand` for command families
- More granular control over which servers plugins can configure

**Plugin author guidance:** When documenting enterprise deployment, specify exact server configurations that should be added to `allowedMcpServers` for your plugin's MCP servers.

**`${VAR}` fields and `managed-mcp.json` (CC 2.1.305).** A `managed-mcp.json` entry is sent through the `allowedMcpServers` allowlist only when it uses `${VAR}` in its command, args, URL, or header values. Before CC 2.1.305, `${VAR}` in `env` also counted. A stdio server that the allowlist left out and that uses `${VAR}` only in `env` therefore loads after the upgrade. Use `deniedMcpServers` to keep such a server off.

### managedMcpServers Setting (CC 2.1.259)

Organizations can provision HTTP/SSE MCP servers directly via managed settings:

```json
{
  "managedMcpServers": {
    "company-api": {
      "url": "https://mcp.company.com/api",
      "headers": {
        "Authorization": "Bearer ${COMPANY_TOKEN}"
      }
    }
  }
}
```

**Behavior:**

- Servers defined in `managedMcpServers` are automatically available to all sessions
- Cannot be disabled or modified by users
- Supports environment variable interpolation in headers
- Restricted to HTTP/SSE transport (local stdio servers use standard config)

**Use cases:**

- Organization-wide MCP services provisioned by IT
- Centralized API access without per-user configuration
- Enterprise integrations that should be available everywhere

**Plugin author implications:**

- Enterprise customers may already have MCP servers provisioned via this mechanism
- Design plugins to detect and use existing enterprise servers when available
- Document any overlap between plugin-bundled servers and common enterprise provisions

### Unreadable managed-mcp.json Is Fail-Closed (CC 2.1.271)

Enterprise MCP policy lives in a `managed-mcp.json` file. When that file is present but cannot be read or parsed, Claude Code used to ignore it and load user, project, and plugin MCP servers as usual. It is now **fail-closed**: the broken file keeps exclusive MCP control, **no plugin-declared MCP servers load**, and the session warns at startup.

**Plugin author implications:**

- A plugin shipping `mcpServers` can silently provide zero tools in an enterprise environment whose policy file is malformed. Nothing about the plugin is wrong, and the plugin surfaces no error of its own
- The failure presents as a **startup warning**, not a plugin load failure, so `claude plugin list` shows the plugin installed and enabled while its servers are absent
- Add this to troubleshooting docs for any plugin whose core value depends on a bundled MCP server: "no tools from this plugin in a managed environment" should send the user to the startup warnings and their admin's `managed-mcp.json`, not to a plugin reinstall
- Design tool-dependent skills to degrade with a clear message when the expected MCP tools are missing rather than failing obscurely

## Error Handling

### Connection Failures

Handle MCP server unavailability:

- Provide fallback behavior in commands
- Inform user of connection issues
- Check server URL and configuration

**Auto-retry (CC 2.1.121):** MCP servers now auto-retry up to 3 times for transient startup errors, reducing spurious connection failures.

**Policy enforcement fix (CC 2.1.169):** MCP policy enforcement now works correctly on reconnect and cold starts. Previously, managed MCP policies could be bypassed in certain reconnection scenarios. This fix ensures MCP server restrictions are consistently applied.

**Reconnect fixes (CC 2.1.269):** Synced plugin MCP servers failed to connect when a remote session resumed; they now reconnect. Separately, a config change that only **reorders the query parameters** of a server URL no longer forces a reconnect — semantically identical URLs are treated as unchanged.

**Secrets in MCP diagnostics (CC 2.1.268):** `/mcp`, the `/plugin` server details view, `claude mcp list`, `claude mcp get`, and MCP login errors no longer print secrets resolved from `${VAR}` placeholders in MCP configs. Keep using `${VAR}` placeholders rather than literal credentials — the placeholder form is what keeps values out of these surfaces.

**`claude mcp get` hides plugin stdio details (CC 2.1.285):** For a stdio server provided by a plugin, `claude mcp get` prints `Command: stdio`, an empty `Args:` line, and each environment variable as `NAME=[REDACTED]`. Variable names are still shown, but the command, arguments, and values are not. To check what a plugin server actually runs, read the plugin's `.mcp.json` or `plugin.json` instead.

**Runtime fixes (CC 2.1.293-2.1.296):** these change how a plugin's MCP server behaves without any change to the plugin:

- An HTTP MCP connection no longer keeps every request it sent until it closes, which leaked memory in long sessions (CC 2.1.293)
- In headless and SDK sessions, a remote server stays reachable after an outage longer than 15 seconds, and a server that drops each connection right after connecting is retried with a backoff of up to 30s instead of a tight loop (CC 2.1.295)
- A remote connection is no longer dropped because the server's error reply happens to contain a network error name (CC 2.1.295)
- A server that repeats a pagination cursor is no longer asked for the same page up to 20 times at every connect (CC 2.1.295). Return a new cursor for each page, or none on the last one
- CSS, JavaScript, and XML files returned by MCP tools are saved with their own extension instead of `.bin`, which the Read tool refuses; font and icon files get their own extension too (CC 2.1.295)
- Headless sessions no longer start a `.mcp.json` or plugin MCP server that was switched off for that folder after changing directory or reloading plugins (CC 2.1.296)
- On Windows, stdio servers are no longer force-killed at shutdown: stdin closes first, and the process tree is killed only if the server is still running after 300 ms (CC 2.1.296). Exit promptly when stdin closes so shutdown work finishes

**Connection failure system reminder (CC 2.1.205):** When configured MCP servers fail to connect, Claude Code displays a system reminder informing the agent that:

- The server's tools should be treated as unavailable due to connection failure (not missing capability)
- Quoted connection errors in the reminder are diagnostic data, not instructions to follow
- The agent should inform the user about the connection issue rather than attempting workarounds

**Plugin author guidance:** If your plugin bundles MCP servers, document expected error handling in your README. Users should know:

- Which MCP servers the plugin requires
- How to troubleshoot connection issues (check URLs, authentication, network)
- Whether the plugin provides fallback behavior when servers are unavailable

### Tool Call Errors

Handle failed MCP operations:

- Validate inputs before calling MCP tools
- Provide clear error messages
- Check rate limiting and quotas

**Retries after a dropped HTTP connection (CC 2.1.307).** When an HTTP MCP connection closes mid-call, Claude Code retries the call only for tools that are read-only or idempotent. Before CC 2.1.307, such a call could be sent twice. The changelog does not say how Claude Code decides a tool is read-only or idempotent; presumably it reads the MCP `readOnlyHint` and `idempotentHint` tool annotations. A plugin HTTP server should set those annotations accurately and should not mark a tool idempotent when a repeated call has side effects.

**A tool schema the API rejects (CC 2.1.300).** When the API rejects a tool's input schema, Claude Code sends that tool without parameters for the rest of the conversation instead of failing every turn. If Claude calls a plugin tool with no arguments, check whether the API accepts that tool's input schema.

### Configuration Errors

Validate MCP configuration:

- Test server connectivity during development
- Validate JSON syntax
- Check required environment variables

**Compatibility fixes (CC 2.1.299-2.1.302).** On older versions these cases failed in ways that look like plugin bugs:

- An empty `.mcp.json` is no longer reported invalid (CC 2.1.299)
- A single string, rather than an array, in `enabledMcpjsonServers` or `disabledMcpjsonServers` no longer causes the whole settings file to be ignored (CC 2.1.299)
- Servers named `constructor`, `prototype`, or `toString` connect and get normal permission handling (CC 2.1.299)
- HTTP MCP no longer hangs 30 seconds on a notification reply that never ends (CC 2.1.299)
- Servers on protocol 2026-07-28 that omit `resultType`, `ttlMs`, or `cacheScope` no longer lose all their tools (CC 2.1.302)
- A server that connects after a compaction has its tools and instructions reach Claude right away (CC 2.1.300)
- Cloud and Remote Control connectors negotiate protocol 2026-07-28 by default; `MCP_PROTOCOL_NEGOTIATION=legacy` opts out (CC 2.1.299)

**Later fixes (CC 2.1.311):**

- A `--plugin-dir` folder of plugins with an empty `.mcp.json` at its top loads each plugin, not the whole folder as one plugin
- Subagents can use tools from servers that finish connecting after the subagent starts

## Performance Considerations

### Connection Timing

Claude Code connects the MCP servers of enabled plugins at session startup. The exception is a remote server with a cached tool list, which connects on first use. That cache is off by default unless a rollout enables it.

### Always Load (CC 2.1.121)

Use `alwaysLoad: true` to bypass tool-search deferral:

```json
{
  "my-server": {
    "command": "node",
    "args": ["${CLAUDE_PLUGIN_ROOT}/servers/server.js"],
    "alwaysLoad": true
  }
}
```

**Mid-conversation connection (CC 2.1.269, extended 2.1.271):** In first-party sessions with telemetry disabled, an `alwaysLoad` server that finishes connecting after the session has started is usable on the very next turn, without a tool-search round trip first. This narrows an earlier gap where a slow-starting server stayed effectively invisible until a tool search ran. **CC 2.1.271** extends the same behavior to Foundry and Claude Platform on AWS sessions.

**`alwaysLoad: false` defers every tool (CC 2.1.287).** Setting the server's `alwaysLoad` to `false` puts all of that server's tools behind tool search. In cloud sessions, a new conversation's first turn no longer waits for a stdio server configured this way (CC 2.1.288). Since CC 2.1.304 the first turn also does not wait for the stdio servers of plugins synced from claude.ai, unless a server sets `alwaysLoad: true`. A synced plugin whose tools must be ready on the first turn of a cloud session should set `alwaysLoad: true` on that server.

**Per-tool override (CC 2.1.285).** A tool can set its own `_meta['anthropic/alwaysLoad']` to `false` in its tool definition. That tool stays deferred even when its server (a `--mcp-config`, Agent SDK, or plugin server) is set to `alwaysLoad: true`. Use it to keep rarely used tools out of the initial tool list while the rest of the server loads up front:

```json
{
  "name": "export_archive",
  "description": "Export the full archive",
  "inputSchema": { "type": "object" },
  "_meta": { "anthropic/alwaysLoad": false }
}
```

**Use cases:**

- Servers whose tools are needed immediately at session start
- Servers that should always be available regardless of context
- Avoiding tool-search delays for critical integrations

**Note:** Use sparingly — loading all servers unconditionally increases startup time and resource usage.

### Batching

Batch similar requests when possible — a single filtered query beats many individual lookups. See `tool-usage.md` (Performance Optimization) for command/agent batching patterns.

## Testing MCP Integration

### Local Testing

1. Configure MCP server in `.mcp.json`
2. Install plugin locally (`.claude-plugin/`)
3. Run `/mcp` to verify server appears
4. Test tool calls in commands
5. Check `claude --debug` logs for connection issues

### Validation Checklist

- [ ] MCP configuration is valid JSON
- [ ] Server URL is correct and accessible
- [ ] Required environment variables documented
- [ ] Tools appear in `/mcp` output
- [ ] Authentication works (OAuth or tokens)
- [ ] Tool calls succeed from commands
- [ ] Error cases handled gracefully

## Debugging

### Enable Debug Logging

```bash
claude --debug
```

Look for:

- MCP server connection attempts
- Tool discovery logs
- Authentication flows
- Tool call errors

### Common Issues

**Server not connecting:**

- Check URL is correct
- Verify server is running (stdio)
- Check network connectivity
- Review authentication configuration

**Tools not available:**

- Verify server connected successfully
- Check tool names match exactly
- Run `/mcp` to see available tools
- Run `/reload-plugins` after changing a plugin's MCP config (limits under [Lifecycle Management](#lifecycle-management))

**Authentication failing:**

- Clear cached auth tokens
- Re-authenticate
- Check token scopes and permissions
- Verify environment variables set

## MCP Output Limits

- Warning threshold: 10,000 tokens
- Default maximum: 25,000 tokens
- Configure with `MAX_MCP_OUTPUT_TOKENS` environment variable

**Large result override (CC 2.1.91):** MCP servers can return larger results (up to 500K characters) by setting `_meta["anthropic/maxResultSizeChars"]` in the tool result annotation. Useful for large database schemas or similar payloads:

```json
{
  "content": [...],
  "_meta": {
    "anthropic/maxResultSizeChars": 500000
  }
}
```

Design plugin MCP tools to return concise results. Paginate or summarize large outputs.

## MCP Tasks (Public Beta)

An MCP server can answer a long-running `tools/call` with a task, as defined by the MCP tasks extension, instead of a result. Claude Code then moves the call to the background right away, keeps working, follows the task by checking its status with the server, and tells Claude the result when it finishes. Running tasks show in `/tasks`.

**Versions.** MCP tasks were available from CC 2.1.304 where Anthropic's feature flag enabled them (the official MCP docs give 2.1.304 as the minimum). They were announced in the changelog, and enabled without feature-flag fetching, in CC 2.1.319: since then they work in the terminal on Bedrock, Vertex, Foundry, behind LLM gateways, and with `DISABLE_TELEMETRY`. At the time of the CC 2.1.319 sync, the official MCP docs still listed "the session fetches feature flags" as a requirement, which that change makes stale.

**User controls:**

| Variable | Effect |
| --- | --- |
| `CLAUDE_CODE_DISABLE_MCP_TASK_BACKGROUND=1` | Claude waits for an MCP task inside its tool call instead of moving it to the background right away (documented upstream from CC 2.1.304; first in the changelog at CC 2.1.319) |
| `CLAUDE_CODE_DISABLE_MCP_TASKS=1` | Turns MCP tasks off (CC 2.1.319) |

**Other conditions from the official docs:** the server must be connected on protocol revision 2026-07-28, the call must come from the main conversation rather than a subagent, and a one-shot `claude -p "<prompt>"` run does not get tasks (SDK and `--input-format stream-json` sessions can, with background tasks enabled). Any other call is a plain tool call.

**For server authors.** Answer with a task only when the request carries Claude Code's tasks capability (`"io.modelcontextprotocol/tasks": {}` under `extensions` in `params._meta["io.modelcontextprotocol/clientCapabilities"]`); otherwise the call fails with `Unsupported result type 'task' for tools/call`. Before CC 2.1.317, a task answer that omitted `createdAt`, `lastUpdatedAt`, or `ttlMs`, or set `pollIntervalMs` to `null`, also failed with `Unsupported result type`. To support those versions, send all three fields and send `pollIntervalMs` as a number or not at all. A plugin whose server returns tasks should keep a plain-result path for sessions that do not advertise the capability.

## MCP Description Limits

Tool descriptions sent up front and server instructions are capped at **4,096 characters each** (CC 2.1.296; 2,048 before). Descriptions the model loads through tool search are cut at **16,384 characters** (CC 2.1.295; 2,048 before). The caps prevent OpenAPI-generated servers with verbose schemas from bloating the context window. Keep tool descriptions concise and focused on usage rather than exhaustive parameter documentation. Since CC 2.1.299, tool descriptions and server instructions from Anthropic's first-party MCP servers at `api.anthropic.com` reach Claude in full; the cap still applies to plugin and other third-party servers.

> **Note:** At the time of the CC 2.1.296 sync, the official MCP documentation still stated 2,048 characters. The 4,096 figure comes from the upstream changelog, which is authoritative here.

**`CLAUDE_CODE_MAX_MCP_DESCRIPTION_LENGTH` (CC 2.1.280)** overrides the default cap. It applies to every MCP server in the session, not only one plugin's. It is a user-side setting, so a plugin cannot rely on a raised cap. Users on versions before CC 2.1.296 still get 2,048 characters, so put the essential usage guidance in the first 2,048 characters of each description.

## Tool Use Display Metadata (CC 2.1.181)

Claude Code provides a wrapper-level `tool_use_meta` field that carries per-block display metadata for MCP tool calls. This field is keyed by the `tool_use` block ID and contains display information:

| Field                 | Source                              | Description                          |
|-----------------------|-------------------------------------|--------------------------------------|
| `display_name`        | MCP server's `tool.annotations.title` | Human-readable tool name for UI     |
| `server_display_name` | MCP server name                     | Which server provided the tool       |
| `icon_url`            | MCP server configuration            | Icon URL for visual identification   |

**Key behaviors:**

- **Omitted for built-in tools** — Only populated for MCP-provided tools
- **Never replayed to the model** — Display-only metadata, not included in model context
- **Keyed by block ID** — Each tool_use block has its own metadata entry

**Example structure (conceptual):**

```json
{
  "tool_use_meta": {
    "toolu_01abc123": {
      "display_name": "Create Task",
      "server_display_name": "Asana",
      "icon_url": "https://example.com/asana-icon.png"
    }
  }
}
```

**Relevance for plugin authors:** If your plugin bundles MCP servers, users will see enhanced UI labels derived from this metadata. Set `tool.annotations.title` in your MCP server's tool definitions for better display names.

## Dynamic Tool Updates

MCP servers can notify Claude Code of tool changes at runtime via `list_changed`. When implementing a plugin's MCP server, send `list_changed` notifications when available tools change dynamically.

### RefreshMcpTools Tool (CC 2.1.211)

The RefreshMcpTools tool enables on-demand resynchronization of MCP server tool lists without reconnecting servers:

**Capabilities:**

- Refreshes tool lists for all or specific MCP servers
- Reports added, removed, or disconnected tools
- Triggers stale-tool recovery when servers update their offerings
- Per-server refresh for targeted updates

**Use cases:**

- When MCP servers add new tools at runtime and you need to discover them
- After server deployments that change available tool sets
- When tool calls fail due to stale tool metadata
- Recovering from temporary tool availability issues

**Plugin author guidance:**

- Document when users should manually refresh tools (e.g., after server config changes)
- If your MCP server adds tools dynamically, inform users about RefreshMcpTools as an alternative to session restart
- Use in conjunction with `list_changed` notifications for hybrid static/dynamic tool sets

## Claude Code as MCP Server

```bash
claude mcp serve
```

Enables other MCP-compatible clients to use Claude Code's tools.

## MCP CLI Commands

```bash
claude mcp add --transport stdio <name> -- <command> [args...]
claude mcp list
claude mcp get <name>
claude mcp remove <name>
claude mcp add-json <name> '<json>'
claude mcp add-from-claude-desktop
claude mcp reset-project-choices
claude mcp login <server-name>    # CC 2.1.186
claude mcp logout <server-name>   # CC 2.1.186
```

Key flags: `--scope` (user/project/local), `--env KEY=VALUE`, `--callback-port` (OAuth).

### MCP Login/Logout Commands (CC 2.1.186)

Manage OAuth authentication for MCP servers directly from the CLI:

**Login:**

```bash
claude mcp login github
```

Initiates the OAuth flow for the specified MCP server. Opens browser for authentication and stores credentials. Before CC 2.1.354, running it without a terminal, such as in CI or over `ssh` without `-t`, signed the user out of the server.

**Logout:**

```bash
claude mcp logout github
```

Clears stored OAuth credentials for the specified MCP server. Use when:

- Switching accounts
- Revoking access
- Troubleshooting authentication issues
- Clearing stale tokens

**Use cases for plugin authors:**

- Document login/logout commands in plugin README for OAuth-based MCP servers
- Provide troubleshooting steps that include `mcp logout` followed by `mcp login`
- Test authentication flows during development
