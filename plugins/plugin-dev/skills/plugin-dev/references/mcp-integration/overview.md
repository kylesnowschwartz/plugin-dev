
# MCP Integration for Claude Code Plugins

## Overview

Model Context Protocol (MCP) enables Claude Code plugins to integrate with external services and APIs by providing structured tool access. Use MCP integration to expose external service capabilities as tools within Claude Code.

**Key capabilities:**

- Connect to external services (databases, APIs, file systems)
- Provide 10+ related tools from a single service
- Handle OAuth and complex authentication flows
- Bundle MCP servers with plugins for automatic setup

This overview is a router. It covers the core concepts (scope, `.mcp.json` basics, server-type comparison, tool naming, environment variables, security, and workflow) and points to the topic's `references/` files and `examples/` for full detail. See the routing table at the end.

## MCP Scope System

MCP server configurations follow scope precedence: Local > Project > User.

| Scope   | File                                        | Shared in repo |
| ------- | ------------------------------------------- | -------------- |
| Local   | `~/.claude.json`, under the project's entry | No             |
| Project | `.mcp.json` at the project root             | Yes            |
| User    | `~/.claude.json`                            | No             |

Plugin-bundled MCP servers auto-start and interact with user/project MCP configs.

**Project approvals match the exact name (CC 2.1.323).** Approvals for project (`.mcp.json`) servers match the server's exact name. An approval entry written in another spelling of the name now asks again. A project that documents pre-approval settings for its servers should spell each server name exactly as `.mcp.json` does.

**Windows network shares (CC 2.1.354).** On Windows, project agents, commands, and `.mcp.json` files that link to a network share load once the folder is trusted.

### Reserved Server Names (CC 2.1.128)

The server name `workspace` is reserved by Claude Code. Do not use `"workspace"` as an MCP server name in plugin configurations — it will conflict with Claude Code's internal workspace server. The official MCP page also lists `claude-in-chrome`, `computer-use`, `Claude Preview`, and `Claude Browser` as reserved. Cloud and Remote Control sessions skip a connector with a reserved name at startup and, since CC 2.1.354, also when the connector list updates; rename the connector to use it.

**`anthropic-skills` lists no skills or prompts (CC 2.1.282).** An MCP server configured under the name `anthropic-skills` still exposes its tools, but Claude Code lists none of its skills or prompts. Rename the server to list them again. CC 2.1.282 applied the same rule to `claude-ai`, and CC 2.1.283 reverted that, so a `claude-ai` server lists its skills and prompts normally.

**Servers can provide skills (CC 2.1.332, generally available CC 2.1.353).** An MCP server's skills show as `server:skill` in the `/` menu. The changelog announces this as a beta in CC 2.1.332, and the official skills page says it requires v2.1.331 or later; since CC 2.1.353 it is generally available. On Bedrock, Vertex, Foundry, and other clouds, MCP skills load only when an admin sets `disableDirectMcpSkills` to `false` in managed settings, and never in `claude -p` (CC 2.1.347). MCP skills ignore many skill frontmatter fields, including `allowed-tools`, `hooks`, and `model`, and do not run inline `[BANG]` commands. Full list: `../skill-development/references/skill-loading-and-runtime.md` (Skills from MCP Servers).

## MCP Server Configuration Methods

Plugins can bundle MCP servers in two ways:

### Method 1: Dedicated .mcp.json (Recommended)

Create `.mcp.json` at plugin root:

```json
{
  "database-tools": {
    "command": "${CLAUDE_PLUGIN_ROOT}/servers/db-server",
    "args": ["--config", "${CLAUDE_PLUGIN_ROOT}/config.json"],
    "env": {
      "DB_URL": "${DB_URL}"
    }
  }
}
```

**Benefits:**

- Clear separation of concerns
- Easier to maintain
- Better for multiple servers

### Method 2: Inline in plugin.json

Add `mcpServers` field to plugin.json:

```json
{
  "name": "my-plugin",
  "version": "1.0.0",
  "mcpServers": {
    "plugin-api": {
      "command": "${CLAUDE_PLUGIN_ROOT}/servers/api-server",
      "args": ["--port", "8080"]
    }
  }
}
```

**Benefits:**

- Single configuration file
- Good for simple single-server plugins

## Discovering MCP Servers

Find existing MCP servers for your plugin using PulseMCP, the comprehensive MCP server directory with 6,800+ servers. The workflow: search PulseMCP (Tavily extract on `https://www.pulsemcp.com/servers?q=[keyword]`), evaluate by classification (official vs community), popularity, and relevance, fetch detail pages for GitHub links and config examples, then generate `.mcp.json`.

See `references/server-discovery.md` for detailed search instructions, URL patterns, and curated server recommendations by category.

## MCP Server Types

Claude Code supports four transport types. Pick by where the server runs and how it authenticates.

| Type  | Transport | Best For                              | Auth            |
| ----- | --------- | ------------------------------------- | --------------- |
| stdio | Process   | Local tools, custom servers           | Env vars        |
| SSE   | HTTP      | Legacy hosted servers (deprecated)    | OAuth / Headers |
| HTTP  | REST      | Hosted services, cloud APIs, backends | OAuth / Headers |
| ws    | WebSocket | Real-time, streaming                  | Tokens          |

- **stdio** executes a local MCP server as a child process (stdin/stdout). Use for file systems, local databases, custom scripts, and NPM-packaged servers bundled with the plugin.
- **SSE** connects to a hosted server over HTTP with server-sent events. The SSE transport is deprecated upstream; use HTTP for new servers and keep SSE only for servers that do not offer HTTP yet.
- **HTTP** connects to a remote MCP endpoint. Claude Code runs the OAuth 2.0 flow (with PKCE) automatically for HTTP servers, or the server can take headers/tokens instead. This is the recommended transport for hosted and cloud services.
- **ws** connects over WebSocket for real-time bidirectional streaming and push notifications.

**No `"type": "sdk"` servers in plugins (CC 2.1.274).** The official MCP docs also list `sdk`, an in-process server, but only an SDK host application can register one. An `sdk` entry in `.mcp.json`, `plugin.json` `mcpServers`, settings, or an agent file's `mcpServers` is skipped with a warning, so the plugin loads without that server. Ship the server as stdio, HTTP, SSE, or WebSocket instead.

For the full decision guide ("Choosing the Right Type"), per-type configuration, process/connection lifecycle, comparison matrix, migration between types, multiple-server setups, and per-transport security, see `references/server-types.md`. Ready-to-copy configs live in `examples/` (`stdio-server.json`, `sse-server.json`, `http-server.json`, `ws-server.json`).

## Environment Variable Expansion

All MCP configurations support environment variable substitution:

**${CLAUDE_PLUGIN_ROOT}** - Plugin directory (always use for portability):

```json
{
  "command": "${CLAUDE_PLUGIN_ROOT}/servers/my-server"
}
```

**${CLAUDE_PLUGIN_DATA}** - Per-plugin state directory (`~/.claude/plugins/data/<plugin>-<marketplace>`), created on install and removed on uninstall. Use it for caches, databases, and logs the server writes:

```json
{
  "env": {
    "CACHE_DIR": "${CLAUDE_PLUGIN_DATA}/cache"
  }
}
```

**User environment variables** - From user's shell:

```json
{
  "env": {
    "API_KEY": "${MY_API_KEY}",
    "DATABASE_URL": "${DB_URL}"
  }
}
```

Env vars support fallback values: `${VAR:-default_value}`. Only the braced forms expand; a bare `$VAR` stays literal text. Expansion applies to `command`, each `args` entry, `env` values, `url`, and `headers` values. Plugin MCP configs also expand `${CLAUDE_PROJECT_DIR}` to the session's project root.

Some variables are read as an empty string instead of their value, and the `:-default` fallback does not apply to them:

- **Every field:** Claude Code's own credentials and telemetry settings are always blanked, including `CLAUDE_CODE_OAUTH_TOKEN`, the `CLAUDE_CODE_*_FILE_DESCRIPTOR` token variables, `CLAUDE_CODE_ARTIFACTS_API_TOKEN`, `CLAUDE_CODE_MEMORY_API_TOKEN`, `CLAUDE_CODE_ARTIFACT*_BASE_URL`, and every `OTEL_*` variable. This applies to stdio `command`, `args`, and `env` too, with no warning.
- **Remote `url` and `headers`:** a further set never expands toward a remote server, including Anthropic keys (`ANTHROPIC_API_KEY`, `ANTHROPIC_AUTH_TOKEN`), `ANTHROPIC_*_BASE_URL` values that embed credentials, cloud credentials (`AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`, `GOOGLE_APPLICATION_CREDENTIALS`, `AZURE_CLIENT_SECRET`), proxy variables (`HTTPS_PROXY`, `HTTP_PROXY`, `ALL_PROXY`), and package registry tokens (`NPM_TOKEN`, `CARGO_REGISTRY_TOKEN`, `PIP_INDEX_URL`, `UV_INDEX_URL`). Claude Code logs `MCP server config references credential variable(s) that are never expanded toward a remote server: <names> (read as empty)`.
- **Subprocess environment scrubbing:** when scrubbing is on (`CLAUDE_CODE_SUBPROCESS_ENV_SCRUB` set, or Claude Code running as `local-agent`), every secret-shaped variable name (containing TOKEN, SECRET, PASSWORD, KEY, AUTH, and the like) is blanked in every field, not only remote ones.

Give a plugin's own credentials distinct names, such as `MYPLUGIN_API_TOKEN`, and pass those rather than reusing Claude Code's variables.

`${user_config.KEY}` also expands in these fields, sensitive values included (only skill and agent content is limited to non-sensitive values), so a `sensitive: true` option can supply a remote server's header. The `headersHelper` field is the exception: it rejects `${user_config.*}`, and the helper receives no option values.

Claude Code also injects runtime variables: MCP server identity variables for `headersHelper` scripts (`CLAUDE_CODE_MCP_SERVER_NAME`, `CLAUDE_CODE_MCP_SERVER_URL`, CC 2.1.85, plus `CLAUDE_PLUGIN_ROOT` for plugin servers) — see `references/authentication.md` — and per-session variables (`CLAUDE_CODE_SESSION_ID`, `CLAUDECODE=1`) covered in `references/operations.md`.

**Best practice:** Document all required environment variables in plugin README.

## MCP Connectors vs MCP Servers (CC 2.1.209)

Claude Code distinguishes between **MCP connectors** (hosted by claude.ai) and **MCP servers** (locally configured):

| Type | Configuration | Examples |
| ---- | ------------- | -------- |
| Connectors | claude.ai-hosted, discovered via API | GitHub, Asana, Linear (official connectors) |
| Servers | Locally configured in `.mcp.json` | Custom stdio/SSE/HTTP/ws servers |

**Key distinctions for plugin developers:**

- **Tool naming:** Upstream connector tool names may differ from normalized tool-list names shown in Claude Code
- **Discovery:** Connectors are discovered through the claude.ai API; servers are discovered from local config
- **Availability:** Connectors are unavailable in hermetic/CI sessions or local-only environments
- **Plugin bundling:** Plugins bundle MCP *servers*, not connectors

### Cloud Routine Limitations (CC 2.1.251)

MCP servers configured directly in Claude Code **cannot** be attached to cloud routines (scheduled tasks). Cloud routines are limited to Claude.ai connectors only:

- **Local MCP servers** — Work in interactive sessions and local `--schedule` jobs, but cannot be used in cloud routines
- **Claude.ai connectors** — Can be attached to cloud routines for scheduled automation
- **Plugin-bundled servers** — Same limitation as local servers; work locally but not in cloud routines

**Implications for plugin developers:**

- If your plugin provides MCP servers for use in scheduled automation, document that cloud routines cannot use them
- Consider providing alternative approaches for cloud-scheduled workflows (e.g., webhooks, external schedulers)
- Local `--schedule` commands can still use plugin MCP servers; only cloud routines have this restriction

When designing plugins that integrate with services also available as connectors (e.g., GitHub), be aware that:

- Users may have both a connector and your plugin's server configured
- Tool names from connectors vs servers may differ
- Document which configuration your plugin expects

## MCP Tool Naming

When MCP servers provide tools, they're automatically prefixed:

**Format:** `mcp__plugin_<plugin-name>_<server-name>__<tool-name>`

**Example:**

- Plugin: `asana`
- Server: `asana`
- Tool: `asana_create_task`
- **Full name:** `mcp__plugin_asana_asana__asana_create_task`

claude.ai connector tools are named `mcp__claude_ai_<server>__<tool>`. Deny and ask rules, hook matchers, and `disallowedTools` entries can also use the connector's terminal name, such as `mcp__claude_ai_Slack`; Claude Desktop honors those since CC 2.1.319 (once Desktop ships that version), and the alias never applies to allow rules.

Run the `/mcp` command to list every configured server and the exact tool names and schemas it provides. Pre-allow specific MCP tools in command frontmatter (`allowed-tools`), and prefer named tools over wildcards for security. For tool schemas, command/agent usage patterns, batching, and MCP prompts-as-slash-commands, see `references/tool-usage.md`. MCP servers can also expose **resources** via `@server-name:protocol://path` syntax and directory listing — see `references/operations.md`.

## Security Best Practices

### Use HTTPS/WSS

Always use secure connections:

```json
✅ "url": "https://mcp.example.com/sse"
❌ "url": "http://mcp.example.com/sse"
```

### Token Management

**DO:**

- ✅ Use environment variables for tokens
- ✅ Document required env vars in README
- ✅ Let OAuth flow handle authentication

**DON'T:**

- ❌ Hardcode tokens in configuration
- ❌ Commit tokens to git
- ❌ Share tokens in documentation

### Permission Scoping

Pre-allow only necessary MCP tools — specific names, not wildcards:

```markdown
✅ allowed-tools: `mcp__plugin_api_server__read_data`, `mcp__plugin_api_server__create_item`

❌ allowed-tools: mcp__plugin_api_server__*
```

**Server-level rules match the exact server name (CC 2.1.299).** A permission allow rule or agent `tools:` entry of the form `mcp__<server>` reaches only the server with exactly that normalized name: `mcp__a` no longer allows a server named `a__b` or `a_`. For a server whose normalized name contains `__`, write `mcp__<whole normalized name>__*`. Deny and ask rules for such a server now apply too; before CC 2.1.299 they silently did not.

**Parameter rules for MCP tools (CC 2.1.352).** Deny and ask rules in settings files can target one parameter of an MCP tool, such as `mcp__github__create_pull_request(repo:acme*)`. The official permissions page still says settings files skip `mcp__` rules with parentheses; the changelog is newer. Allow rules are not covered by the change. Full rule table: `../agent-development/references/permission-modes-rules.md` (MCP Tool Patterns).

### URL-Mode Elicitation (CC 2.1.281, extended 2.1.287)

On connections using the 2026-07-28 MCP protocol, a server can use URL-mode elicitation to ask Claude Code to open a browser-based flow, for example to sign in. When the server has no way to confirm the flow completed, Claude Code does not leave a waiting dialog on screen.

**CC 2.1.287** extends URL prompts to servers on the 2025-11-25 protocol. If a server stops connecting after that update, add `"bareElicitationCapability": true` to its entry in the MCP config:

```json
{
  "legacy-server": {
    "command": "${CLAUDE_PLUGIN_ROOT}/servers/legacy-server",
    "bareElicitationCapability": true
  }
}
```

URL mode is still unavailable on protocol versions older than 2025-11-25, so a server that needs to support them should keep a fallback.

**Unanswered elicitation in non-interactive sessions (CC 2.1.310).** In `claude -p` and SDK sessions there may be no one to answer an elicitation. When a tool call times out while its elicitation is unanswered, the error now tells Claude that no answer came and not to repeat the call. A plugin server that elicits input should still offer a non-interactive path, such as a config value or argument, for headless runs.

### Protocol Negotiation for stdio Servers (CC 2.1.292)

Local (stdio) MCP server connections negotiate protocol version 2026-07-28 by default on every install, including Bedrock, Vertex, and Foundry. Setting `MCP_PROTOCOL_NEGOTIATION=legacy` opts out. A stdio server that ignores the newer protocol check is remembered after one slow connect, and for the next 7 days Claude Code connects to it the older way without the wait. Test a plugin's stdio server against 2026-07-28, and answer the version check promptly so users do not pay the slow first connect.

Since CC 2.1.295, claude.ai connectors also negotiate 2026-07-28 by default on installs that fetch no flags, and `MCP_PROTOCOL_NEGOTIATION=legacy` opts out there too.

**The v1 MCP client is removed (CC 2.1.323).** `MCP_SDK_GENERATION=v1` now runs the v2 MCP client in a compatibility mode, with the earlier handshake and relaxed OAuth sign-in checks, instead of the v1 client. A plugin server that only worked with `MCP_SDK_GENERATION=v1` should be tested on CC 2.1.323 with and without the variable, and fixed to work with the v2 client.

### Bundled `.mcpb` Servers (CC 2.1.285)

A plugin can bundle an MCP server packaged as an `.mcpb` file, and that server can declare its own `user_config`. Since CC 2.1.285, `claude plugin install --config <server>.<key>=<value>` sets one of those settings at install time, so the server starts without the user visiting `/plugin` → Configure:

```bash
claude plugin install my-plugin@my-marketplace --config my-server.api_url=https://api.example.com
```

A key without a dot still sets the plugin's own `userConfig` option. Before CC 2.1.285, a bundled `.mcpb` server that still needed configuration was skipped silently. Now `/plugin`, the install message, and `claude plugin install` report it and point to Configure.

**Where bundles unpack (CC 2.1.325-2.1.326).** Since CC 2.1.325, plugin MCP bundles (`.mcpb`, `.dxt`) unpack under the plugins directory (`mcpb/` under the plugins root, per the official manifest reference) rather than into `.mcpb-cache` inside the plugin's folder, so plugins in read-only folders load. A bundle fetched by URL downloads again once after the upgrade. The official docs date this change to v2.1.324, a version with no release notes. Since CC 2.1.326, uninstalling a plugin also deletes the files extracted from its bundles, unless another plugin uses the same bundle. Do not ship or reference a `.mcpb-cache` folder in the plugin.

Full authentication patterns (OAuth 2.0 with PKCE, bearer tokens, API keys, custom/dynamic headers, mTLS, JWT, HMAC, multi-tenancy) live in `references/authentication.md`. Organization-level `allowedMcpServers`/`deniedMcpServers` governance controls are documented in `references/operations.md`.

## Configuration Checklist

- [ ] Server type specified (stdio/SSE/HTTP/ws)
- [ ] Type-specific fields complete (command or url)
- [ ] Authentication configured
- [ ] Environment variables documented
- [ ] HTTPS/WSS used (not HTTP/WS)
- [ ] ${CLAUDE_PLUGIN_ROOT} used for paths
- [ ] `claude plugin validate` passes with no MCP errors

### Validating MCP Configuration (CC 2.1.281)

`claude plugin validate <plugin-dir>` checks `.mcp.json` and inline `mcpServers`:

- **Errors:** an entry Claude Code would silently drop when it loads the plugin; a `${user_config.KEY}` reference to an option the manifest's `userConfig` does not declare; a remote `url` that is not a valid absolute URL.
- **Warnings:** an `http://` or `ws://` URL to a non-loopback host; a header value that looks like a literal credential. Move secrets into `userConfig` (`sensitive: true`) or environment variables.

Validators before CC 2.1.281 skip these checks, so a dropped entry showed up only as a missing server at run time.

## Best Practices

**DO:**

- ✅ Use ${CLAUDE_PLUGIN_ROOT} for portable paths
- ✅ Document required environment variables
- ✅ Use secure connections (HTTPS/WSS)
- ✅ Pre-allow specific MCP tools in commands
- ✅ Test MCP integration before publishing
- ✅ Handle connection and tool errors gracefully

**DON'T:**

- ❌ Hardcode absolute paths
- ❌ Commit credentials to git
- ❌ Use HTTP instead of HTTPS
- ❌ Pre-allow all tools with wildcards
- ❌ Skip error handling
- ❌ Forget to document setup

## Implementation Workflow

To add MCP integration to a plugin:

1. Choose MCP server type (stdio, SSE, HTTP, ws)
2. Create `.mcp.json` at plugin root with configuration
3. Use ${CLAUDE_PLUGIN_ROOT} for all file references
4. Document required environment variables in README
5. Test locally with `/mcp` command
6. Pre-allow MCP tools in relevant commands
7. Handle authentication (OAuth or tokens)
8. Test error cases (connection failures, auth errors)
9. Document MCP integration in plugin README

Focus on stdio for custom/local servers and HTTP for hosted services (Claude Code handles OAuth for HTTP; SSE is deprecated). For server lifecycle, testing/validation, debugging (`claude --debug`, `/mcp`), error handling, performance (`alwaysLoad`, connection timing), output/description limits, and the full `claude mcp` CLI (including `login`/`logout` and `serve`), see `references/operations.md`.

## Routing Table

| Reference | When to read |
| --------- | ------------ |
| `references/server-discovery.md` | Finding or recommending an MCP server: PulseMCP search patterns, parsing results, curated servers by category (databases, productivity, dev tools, cloud, AI, storage), the PulseMCP MCP server. |
| `references/server-types.md` | Configuring a specific transport: full stdio/SSE/HTTP/ws config, process and connection lifecycle, comparison matrix, choosing between types, migration, multiple-server and conditional configs, per-transport security. |
| `references/authentication.md` | Wiring up auth: OAuth 2.0 + PKCE flow and token storage, bearer/API-key/custom headers, `headersHelper` dynamic headers (identity vars CC 2.1.85, auth retry CC 2.1.193), CLI OAuth setup, env-var auth for stdio, multi-tenancy, mTLS/JWT/HMAC, auth troubleshooting. |
| `references/tool-usage.md` | Using MCP tools inside commands and agents: tool naming, `allowed-tools`, tool schemas and parameters, response/error handling, batching/caching/parallel calls, CRUD and multi-step patterns, integration patterns by consumer, testing, MCP prompts as slash commands. |
| `references/operations.md` | Running MCP servers at runtime: lifecycle and `/mcp`, session env vars (CC 2.1.154, CC 2.1.163), resources and `ReadMcpResourceDirTool` (CC 2.1.186), tool search auto-enable, managed `allowedMcpServers`/`deniedMcpServers`, error handling (CC 2.1.121, CC 2.1.169, CC 2.1.205), debugging, testing checklist, performance and `alwaysLoad` (CC 2.1.121), output/description limits and large-result override (CC 2.1.91), MCP tasks (public beta, CC 2.1.304 behind a flag, announced 2.1.319), `tool_use_meta` (CC 2.1.181), dynamic tool updates and RefreshMcpTools for on-demand tool resync (CC 2.1.211), `claude mcp` CLI, login/logout (CC 2.1.186), `claude mcp serve`. |
| `examples/stdio-server.json` | Copying a local stdio server config (child process, env vars). |
| `examples/sse-server.json` | Copying a hosted SSE server config with OAuth. |
| `examples/http-server.json` | Copying a REST/HTTP server config with token auth. |
| `examples/ws-server.json` | Copying a WebSocket server config for real-time communication. |

## External Resources

- **Official MCP Docs**: <https://modelcontextprotocol.io/>
- **Claude Code MCP Docs**: <https://code.claude.com/docs/en/mcp>
- **MCP SDK**: @modelcontextprotocol/sdk
- **Testing**: Use `claude --debug` and `/mcp` command
