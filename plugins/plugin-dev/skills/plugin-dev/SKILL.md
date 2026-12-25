---
name: plugin-dev
description: "MUST load this skill before answering any question about how Claude Code itself works, is configured, or is extended, including casual mid-task questions that never say \"plugin\". Use INSTEAD OF answering from general knowledge, which is often out of date for these features. Load it also before writing hook config, settings keys, or plugin structures into a mock, spec, template, or data file. Covers hooks (PreToolUse, PostToolUse, UserPromptSubmit, Stop, SessionStart, exit codes, blocking a tool call, running a command after an edit, prompt-based hooks); MCP servers (.mcp.json, user, project and local scope, adding, moving or approving a server); skills and SKILL.md; slash commands; subagents and agent frontmatter; plugins, plugin.json, marketplaces and install scope; mods (TypeScript hooks modules, panes, the band above the prompt, toasts, status line entries, ui.render rows, $.tool.register tools); settings.json, permission rules and modes, allow and deny lists, managed settings, sandbox; CLAUDE.md, AGENTS.md, rules and memory files; output styles; LSP servers; headless mode, claude -p, CI mode and the Agent SDK; worktrees, background agents and workflows. Typical requests: what hooks ran at session start, move an MCP server to user level, why a skill did not load, stop Claude asking permission for a command, make a subagent run in a worktree. Not for React hooks, git hooks, or GitHub Actions workflows."
---

# Claude Code Plugin Development

Comprehensive guide for developing Claude Code plugins. Read the relevant reference file(s) before answering. If a question spans multiple topics, read each relevant reference.

## Topic Index

| Topic | Reference | When to read |
|-------|-----------|--------------|
| Plugin structure | `references/plugin-structure/overview.md` | Plugin scaffolding, plugin.json, directory layout, CI/headless mode, output styles, userConfig, auto-discovery, installation, caching, validation |
| Commands | `references/command-development/overview.md` | Slash commands, command frontmatter, arguments, bash execution, allowed-tools, disable-model-invocation, Skill tool mechanism, debugging commands |
| Skills | `references/skill-development/overview.md` | SKILL.md format, skill frontmatter, triggers, progressive disclosure, context:fork, bundled resources, visibility budget, file-scoped skills |
| Agents | `references/agent-development/overview.md` | Agent creation, system prompts, agent frontmatter, teams, permissions, maxTurns, disallowedTools, background agents, initialPrompt |
| Hooks | `references/hook-development/overview.md` | Event hooks, PreToolUse, PostToolUse, Stop, prompt-based hooks, scoped hooks, hook decisions (allow/block/defer), statusMessage, async hooks |
| MCP integration | `references/mcp-integration/overview.md` | MCP servers in plugins, .mcp.json, tool search, MCP prompts, server types (stdio/SSE/HTTP/WebSocket), allowedMcpServers, MCP CLI commands |
| LSP integration | `references/lsp-integration/overview.md` | Language servers, code intelligence, socket transport, initializationOptions, extensionToLanguage |
| Marketplace | `references/marketplace-structure/overview.md` | marketplace.json, multi-plugin distribution, hosting, strictKnownMarketplaces, private marketplaces, version pinning |
| Plugin settings | `references/plugin-settings/overview.md` | .local.md files, YAML frontmatter config, per-project settings, settings scope precedence, CLAUDE.md imports, rules system, memory hierarchy |
| Mods | `references/mod-development/overview.md` | TypeScript hooks modules, `hooks.json` `modules`, panes, the band above the prompt, toasts, status line entries, `ui.render` rows, `$.tool.register`, `Image`, `Link`, `Button`, `$.state`, mod patterns, vendored mod API types and examples |

**Mods** (plugins whose hooks are TypeScript functions, `hooks/hooks.json` holding `modules`): read `references/mod-development/overview.md` for when to choose a mod, patterns that worked, gotchas, and a vendored copy of the mod API types and examples. Before writing or debugging a hooks module, also load Claude Code's built-in `plugin-authoring` skill: it writes the API types for the running build and starts hot reload. Cross-cutting risks and the mod version history are in `references/plugin-structure/references/advanced-topics.md`.

**Permission rules and modes**: read `references/agent-development/references/permission-modes-rules.md`, which covers every permission mode, rule syntax, rule precedence, and the settings that change prompting. **Sandbox settings** (`sandbox.credentials`, `sandbox.filesystem.disabled`, `sandbox.filesystem.ask`, `sandbox.network.strictAllowlist`, sandbox confinement claims) are in `references/plugin-structure/references/advanced-topics.md` (Security Settings); for sandboxing beyond those settings, use the sources below.

**Worktrees and settings precedence**: worktree isolation for subagents (`isolation: "worktree"` and the isolation modes) is in `references/agent-development/references/advanced-agent-fields.md` (Isolation, Worktrees, and Organization). The WorktreeCreate and WorktreeRemove hook events are in `references/hook-development/references/event-schemas.md` (Worktrees), with a worktree-management pattern in `references/hook-development/references/patterns.md`. The settings scope order (Managed > CLI flags > Local > Project > User) is in `references/plugin-settings/overview.md` (Settings Scope Precedence).

**Topics with no local reference**: settings precedence beyond the scope order, sandboxing as a whole, the Agent SDK, the `--worktree` CLI flag and worktree workflows as a whole, and workflows. For these, consult the `claude-code-guide` subagent or the official docs index at <https://code.claude.com/docs/llms.txt> instead of answering from general knowledge.

Each topic directory also contains additional `references/` and `examples/` for detailed content, and some contain `scripts/`. Read those when the overview alone is insufficient.

## Available Agents

| Agent | Purpose |
|-------|---------|
| **plugin-validator** | Validates plugin structure and manifests |
| **skill-reviewer** | Reviews skill quality and triggering |
| **agent-creator** | Generates new agents from descriptions |

$ARGUMENTS
