
# Plugin Structure for Claude Code

## Overview

Claude Code plugins follow a standardized directory structure with automatic component discovery. Master this structure to create well-organized, maintainable plugins that integrate seamlessly with Claude Code.

**Key concepts:**

- Conventional directory layout for automatic discovery
- Manifest-driven configuration in `.claude-plugin/plugin.json`
- Component-based organization (commands, agents, skills, hooks)
- Portable path references using `${CLAUDE_PLUGIN_ROOT}`
- Explicit vs. auto-discovered component loading

## Directory Structure

Every Claude Code plugin follows this organizational pattern:

```
plugin-name/
├── .claude-plugin/
│   └── plugin.json          # Required: Plugin manifest
├── commands/                 # Slash commands (.md files)
├── agents/                   # Subagent definitions (.md files)
├── skills/                   # Agent skills (subdirectories)
│   └── skill-name/
│       └── SKILL.md         # Required for each skill
├── hooks/
│   └── hooks.json           # Event handler configuration
├── .mcp.json                # MCP server definitions
├── bin/                     # Plugin executables (CC 2.1.91)
└── scripts/                 # Helper scripts and utilities
```

**Critical rules:**

1. **Manifest location**: The `plugin.json` manifest MUST be in `.claude-plugin/` directory
2. **Component locations**: All component directories (commands, agents, skills, hooks) MUST be at plugin root level, NOT nested inside `.claude-plugin/`
3. **Optional components**: Only create directories for components the plugin actually uses
4. **Naming convention**: Use kebab-case for all directory and file names

## Plugin Manifest (plugin.json)

The manifest defines plugin metadata and configuration, located at `.claude-plugin/plugin.json`.

### Required Field

```json
{
  "name": "plugin-name"
}
```

**Name requirements:** kebab-case (lowercase with hyphens), unique across installed plugins, no spaces or special characters. Examples: `code-review-assistant`, `test-runner`, `api-docs`.

### Recommended Metadata

```json
{
  "name": "plugin-name",
  "version": "1.0.0",
  "description": "Brief explanation of plugin purpose",
  "author": { "name": "Author Name", "email": "author@example.com", "url": "https://example.com" },
  "homepage": "https://docs.example.com",
  "repository": "https://github.com/user/plugin-name",
  "license": "MIT",
  "keywords": ["testing", "automation", "ci-cd"]
}
```

Use semantic versioning (`MAJOR.MINOR.PATCH`); keywords aid discovery and categorization. For the complete field-by-field reference (types, formats, validation, alternative author/repository formats), see `references/manifest-reference.md`.

### Behavior and Config Fields

These plugin.json fields control installation and runtime behavior — full detail in `references/manifest-reference.md`:

- **`defaultEnabled`** (CC 2.1.154): `false` installs the plugin disabled so users must enable it via `/plugin` (default `true`). Use for resource-heavy, config-required, opt-in, or security-sensitive plugins.
- **`engines`** (CC 2.1.323): `engines["claude-code"]` states the Claude Code version range the plugin supports. A plugin outside its range is not installed, updated, or loaded, and install and update pick the newest plugin version that fits. Older Claude Code versions ignore it.
- **`userConfig`**: declares user-configurable options. Every option needs `type` (`string`, `number`, `boolean`, `directory`, or `file`), `title`, and `description`; `required`, `default`, `multiple`, `options`, `sensitive`, `min`, and `max` are optional and the schema rejects anything else. `options` constrains a `string` field to a fixed list and makes `/config` render it as a picker; a stored value outside the list counts as unset. Values reach the plugin as `${user_config.KEY}` (in MCP/LSP config, exec-form hook `args`, and skill/agent content, where only non-sensitive values are substituted) or as `CLAUDE_PLUGIN_OPTION_<KEY>` env vars in hook processes; `sensitive: true` values go to secure storage. `claude plugin install` does not prompt — users run `/plugin configure <plugin>`, the install passes `--config KEY=VALUE`, or a script runs `claude plugin configure <plugin> --values-stdin` after install (CC 2.1.285). **CC 2.1.207 breaking change:** `pluginConfigs` are no longer read from project `.claude/settings.json` — only user/`--settings`/managed settings.
- **`experimental`** (CC 2.1.129): `themes` and `monitors` belong under this key — `experimental.themes` takes a themes directory or file path (or an array of them), `experimental.monitors` takes a path to a JSON file holding the monitors array (or an inline array of monitor objects). Declaring either at the top level still loads, but `claude plugin validate` warns that a future release removes the top-level form.

### Component Path Configuration

Whether a custom path replaces or adds to the default directory depends on the field:

```json
{
  "commands": "./custom-commands",
  "agents": ["./agents/reviewer.md", "./specialized-agents/migrator.md"],
  "hooks": "./config/hooks.json",
  "mcpServers": "./.mcp.json"
}
```

- **Replace the default directory** — `commands`, `agents`, `outputStyles`, `experimental.themes`, `experimental.monitors`. Once the field is set, the matching default directory is not auto-loaded; list its files here too when you want both.
- **Add to the default directory** — `skills`. The `skills/` directory is always scanned, and the declared paths load alongside it.
- **Merge with the default file** — `hooks`, `mcpServers`, `lspServers`. Every declared source combines with the default.

`agents` entries must each point at an agent `.md` file; a directory path is rejected.

**Path rules:** relative to plugin root, start with `./`, no absolute paths, arrays allowed for multiple locations. See `references/manifest-reference.md` for the per-field table, resolution order, and validation.

## Component Organization

Each component type has a default location and auto-discovers on plugin enable. Detailed organization patterns (flat, categorized, hierarchical, role/capability/workflow-based) live in `references/component-patterns.md`.

- **Commands (legacy)** — `.md` files in `commands/` with YAML frontmatter (`description` plus other optional fields — see `../command-development/references/frontmatter-reference.md` for the full list; the filename, not a frontmatter field, is the command name) become slash commands. The `commands/` directory is a legacy format; for new plugins prefer `skills/<name>/SKILL.md`, which supports progressive disclosure via `references/` and `examples/`. Both formats load identically and are invoked via the Skill tool — commands are essentially simple skills.
- **Agents** — `.md` files in `agents/` with YAML frontmatter (`name`, `description`, `model`, `color` required; `tools` and other fields optional — see the Agent Development reference). Users invoke them manually or Claude Code selects them automatically by task context.
- **Skills** — each in its own `skills/<name>/` directory with a required `SKILL.md` (frontmatter `name`, `description`). Optional `allowed-tools` frontmatter (e.g. `Read, Grep, Glob`) pre-approves the listed tools so they run without a permission prompt; it does not restrict tool access (use `disallowed-tools` to remove tools). Skills can bundle `scripts/`, `references/`, `examples/`, or `assets/`. Claude Code autonomously activates skills based on the description.
- **Hooks** — JSON config in `hooks/hooks.json` or inline in `plugin.json`; register automatically on enable. 35 events are available (PreToolUse, PostToolUse, Stop, SessionStart, and more) — see the hook-development topic (`../hook-development/overview.md`) for the full event table.

  ```json
  {
    "hooks": {
      "PreToolUse": [
        {
          "matcher": "Write|Edit",
          "hooks": [
            { "type": "command", "command": "bash \"${CLAUDE_PLUGIN_ROOT}/hooks/scripts/validate.sh\"", "timeout": 30 }
          ]
        }
      ]
    }
  }
  ```

- **MCP servers** — `.mcp.json` at plugin root or inline in `plugin.json` under `mcpServers`; start automatically on enable.

  ```json
  {
    "mcpServers": {
      "server-name": {
        "command": "node",
        "args": ["${CLAUDE_PLUGIN_ROOT}/servers/server.js"],
        "env": { "API_KEY": "${API_KEY}" }
      }
    }
  }
  ```

- **LSP servers** — inline in `plugin.json` under `lspServers`, keyed by language with `command`, `args`, and `extensionToLanguage`; start when matching files open, providing go-to-definition, find-references, and hover. For detailed LSP configuration, see the lsp-integration topic (`../lsp-integration/overview.md`).
- **Output styles** — `outputStyles` field pointing to a directory (`"./styles/"`) or array of markdown files; customize how Claude formats responses. See `references/output-styles.md` for the frontmatter schema (`name`, `description`, `keep-coding-instructions`) and when to prefer styles over skills, agents, or CLAUDE.md.
- **Monitors** — `experimental.monitors` pointing at a JSON file holding the monitors array (`"./monitors/monitors.json"`, the default when the field is omitted) or an inline array of monitor objects. Background scripts streaming events via the Monitor tool. Silence is NOT success: monitors must actively emit output. On Bedrock, Vertex, Foundry, or with telemetry or nonessential traffic disabled, monitors need CC 2.1.310+. See `references/manifest-reference.md` for the entry schema and the monitors-vs-hooks guidance.
- **Executables (`bin/`, CC 2.1.91)** — files in `bin/` (compiled binaries or scripts with a shebang) can be invoked as bare commands from the Bash tool, and since CC 2.1.302 from the PowerShell tool on Windows (before that, the PowerShell tool did not find them). Requires execute permissions (`chmod +x`) and platform-compatible binaries. Use to ship formatters, linters, converters, or standalone utilities.
  - **How it reaches the shell**: while the plugin is enabled, Claude Code appends `<plugin-root>/bin` to the end of `PATH` in the Bash tool's shell snapshot. The user's existing `PATH` comes first, so an executable of the same name already on `PATH` wins; give plugin executables distinctive names. On macOS and Linux, a plugin root whose path contains `:`, quotes, `$`, a backtick, a backslash, or a newline is left off `PATH`. When `/reload-plugins` changes the set of plugin `bin/` directories, the next Bash command rebuilds the snapshot.
  - **Scope**: the `PATH` change applies to the shell tools (Bash, and PowerShell since CC 2.1.302) only. Hooks and MCP servers run with Claude Code's own environment plus `CLAUDE_PLUGIN_ROOT` and related variables, not with the plugin's `bin/` on `PATH`, so reference executables explicitly from hook commands and MCP server configs: `${CLAUDE_PLUGIN_ROOT}/bin/<name>`.
  - **claude.ai organization distribution**: claude.ai rejects a plugin with a top-level `bin/` directory when it is distributed through organization settings (marketplace sync or direct upload). For that channel, put executables in `scripts/` and reference them as `${CLAUDE_PLUGIN_ROOT}/scripts/<name>`. See `../command-development/references/marketplace-considerations.md` ("Executables and claude.ai Organization Distribution"). `claude plugin validate` reports a plugin with files in its `bin/` folder: as a warning that `--strict` fails in CC 2.1.336-2.1.345, and as a note since CC 2.1.346, so `--strict` no longer fails on it.

## Portable Path References

Use the `${CLAUDE_PLUGIN_ROOT}` environment variable for all intra-plugin path references:

```json
{ "command": "bash \"${CLAUDE_PLUGIN_ROOT}/scripts/run.sh\"" }
```

In a shell-form hook command (no `args`), wrap the placeholder in double quotes as shown. An unquoted `${CLAUDE_PLUGIN_ROOT}` breaks on plugin paths with spaces, and `claude plugin validate` warns about it (CC 2.1.281).

It matters because plugins install in different locations depending on installation method, OS conventions, and user preferences. Use it in hook command paths, MCP server arguments, script execution references, and resource file paths. It works in manifest JSON fields, in component markdown (commands, agents, skills), and as an environment variable inside executed scripts (`source "${CLAUDE_PLUGIN_ROOT}/lib/common.sh"`).

`${CLAUDE_PLUGIN_DATA}` is the companion variable for writable state: it points at `~/.claude/plugins/data/<plugin>-<marketplace>`, a per-plugin directory created on install and removed on uninstall. Write caches, logs, and counters there rather than inside the plugin directory, which is a cache copy. Both variables are set for plugin hooks and expanded in plugin MCP/LSP server config; hooks declared in skill frontmatter get `${CLAUDE_PLUGIN_ROOT}` only.

**Never use** hardcoded absolute paths (`/Users/name/...`), working-directory-relative paths (`./scripts/...` in commands), or home shortcuts (`~/plugins/...`). External paths fail because plugins run from a cache copy — see `references/advanced-topics.md` ("Why External Paths Fail" and "Caching Details").

## File Naming Conventions

Use kebab-case throughout: command files (`code-review.md` → `/code-review`), agent files describing role (`test-generator.md`), skill directories (`api-testing/`), scripts with descriptive names and appropriate extensions (`validate-input.sh`, `generate-report.py`), and docs (`api-reference.md`). Configuration files use standard names: `hooks.json`, `.mcp.json`, `plugin.json`. Balance brevity with clarity — commands 2-3 words, agents describe the role, skills stay topic-focused. Avoid vague names (`utils/`, `misc.md`, `temp.sh`).

## Auto-Discovery Mechanism

Claude Code automatically discovers and loads components:

1. **Plugin manifest**: reads `.claude-plugin/plugin.json` when the plugin enables
2. **Commands**: scans `commands/` for `.md` files
3. **Agents**: scans `agents/` for `.md` files
4. **Skills**: scans `skills/` for subdirectories containing `SKILL.md`; a plugin with no `skills/` directory can instead ship a single **root-level `SKILL.md`**, whose frontmatter `name` supplies the invocation name
5. **Hooks**: loads from `hooks/hooks.json` or manifest
6. **MCP servers**: loads from `.mcp.json` or manifest
7. **LSP servers**: loads from `.lsp.json` or manifest

**Discovery timing:** components register at installation and become available on enable, with no restart required. Plugins activate immediately when safe (CC 2.1.221), and installing, enabling, or disabling through the `/plugin` menu takes effect when the menu closes (CC 2.1.268); see `references/advanced-topics.md` ("Plugin Immediate Activation"). Edits to an already-loaded plugin's files need `/reload-plugins`. Since CC 2.1.337, a plugin installed by `claude plugin install` in another terminal, or by a SessionStart hook, can load in an open session without `/reload-plugins`, and since CC 2.1.339 open sessions load newly installed plugins on their own instead of asking or waiting for `/reload-plugins`. The official docs now describe this, noting that the reload is deferred when it would invalidate the prompt cache; do not rely on it for versions before 2.1.337. Since CC 2.1.339, `/plugin install <name>@<marketplace>` installs at user scope right away when typed, instead of opening the details screen. Before CC 2.1.336, a plugin's hooks were sometimes dropped after `/reload-plugins`. These default scans apply when the manifest leaves the matching component path field unset; see "Component Path Configuration" above for which fields replace a default directory and which add to it.

**Unreadable defaults are reported, not skipped (CC 2.1.268).** If a default `monitors/monitors.json` or a root-level `SKILL.md` exists but cannot be checked — a permissions problem, a dangling symlink — the plugin surfaces the failure instead of quietly loading without it. A plugin that appears to be missing a component should be checked for file-permission problems rather than assumed misconfigured.

Related discovery behaviors are detailed in `references/advanced-topics.md`: automatic local skill loading from `.claude/skills/` (CC 2.1.157) and nested `.claude/` directory precedence in monorepos (CC 2.1.178).

## Common Patterns

- **Minimal** — just `plugin.json` (name field) plus one command; see `examples/minimal-plugin.md`.
- **Full-featured** — commands, agents, skills, hooks, `.mcp.json`, and shared `scripts/`; see `examples/standard-plugin.md` and `examples/advanced-plugin.md`.
- **Skill-focused** — only a `skills/` directory with one SKILL.md per skill.

For organization and best-practice guidance (logical grouping, minimal manifest, README documentation, portability, maintenance/versioning), see `references/component-patterns.md`.

## Development and Runtime

During development, reload plugins by restarting Claude Code, or test without installing:

```bash
# Load a single plugin
claude --plugin-dir /path/to/plugin

# Load all plugins in a directory (CC 2.1.265)
claude --plugin-dir /path/to/plugins-folder/
```

The `--plugin-dir` flag supports both individual plugin directories and folders containing multiple plugins (CC 2.1.265). When pointing to a folder, each child folder holding a `.claude-plugin/plugin.json` is loaded. Since CC 2.1.281 this also works when the folder has its own `.claude-plugin/marketplace.json`; earlier versions loaded such a folder as one empty plugin. Only direct child folders are loaded, so for a marketplace repository that keeps plugins under `plugins/<name>/`, point the flag at `plugins/` or at each plugin.

**Checking load failures headlessly (CC 2.1.283):** in `--output-format stream-json`, the `system/init` message's `plugin_errors` field lists plugins that failed to load or loaded only partially, and `--plugin-dir` failures carry a `path` naming the directory that did not load. Remote Control workers always omit the key, so its absence is not proof of a clean load. See `references/headless-ci-mode.md`.

**Cloud sessions load a repository's plugins (CC 2.1.335).** Cloud sessions load the plugins and mods in a repository's `.claude/skills`. A hook that reaches out of its plugin's folder with `../` fails there and can block shell commands, so keep hook scripts inside the plugin and reference them through `${CLAUDE_PLUGIN_ROOT}` (`../hook-development/overview.md`, Security).

Additional loading options (ZIP archives, remote URLs), safe mode, caching internals, auto-update, install scopes, and CLI management commands are covered in `references/advanced-topics.md`.

Plugins behave differently in non-interactive environments:

- **Headless/CI mode** (`claude -p`): see `references/headless-ci-mode.md`
- **GitHub Actions**: see `references/github-actions.md`

## Plugin Validation

```bash
claude plugin validate    # CLI validation
claude --debug            # Detailed logging
claude --verbose          # Additional debugging
```

**Validation Warnings (CC 2.1.221):** `claude plugin validate` now shows warnings for marketplace/plugin names that would be rejected by Claude Desktop's sync. This helps ensure plugins are compatible with Claude Desktop before publishing. If you see naming warnings, adjust your plugin or marketplace name to meet Claude Desktop's requirements.

**Newer checks (CC 2.1.281-2.1.323):** `claude plugin validate` also fails `outputStyles`, `themes`, `monitors`, and `lspServers` paths that are missing or leave the plugin directory (CC 2.1.283). It reports `.mcp.json` entries that would be dropped at load, undeclared `${user_config.*}` references, and insecure MCP URLs (CC 2.1.281). It warns on shell-form hooks that leave `${CLAUDE_PLUGIN_ROOT}` unquoted (CC 2.1.281). It no longer flags listing metadata keys such as `privacyPolicyUrl` and `supportUrl` as unknown (CC 2.1.281). In `marketplace.json`, it fails plugin or marketplace names Claude Code cannot install (CC 2.1.283). It prints advice, without changing the exit code even under `--strict`, when a plugin's README has no install line (CC 2.1.295). It type-checks a mod's TypeScript hooks module, with each finding a warning that `--strict` fails on, and warns on a plugin's deprecated `agent` setting (CC 2.1.323). It reports a plugin with files in its `bin/` folder, which claude.ai refuses: as a warning that `--strict` fails in CC 2.1.336-2.1.345, and as a note since CC 2.1.346, so `--strict` no longer fails on it. Since CC 2.1.353 `--strict` fails a `commands`, `outputStyles`, or `workflows` path in `plugin.json` whose file extension means it never loads. Since CC 2.1.333 its output has a `Runs` list of the commands and servers that the plugin's or marketplace's own files name, and for a mod it lists the command, tool, and agent names the mod registers (also under `--json`) and the mods whose `ui.key` hook may take Enter in the prompt box. Full list: `references/manifest-reference.md` ("`claude plugin validate` Checks").

**Prompt audit (CC 2.1.283):** `/doctor prompt-audit` (also `/checkup prompt-audit`) audits the CLAUDE.md files, skills, agents, and commands loaded in the project for prompting patterns written for older models, and since CC 2.1.354 saved memories and writing-style rules too. Stale paths, stale commands, and contradicting instruction files lead the report. It is a useful pass over a plugin's prose components before publishing; `claude plugin validate` checks structure, not prompt quality.

Use `/plugin` in the TUI to view installed plugins and their status. Discovery tools (`SearchPlugins`, `SearchSkills`, CC 2.1.199), scaffolding (`claude plugin init`, CC 2.1.157), pruning (`claude plugin prune`, CC 2.1.121), install improvements (CC 2.1.117), and additional source types are documented in `references/advanced-topics.md`.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| Component not loading | File in correct directory with correct extension; valid YAML frontmatter; skill uses `SKILL.md` (not `README.md`); plugin enabled |
| Path resolution errors | Replace hardcoded paths with `${CLAUDE_PLUGIN_ROOT}`; manifest paths relative and start with `./`; referenced files exist; test with `echo $CLAUDE_PLUGIN_ROOT` in hook scripts |
| Auto-discovery not working | Directories at plugin root (not in `.claude-plugin/`); kebab-case names and correct extensions; custom paths correct; restart Claude Code |
| Plugin blocked by org policy | Organizations can block plugins via `managed-settings.json` (CC 2.1.85); blocked plugins are hidden and cannot be installed or enabled, and since CC 2.1.337 `claude plugin configure`, `claude plugin install --config`, and `/plugin install` refuse options for them; work with the org admin — developers cannot override policy |
| Scripts fail "Permission denied" | Fixed in CC 2.1.86 (official marketplace scripts failed on macOS/Linux since CC 2.1.83); ensure `chmod +x scripts/*.sh` and a proper shebang |
| Plugin install fails with BOM | UTF-8 byte-order mark (BOM) in `plugin.json` causes installation failure (fixed in CC 2.1.246); ensure your editor saves JSON files without BOM — most modern editors default to UTF-8 without BOM; check with `file plugin.json` or `hexdump -C plugin.json \| head -1` (BOM starts with `EF BB BF`) |
| Conflicts between plugins | Use unique, descriptive component names; namespace commands with the plugin name; document potential conflicts in the README. When two enabled plugins share a name, one plugin's hooks are left out, and `/plugin` notes which (CC 2.1.296); give the plugin itself a distinctive name |

## Reference and Example Files

| Reference | When to read |
| --- | --- |
| `references/manifest-reference.md` | Writing or validating `plugin.json` — full field reference (name/version/description/author/homepage/repository/license/keywords), component-path fields, `defaultEnabled`, `userConfig`, `experimental`, `monitors`, path resolution, validation errors, minimal/recommended/complete examples |
| `references/component-patterns.md` | Choosing how to organize commands, agents, skills, hooks, and scripts (flat/categorized/hierarchical, role/capability/workflow-based); component lifecycle; cross-component and layered patterns; naming, scalability, maintenance, and portability best practices |
| `references/output-styles.md` | Bundling output styles — frontmatter schema, file locations, plugin bundling, and choosing styles vs skills/agents/CLAUDE.md |
| `references/advanced-topics.md` | Keybindings, status line, Claude as MCP server, MCP `@` resource syntax, agent hooks, auto-update, caching internals and "why external paths fail", CLI management, install scopes, enterprise controls, version constraints (CC 2.1.163), external plugin loading (CC 2.1.195), local skill loading (CC 2.1.157), nested `.claude/` precedence (CC 2.1.178), loading options (CC 2.1.128-2.1.129), safe mode (CC 2.1.169), security settings (CC 2.1.187/2.1.193), Cowork format (CC 2.1.163), discovery tools/scaffolding/pruning/install improvements |
| `references/headless-ci-mode.md` | Building or testing plugins for `claude -p` — what works headless, permission flags, structured output, system-prompt flags, session management, subagent forking (CC 2.1.121), `--forward-subagent-text` for stream-json subagent output (CC 2.1.211) |
| `references/github-actions.md` | Making plugins work with `claude-code-action` in CI — setup, hooks in CI, skills via `prompt`, provider configs, cost management |
| `examples/minimal-plugin.md` | Starting the simplest plugin — single command, name-only manifest |
| `examples/standard-plugin.md` | Building a typical distributable plugin — commands, agents, skills with references, hooks, scripts |
| `examples/advanced-plugin.md` | Building a full-featured plugin — multi-level command/agent organization, MCP servers, monitors, shared libraries, connectors |
