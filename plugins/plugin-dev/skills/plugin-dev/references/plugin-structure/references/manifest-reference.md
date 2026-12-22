# Plugin Manifest Reference

Complete reference for `plugin.json` configuration.

## File Location

**Required path**: `.claude-plugin/plugin.json`

The manifest MUST be in the `.claude-plugin/` directory at the plugin root. A plugin that ships a `plugin.json` anywhere else is not recognized.

**Exception — non-strict marketplace entries:** a plugin listed in a marketplace with `"strict": false` may omit `plugin.json` entirely. The marketplace entry then serves as the whole manifest. See `../../marketplace-structure/overview.md` (Strict vs. Non-Strict Mode). Outside that mode, give every plugin a `.claude-plugin/plugin.json`.

## Complete Field Reference

### Core Fields

#### name (required)

**Type**: String
**Format**: kebab-case
**Example**: `"test-automation-suite"`

The unique identifier for the plugin. Used for:

- Plugin identification in Claude Code
- Conflict detection with other plugins
- Command namespacing (optional)

**Requirements**:

- Must be unique across all installed plugins
- Use only lowercase letters, numbers, and hyphens
- No spaces or special characters
- Start with a letter
- End with a letter or number

**Validation**:

```javascript
/^[a-z][a-z0-9]*(-[a-z0-9]+)*$/;
```

**Examples**:

- ✅ Good: `api-tester`, `code-review`, `git-workflow-automation`
- ❌ Bad: `API Tester`, `code_review`, `-git-workflow`, `test-`

#### version

**Type**: String
**Format**: Semantic versioning (MAJOR.MINOR.PATCH) recommended; Claude Code does not check the value against semver
**Example**: `"2.1.0"`
**Default**: No fixed default. When neither the manifest nor the marketplace entry sets `version`, Claude Code computes one: the 12-character commit SHA for `github`, `url`, and `git-subdir` sources and for relative paths in a Git-hosted marketplace; the SHA-256 digest for `archive` sources; and `unknown` for npm sources or a local directory outside git. Omitting `version` therefore changes how updates and cache restores resolve.

Semantic versioning guidelines:

- **MAJOR**: Incompatible API changes, breaking changes
- **MINOR**: New functionality, backward-compatible
- **PATCH**: Bug fixes, backward-compatible

**Pre-release versions**:

- `"1.0.0-alpha.1"` - Alpha release
- `"1.0.0-beta.2"` - Beta release
- `"1.0.0-rc.1"` - Release candidate

**Examples**:

- `"0.1.0"` - Initial development
- `"1.0.0"` - First stable release
- `"1.2.3"` - Patch update to 1.2
- `"2.0.0"` - Major version with breaking changes

**No version from an enclosing repository (CC 2.1.274):** A plugin or marketplace directory that is not itself a git repository no longer picks up a version from a git repository that encloses it, such as a git-managed `~/.claude`. Set `version` explicitly for plugins shipped as plain directories.

**No-version plugins restore at the installed commit (CC 2.1.283):** when a plugin without `version` has missing cached files, Claude Code restores the commit that was installed rather than the source's newest commit. See `advanced-topics.md` (Plugin Caching).

#### description

**Type**: String
**Length**: 50-200 characters recommended
**Example**: `"Automates code review workflows with style checks and automated feedback"`

Brief explanation of plugin purpose and functionality.

**Best practices**:

- Focus on what the plugin does, not how
- Use active voice
- Mention key features or benefits
- Keep under 200 characters for marketplace display

**Examples**:

- ✅ "Generates comprehensive test suites from code analysis and coverage reports"
- ✅ "Integrates with Jira for automatic issue tracking and sprint management"
- ❌ "A plugin that helps you do testing stuff"
- ❌ "This is a very long description that goes on and on about every single feature..."

### Metadata Fields

#### author

**Type**: Object
**Fields**: name (required), email (optional), url (optional)

```json
{
  "author": {
    "name": "Jane Developer",
    "email": "jane@example.com",
    "url": "https://janedeveloper.com"
  }
}
```

**Use cases**:

- Credit and attribution
- Contact for support or questions
- Marketplace display
- Community recognition

#### homepage

**Type**: String (URL)
**Example**: `"https://docs.example.com/plugins/my-plugin"`

Link to plugin documentation or landing page.

**Should point to**:

- Plugin documentation site
- Project homepage
- Detailed usage guide
- Installation instructions

**Not for**:

- Source code (use `repository` field)
- Issue tracker (include in documentation)
- Personal websites (use `author.url`)

#### repository

**Type**: String (URL)
**Example**: `"https://github.com/user/plugin-name"`

Source code repository location.

```json
{
  "repository": "https://github.com/user/plugin-name"
}
```

**Use cases**:

- Source code access
- Issue reporting
- Community contributions
- Transparency and trust

#### license

**Type**: String
**Format**: SPDX identifier
**Example**: `"MIT"`

Software license identifier.

**Common licenses**:

- `"MIT"` - Permissive, popular choice
- `"Apache-2.0"` - Permissive with patent grant
- `"GPL-3.0"` - Copyleft
- `"BSD-3-Clause"` - Permissive
- `"ISC"` - Permissive, similar to MIT
- `"UNLICENSED"` - Proprietary, not open source

**Full list**: <https://spdx.org/licenses/>

**Multiple licenses**:

```json
{
  "license": "(MIT OR Apache-2.0)"
}
```

#### keywords

**Type**: Array of strings
**Example**: `["testing", "automation", "ci-cd", "quality-assurance"]`

Tags for plugin discovery and categorization.

**Best practices**:

- Use 5-10 keywords
- Include functionality categories
- Add technology names
- Use common search terms
- Avoid duplicating plugin name

**Categories to consider**:

- Functionality: `testing`, `debugging`, `documentation`, `deployment`
- Technologies: `typescript`, `python`, `docker`, `aws`
- Workflows: `ci-cd`, `code-review`, `git-workflow`
- Domains: `web-development`, `data-science`, `devops`

#### Listing metadata fields (CC 2.1.281)

`plugin.json` also accepts listing metadata keys used for directory and marketplace listings. Before CC 2.1.281, `claude plugin validate` reported them as unknown fields. The CC 2.1.283 binary accepts these keys:

| Topic | Accepted keys |
| --- | --- |
| Listing visuals | `icon`, `screenshots` |
| Classification | `classification` |
| Privacy policy | `privacyPolicyUrl`, `privacy_policy`, `privacyPolicy` |
| Support | `supportUrl`, `support`, `bugs` |
| Terms of service | `termsOfServiceUrl`, `terms_of_service` |
| Documentation | `documentationUrl`, `docs` |

```json
{
  "name": "my-plugin",
  "privacyPolicyUrl": "https://example.com/privacy",
  "supportUrl": "https://example.com/support",
  "documentationUrl": "https://docs.example.com/my-plugin"
}
```

Validators older than CC 2.1.281 report these keys as unknown fields.

### Component Path Fields

Each of these fields points at where a component type lives. Setting one changes whether the component's default directory is still scanned, and the answer differs per field:

| Field                   | Default location       | Setting the field                                                |
| ----------------------- | ---------------------- | ---------------------------------------------------------------- |
| `skills`                | `skills/`              | Loads alongside the default — the directory is still scanned      |
| `commands`              | `commands/`            | Replaces the default — the directory is not auto-loaded           |
| `agents`                | `agents/`              | Replaces the default — the directory is not auto-loaded           |
| `outputStyles`          | `output-styles/`       | Replaces the default — the directory is not auto-loaded           |
| `experimental.themes`   | `themes/`              | Replaces the default — the directory is not auto-loaded           |
| `experimental.monitors` | `monitors/monitors.json` | Replaces the default — the file is read only when omitted       |
| `hooks`                 | `hooks/hooks.json`     | Merges — every declared source combines with the default          |
| `mcpServers`            | `.mcp.json`            | Merges — every declared source combines with the default          |
| `lspServers`            | `.lsp.json`            | Merges — every declared source combines with the default          |

For a replacing field, list the default directory's own files alongside the new ones when you want both: `"commands": ["./commands/", "./extras/"]`.

#### skills

**Type**: String or Array of strings
**Default**: `["./skills"]`
**Example**: `"./custom-skills"`

Paths to directories containing skill definitions.

**Behavior**: Loads alongside the default `skills/` directory, which is always scanned. `skills` is the one component path field that adds rather than replaces. The exception: for a marketplace entry whose `source` resolves to the marketplace root, declaring specific subdirectories replaces the `skills/` scan.

**Root-Level Skills (CC 2.1.221):** A plugin with `SKILL.md` at its root, no `skills/` directory, and no `skills` key loads as a single skill with no manifest field needed. `"skills": "."` is needed only when the plugin also has a `skills/` directory or sets `skills` to other paths; it adds the plugin root to the skill paths so the root-level `SKILL.md` loads alongside them:

```json
{
  "name": "my-single-skill",
  "skills": "."
}
```

Validation suggests adding `"."` when it detects a root-level `SKILL.md` that the plugin's skill paths would not load.

**Use cases:**

- Single-skill plugins where subdirectory structure is unnecessary
- Simpler plugin organization for focused plugins
- Reduced nesting for minimal plugins

#### commands

**Type**: String or Array of strings
**Default**: `["./commands"]`
**Example**: `"./cli-commands"`

Path to a command file or skill directory, relative to the plugin root — or an array of such paths. When set, the default `commands/` directory is not auto-loaded; list its files here too if you want both.

**Single path**:

```json
{
  "commands": "./custom-commands"
}
```

**Multiple paths**:

```json
{
  "commands": ["./commands", "./admin-commands", "./experimental-commands"]
}
```

**Behavior**: Replaces the default `commands/` auto-load — the directory is not auto-loaded once this field is set.

**Use cases**:

- Organizing commands by category
- Separating stable from experimental commands
- Loading commands from shared locations

#### agents

**Type**: String or Array of strings
**Default**: `["./agents"]`
**Example**: `"./agents/code-reviewer.md"`

Path to an agent file, relative to the plugin root — or an array of such paths. Directories are not accepted; each entry must point at an agent `.md` file. When set, the default `agents/` directory is not auto-loaded; list its files here too if you want both.

**`claude plugin details` (CC 2.1.334).** Agents that `plugin.json` names by file are listed by `claude plugin details`. Before CC 2.1.334 they were left out of its output, so on older versions do not take a missing agent there as proof that the path is wrong.

**Use cases**:

- Grouping agents by specialization
- Separating general-purpose from task-specific agents
- Loading agents from plugin dependencies

#### hooks

**Type**: String (path to JSON file) or Object (inline configuration)
**Default**: `"./hooks/hooks.json"`

Hook configuration location or inline definition.

**File path**:

```json
{
  "hooks": "./config/hooks.json"
}
```

**Inline configuration**:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Write",
        "hooks": [
          {
            "type": "command",
            "command": "bash \"${CLAUDE_PLUGIN_ROOT}/scripts/validate.sh\"",
            "timeout": 30
          }
        ]
      }
    ]
  }
}
```

**Use cases**:

- Simple plugins: Inline configuration (< 50 lines)
- Complex plugins: External JSON file
- Multiple hook sets: Separate files for different contexts

#### mcpServers

**Type**: String (path to JSON file) or Object (inline configuration)
**Default**: `./.mcp.json`

MCP server configuration location or inline definition.

**File path**:

```json
{
  "mcpServers": "./.mcp.json"
}
```

**Inline configuration**:

```json
{
  "mcpServers": {
    "github": {
      "command": "node",
      "args": ["${CLAUDE_PLUGIN_ROOT}/servers/github-mcp.js"],
      "env": {
        "GITHUB_TOKEN": "${GITHUB_TOKEN}"
      }
    }
  }
}
```

**Use cases**:

- Simple plugins: Single inline server (< 20 lines)
- Complex plugins: External `.mcp.json` file
- Multiple servers: Always use external file

#### lspServers

**Type**: String (path to a JSON file), Object (inline, keyed by language), or Array of either
**Default**: `.lsp.json` at the plugin root, loaded together with every declared source

LSP server configuration, keyed by language, providing go-to-definition, find-references, and hover for matching files.

**Inline configuration**:

```json
{
  "name": "my-plugin",
  "lspServers": {
    "python": {
      "command": "pyright-langserver",
      "args": ["--stdio"],
      "extensionToLanguage": {
        ".py": "python",
        ".pyi": "python"
      }
    }
  }
}
```

**Use cases**:

- Bundling a language server so plugin users get code intelligence without separate setup
- Configuring extension-to-language mapping for languages with multiple file extensions

See `../../lsp-integration/overview.md` for the full configuration reference, including the separate `.lsp.json` file format.

#### outputStyles

**Type**: String or Array of strings
**Default**: `["./output-styles"]`
**Example**: `"./styles"`

Path(s) to output style definition files or directories.

**Single path**:

```json
{
  "outputStyles": "./styles"
}
```

**Multiple paths**:

```json
{
  "outputStyles": ["./styles/default.md", "./styles/compact.md"]
}
```

**Behavior**: Replaces the default `output-styles/` auto-load — the directory is not auto-loaded once this field is set. List its files here too if you want both.

Output style files are markdown with YAML frontmatter (`name`, `description`, `keep-coding-instructions`). See `output-styles.md` for the complete frontmatter schema.

**Use cases**:

- Providing domain-specific formatting (e.g., concise code review output)
- Bundling multiple style options for users to choose from
- Offering specialized output modes for different workflows

### experimental (CC 2.1.129)

**Type**: Object

Experimental plugin components are declared under the `"experimental"` key in plugin.json. Three components live there: `themes`, `evals`, and `monitors`. Fields under `experimental` may change shape without a deprecation cycle.

```json
{
  "name": "my-plugin",
  "version": "1.0.0",
  "experimental": {
    "themes": ["./themes/"],
    "evals": "evals",
    "monitors": "./monitors/monitors.json"
  }
}
```

Top-level `themes` and `monitors` also load, and `claude plugin validate` accepts them with a deprecation warning:

```text
themes: 'themes' is an experimental component; declare it under 'experimental.themes'
instead of at the top level. Top-level still loads for now but will be removed in a
future release.
```

Declare both under `experimental` so the plugin keeps working once the top-level form is removed.

#### experimental.themes

**Type**: String (path to a themes directory or file) or Array of such paths
**Default**: `["./themes"]`

Custom UI themes for Claude Code.

```json
{
  "experimental": {
    "themes": ["./themes/dark.json", "./themes/light.json"]
  }
}
```

**Behavior**: Replaces the default `themes/` auto-load — the directory is not auto-loaded once this field is set. List its files here too if you want both.

#### experimental.evals (CC 2.1.269)

**Type**: String (path to the eval case directory, relative to the plugin root) or Array of such paths
**Default**: `"evals"`

Directory of eval cases for the `claude plugin eval` harness. When an array is given, its first entry is the case directory.

```json
{
  "experimental": {
    "evals": "evals"
  }
}
```

`--eval-dir <dir>` overrides this per run, and `--disallow-tools` (or a case's `disallowed_tools` field) keeps built-in tools such as Agent out of the runs (CC 2.1.299). Since CC 2.1.299 a run that ends on an API error scores 0 and makes the suite exit 1. See [Plugin Eval](../../skill-development/references/skill-loading-and-runtime.md#plugin-eval-claude-plugin-eval--generally-available-cc-21269) for the case layout and grader types.

#### experimental.monitors

**Type**: String (path to a JSON file containing the monitors array) or Array of inline monitor objects
**Added**: CC 2.1.105 (top-level), CC 2.1.129 (under `experimental`)
**Default**: `"./monitors/monitors.json"`

Background watch scripts the host arms as persistent Monitor tasks. They run unsandboxed, at the same trust tier as hooks, and stream events as chat notifications without the model having to arm them.

**File path**:

```json
{
  "experimental": {
    "monitors": "./monitors/monitors.json"
  }
}
```

**Inline definitions**:

```json
{
  "experimental": {
    "monitors": [
      {
        "name": "build-watch",
        "command": "bash \"${CLAUDE_PLUGIN_ROOT}/scripts/watch-build.sh\"",
        "description": "Reports build failures as they happen",
        "when": "always"
      }
    ]
  }
}
```

Each entry requires `name`, `command`, and `description`. `when` is optional and defaults to `"always"`, which arms the monitor at session start and on plugin reload; `"on-skill-invoke:<skill>"` arms it the first time that skill is dispatched. Monitor names must be unique within a plugin.

**Behavior**: Replaces the default `monitors/monitors.json` auto-load — that file is read only when the field is omitted. If the default file exists but cannot be read, the plugin reports the failure instead of silently skipping it (CC 2.1.268).

**Availability (CC 2.1.310)**: On Amazon Bedrock, Claude Platform on AWS, Google Vertex AI, or Microsoft Foundry, or with `DISABLE_TELEMETRY` or `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` set, plugin monitors and the Monitor tool run only on CC 2.1.310 or later. On older versions in those environments a plugin's monitors do not arm, so a plugin that depends on them should say so or degrade gracefully.

**Host-armed monitors run for the session lifetime.** A manifest monitor's process is kept alive by the host for as long as the session lasts, and the entry takes no timeout field — the schema is exactly `name`, `command`, `description`, and `when`. Do not build re-arm logic into a monitor script on the assumption that the host will let it expire. Since CC 2.1.317, exiting Claude Code skips the "Background work is running" prompt for plugin monitors, so a running monitor no longer makes the user confirm the exit; a monitor script should not count on that prompt to finish its work.

**Environment:** monitor processes do not receive `CLAUDE_PLUGIN_OPTION_<KEY>` variables, and `${user_config.*}` is rejected in `command`. A monitor that needs a configured value must obtain it on its own (see userConfig, Accessing configured values).

This is the opposite of the model-armed **Monitor tool**, whose watches always carry a deadline (CC 2.1.271) and must be re-armed. That distinction matters when porting a watch between the two: see [Monitor tool deadlines](../../agent-development/references/advanced-agent-fields.md#tools-field-version-behaviors) for the tool-side rules.

**Important: Silence is NOT success.** Unlike hooks where no output means success, monitors must actively output events to the Monitor tool. A silent monitor provides no value — design monitors to regularly emit status updates or event notifications.

**When to use monitors vs hooks**:

| Use Case                     | Monitors | Hooks   |
| ---------------------------- | -------- | ------- |
| Long-running background task | ✅       | ❌      |
| Event-driven response        | ❌       | ✅      |
| File system watching         | ✅       | ❌      |
| Tool validation              | ❌       | ✅      |
| Streaming output             | ✅       | ❌      |

**Output format**: Each stdout line from a monitor command is delivered to the model as a task notification.

### defaultEnabled (CC 2.1.154)

**Type**: Boolean
**Default**: `true`

Specifies whether the plugin is enabled by default after installation:

```json
{
  "name": "my-plugin",
  "defaultEnabled": false
}
```

**Values:**

- `true` (default) — Plugin is enabled immediately after installation
- `false` — Plugin is installed but disabled; users must manually enable it via `/plugin` command

**Use cases for `defaultEnabled: false`:**

- Plugins with significant resource requirements
- Plugins that require configuration before use
- Optional extensions that users should explicitly opt into
- Plugins with security-sensitive capabilities that users should consciously enable

### engines (CC 2.1.323)

**Type**: Object
**Key**: `"claude-code"`, a Claude Code version range

States which Claude Code versions the plugin supports:

```json
{
  "name": "my-plugin",
  "version": "2.0.0",
  "engines": {
    "claude-code": ">=2.1.323"
  }
}
```

Since CC 2.1.323, a plugin outside its stated range is not installed, updated, or loaded. When several versions of the plugin are available, install and update pick the newest version whose range fits the running Claude Code. Use it when a release depends on behavior a given Claude Code version introduced, for example a mod API or hook field; older plugin versions with a wider range stay installable on older Claude Code builds.

Claude Code versions before 2.1.323 do not apply the range. The official manifest reference does not list `engines` yet, so the accepted range syntax is not documented upstream; the example uses a plain `>=` bound. Test the manifest with `claude plugin validate` on the Claude Code version you target.

### dependencies and optionalDependencies (CC 2.1.331)

**Type**: Array

`dependencies` names other plugins this plugin needs. Per the official manifest reference, each entry is `"name"`, `"name@marketplace"`, or an object `{ "name", "marketplace", "version" }`.

Since CC 2.1.331, `optionalDependencies` names plugins that install along with the plugin listing them but can be disabled or uninstalled on their own. The changelog does not give its schema and the official manifest reference does not list it yet; the example assumes it takes the same entry forms as `dependencies`.

```json
{
  "name": "my-plugin",
  "dependencies": ["shared-utils@my-marketplace"],
  "optionalDependencies": ["extra-formatters@my-marketplace"]
}
```

Use `optionalDependencies` for companions the plugin works without, so users can drop them without breaking it. Since CC 2.1.331 the plugin auto-update notice names plugins it newly installs as dependencies, separately from updated plugins. Clients before CC 2.1.331 do not know the field; check it with `claude plugin validate` on the oldest version you support.

### userConfig

**Type**: Object

Declares user-configurable values in `.claude-plugin/plugin.json`. Each key is an option name; each value is an option definition.

```json
{
  "name": "plugin-name",
  "userConfig": {
    "API_ENDPOINT": {
      "type": "string",
      "title": "API endpoint",
      "description": "Base URL of your team API",
      "required": true,
      "default": "https://api.example.com"
    },
    "API_TOKEN": {
      "type": "string",
      "title": "API token",
      "description": "Token used to authenticate API calls",
      "required": true,
      "sensitive": true
    },
    "MAX_RESULTS": {
      "type": "number",
      "title": "Maximum results",
      "description": "How many results to request per call",
      "default": 20,
      "min": 1,
      "max": 100
    },
    "VERBOSE": {
      "type": "boolean",
      "title": "Verbose logging",
      "description": "Write detailed logs to stderr",
      "default": false
    },
    "WORKSPACE_DIR": {
      "type": "directory",
      "title": "Workspace directory",
      "description": "Directory the plugin scans for projects"
    },
    "CONFIG_FILE": {
      "type": "file",
      "title": "Config file",
      "description": "Path to an existing configuration file"
    },
    "WATCH_PATHS": {
      "type": "string",
      "title": "Watched paths",
      "description": "Paths the plugin watches for changes",
      "multiple": true,
      "default": ["src", "lib"]
    }
  }
}
```

**Option keys** must be valid identifiers — letters, digits, and underscore, with no leading digit (`^[A-Za-z_]\w*$`). They become `CLAUDE_PLUGIN_OPTION_<KEY>` environment variables, so uppercase names read best. Do not name an option `constructor` or `prototype`: before CC 2.1.295 such an option always read as its default and editing it never reloaded the plugin, and before CC 2.1.296 a `sensitive` option with either name was deleted by the next save of the plugin's options.

**Option fields:**

| Field | Type | Required | Meaning |
| --- | --- | --- | --- |
| `type` | `string`, `number`, `boolean`, `directory`, `file` | Yes | Type of the configuration value |
| `title` | string | Yes | Human-readable label shown in the config dialog |
| `description` | string | Yes | Help text shown beneath the field in the config dialog |
| `required` | boolean | No | When `true`, validation fails if the field is empty |
| `default` | string, number, boolean, or string array | No | Value used when the user provides nothing |
| `multiple` | boolean | No | For `string` type: accept an array of strings. Before CC 2.1.334, saving the plugin's options turned an untouched list option into one string |
| `options` | string array | No | For `string` type: the only values the field takes. `/config` shows the field as a picker over them |
| `sensitive` | boolean | No | Masks dialog input and stores the value in secure storage instead of `settings.json` |
| `min` | number | No | Minimum value (`number` type only) |
| `max` | number | No | Maximum value (`number` type only) |

The option schema is strict: any key outside this table fails validation with `userConfig.<KEY>: Invalid input`. Omitting `type`, `title`, or `description` fails with `userConfig.<KEY>.<field>: Invalid input`.

**Constrained choices use `options`.** A `string` option that should accept only a fixed set of values declares them in `options`, and `/config` renders the field as a picker over that list instead of a free-text box:

```json
{
  "userConfig": {
    "LOG_LEVEL": {
      "type": "string",
      "title": "Log level",
      "description": "Verbosity of the plugin's own logging",
      "options": ["debug", "info", "warn", "error"],
      "default": "info"
    }
  }
}
```

A stored value outside the list counts as **unset** rather than raising a validation error — the plugin sees no `CLAUDE_PLUGIN_OPTION_<KEY>` variable at all, exactly as if the user had never configured it. Pair `options` with `default` so an out-of-list value falls back to something usable, and with `required: true` when the plugin cannot run without a valid choice.

**Accessing configured values:**

- In MCP/LSP server configs, exec-form hook `args`, and skill/agent content: `${user_config.KEY}`. Sensitive values are substituted in MCP/LSP server configs and exec-form hook `args`; only in skill and agent content is substitution limited to non-sensitive values, and a sensitive value there becomes a placeholder. In skill and agent content, an option the user has not set takes its declared `default` since CC 2.1.334; before that the default was not used there, so give such text a sensible reading when the value is missing on older versions
- Shell-form hook commands (a plain `command` string without `args`), monitor commands, and MCP `headersHelper` commands reject `${user_config.*}` since CC 2.1.207 (shell-injection fix). For a shell-form hook, use exec form or read `$CLAUDE_PLUGIN_OPTION_<KEY>` inside the script. Monitors and `headersHelper` scripts receive no option values at all, so they must obtain the value on their own
- As environment variables in hook processes: `CLAUDE_PLUGIN_OPTION_<KEY>`, exported for every option. Monitor processes and `headersHelper` scripts do not get them

**Install-time behavior:** `claude plugin install` does not prompt for these values. Installation succeeds and prints `<N> userConfig option(s) not yet set — run /plugin configure <plugin> in Claude Code, or pass --config KEY=VALUE.` (with `(<M> required)` appended when some options are `required: true`). Until the options are set, the session has no `CLAUDE_PLUGIN_OPTION_*` variables at all — hooks and servers must handle their absence. For unattended installs, pass `--config KEY=VALUE` once per option:

```bash
claude plugin install my-plugin@my-marketplace \
  --config API_ENDPOINT=https://api.example.com \
  --config MAX_RESULTS=50
```

**`unsetOptionCount` (CC 2.1.323):** the `claude plugin install --json` result includes `unsetOptionCount`, the number of `userConfig` options not yet set, so an install script can tell whether a configure step is still needed without parsing the message text.

**After install (CC 2.1.285):** `claude plugin configure <plugin>` shows a plugin's options and which of them are unset. With `--values-stdin` it saves new values read from stdin instead, which gives scripts a post-install path that does not need `/plugin configure`:

```bash
claude plugin configure my-plugin@my-marketplace
claude plugin configure my-plugin@my-marketplace --values-stdin < values.json
```

**Bundled `.mcpb` server settings (CC 2.1.285):** A key written `<server>.<key>` (for example `--config my-server.api_url=https://api.example.com`) sets a setting that a bundled `.mcpb` MCP server declares in its own `user_config`, so the server starts without a visit to `/plugin` → Configure. A bundled `.mcpb` server that still needs configuration is reported by `/plugin`, the install message, and `claude plugin install`; before CC 2.1.285 it was skipped silently.

**Storage:**

- Non-sensitive values: `settings.json` under `pluginConfigs[<plugin-id>].options`
- Sensitive values (`sensitive: true`): the existing `Claude Code-credentials` keychain item (macOS) or `~/.claude/.credentials.json` elsewhere, keyed `pluginSecrets/<plugin>@<marketplace>/<KEY>` — not a separate keychain entry. Uninstalling the plugin clears its `pluginSecrets` entries.

> **CC 2.1.207 Breaking Change:** `pluginConfigs` are no longer read from project-level `.claude/settings.json`. Only user settings (`~/.claude/settings.json`), `--settings` flag, and managed settings are honored. Plugin developers should document this restriction and guide users to store configuration in user settings.

**Constraints:** Keychain storage has an approximately 2KB total limit for sensitive values. Keep sensitive values small.

### Plugin Environment Variables

Claude Code sets these variables for plugin hooks. Of the variables in this table, plugin MCP/LSP server configuration expands `CLAUDE_PLUGIN_ROOT`, `CLAUDE_PLUGIN_DATA`, and `CLAUDE_PROJECT_DIR` in `command`, each `args` entry, and `env` values, plus `url` and `headers` values for remote MCP servers and `workspaceFolder` for LSP servers. The same fields also expand the user's own environment variables (`${MY_API_KEY}`, with `${VAR:-default}` fallbacks; only the braced form expands, a bare `$VAR` stays literal) and `${user_config.KEY}` values, sensitive ones included. See `../../mcp-integration/overview.md` (Environment Variable Expansion). On CC 2.1.319-2.1.322 a plugin-provided `subagentStatusLine` command (set through the plugin's `settings.json`) also had `${CLAUDE_PLUGIN_ROOT}` substituted; CC 2.1.323 removed the `subagentStatusLine` setting. See `advanced-topics.md` (Per-Subagent Status Line).

| Variable | Value |
| --- | --- |
| `CLAUDE_PLUGIN_ROOT` | The plugin's own directory — use it for every intra-plugin path |
| `CLAUDE_PLUGIN_DATA` | `~/.claude/plugins/data/<plugin>-<marketplace>`, a per-plugin state directory |
| `CLAUDE_PROJECT_DIR` | The project root the session runs in. Set for plugin hooks; expanded in plugin MCP/LSP server configuration |
| `CLAUDE_PLUGIN_OPTION_<KEY>` | One variable per `userConfig` option, holding its configured value. Absent until the option is set |

`CLAUDE_PLUGIN_DATA` is where a plugin keeps state that must survive across sessions — caches, databases, logs, counters. The directory is created when the plugin is installed and removed when it is uninstalled, so nothing inside it survives a reinstall. It is plugin-only: hooks declared in skill frontmatter receive `${CLAUDE_PLUGIN_ROOT}` but not `${CLAUDE_PLUGIN_DATA}`.

## Path Resolution

### Relative Path Rules

All paths in component fields must follow these rules:

1. **Must be relative**: No absolute paths
2. **Must start with `./`**: Indicates relative to plugin root. Exceptions: `skills` also accepts `"."`, and `mcpServers` also accepts an `https://` bundle URL. `experimental.evals` is not a component path and works with or without `./`
3. **Cannot use `../`**: No parent directory navigation
4. **Forward slashes only**: Even on Windows

**Examples**:

- ✅ `"./commands"`
- ✅ `"./src/commands"`
- ✅ `"./configs/hooks.json"`
- ❌ `"/Users/name/plugin/commands"`
- ❌ `"commands"` (missing `./`)
- ❌ `"../shared/commands"`
- ❌ `".\\commands"` (backslash)

### Resolution Order

When Claude Code loads components, the manifest decides which locations are scanned at all — see the table under "Component Path Fields" for the per-field rule.

1. **Replacing fields** (`commands`, `agents`, `outputStyles`, `experimental.themes`, `experimental.monitors`): only the paths named in the manifest are scanned. The matching default directory is skipped. For `commands`, `agents`, `outputStyles`, and `experimental.themes`, Claude Code reports the skipped directory as shadowed: `Plugin <name>: <dir>/ folder exists but is not auto-loaded because the manifest sets "<field>"`. `experimental.monitors` and `workflows` replace their default silently — no message names them.

2. **Adding field** (`skills`): the default `skills/` directory is scanned first, then every path named in the manifest.

3. **Merging fields** (`hooks`, `mcpServers`, `lspServers`): the default file is read and every declared source combines with it.

4. **Registration**: all discovered components register with no overwriting. Name conflicts cause errors.

## Validation

### Manifest Validation

Claude Code validates the manifest on plugin load:

**Syntax validation**:

- Valid JSON format
- No syntax errors
- Correct field types

**Field validation**:

- `name` field present and valid format
- `version` is a string (if present); it is not checked against semantic versioning
- Component paths are relative with `./` prefix (exceptions: `skills` accepts `"."`, `mcpServers` accepts an `https://` bundle URL)
- URLs are valid (if present)

**Malformed display fields no longer block loading (CC 2.1.326).** An enabled plugin that was refused for a malformed display field such as `author` or `homepage` now loads, with its hooks and MCP servers; the bad field is ignored, and `/plugin` and `claude plugin list` show a note naming it. Administrators should check the plugins they deploy, since a plugin that used to be refused now runs. Fix such fields rather than relying on the refusal.

**Component validation**:

- Referenced paths exist
- Hook and MCP configurations are valid
- No circular dependencies

### `claude plugin validate` Checks (CC 2.1.281-2.1.283)

`claude plugin validate <plugin-dir>` runs these checks before any session loads the plugin:

- **Component paths stay inside the plugin (CC 2.1.283).** Validation fails when an `outputStyles`, `themes`, `monitors`, or `lspServers` path (including `experimental.themes` and `experimental.monitors`) is missing or points outside the plugin directory. Earlier versions passed such plugins.
- **Files that never load because of their extension (CC 2.1.353).** `claude plugin validate --strict` fails a `commands`, `outputStyles`, or `workflows` file named in `plugin.json` whose extension means it never loads. Before CC 2.1.353 `--strict` passed such a file. Point those fields at files with the extension their loader reads, such as `.md` for commands.
- **Unsafe paths and links (CC 2.1.325).** Plugin loading skips, and `claude plugin validate` reports, some unsafe paths and links in a plugin's folder. Per the official docs, this covers paths that escape the plugin directory. The validator itself does not follow symlinks: it skips a linked entry inside `skills`, `agents`, or `commands` and warns how many it skipped that a session would load. A link within the plugin still works at run time, but the validator does not check its content.
- **MCP server checks (CC 2.1.281).** For `.mcp.json` and inline `mcpServers`:
  - Errors: an entry Claude Code would silently drop when it loads the plugin; a `${user_config.KEY}` reference to an option the manifest's `userConfig` does not declare; a remote `url` that is not a valid absolute URL.
  - Warnings: an `http://` or `ws://` URL to a non-loopback host; a header value that looks like a literal credential. Move credentials into `userConfig` with `sensitive: true` or into an environment variable.
- **Unquoted `${CLAUDE_PLUGIN_ROOT}` in shell-form hooks (CC 2.1.281).** A hook `command` with no `args` runs through a shell, and an unquoted placeholder splits into several words when the plugin path contains a space. The validator warns: `Shell command uses ${CLAUDE_PLUGIN_ROOT} without quotes`. Wrap the placeholder in double quotes, `"command": "bash \"${CLAUDE_PLUGIN_ROOT}/scripts/validate.sh\""`, or use exec form, `{"command": "bash", "args": ["${CLAUDE_PLUGIN_ROOT}/scripts/validate.sh"]}`.
- **Listing metadata keys (CC 2.1.281).** The keys under "Listing metadata fields" above are accepted rather than reported as unknown.
- **Hook failures name the plugin (CC 2.1.281).** Not a validator check, but related: at run time, plugin hook-failure errors now name the offending plugin.
- **README install line (CC 2.1.295).** When the plugin's README has no install line, the validator prints the line to paste. This is advice only: it never changes the exit code, even with `--strict`.
- **TypeScript hooks modules are type-checked (CC 2.1.323).** For a mod, the validator type-checks the hooks module. Each type finding is a warning, so plain validation still passes, but `--strict` fails on it. See `advanced-topics.md` (Function-Hook Plugins) for the other mod checks.
- **Deprecated `agent` setting (CC 2.1.323).** A plugin whose `settings.json` sets `agent` gets a deprecation warning here, at startup, and in `claude plugin list`. The setting still applies. See `advanced-topics.md` (Per-Subagent Status Line).
- **`Runs` list (CC 2.1.333).** The output lists the commands and servers that the plugin's or marketplace's own files name. Read it before publishing as a summary of what the plugin will run on a user's machine; anything unexpected in it is worth explaining in the README.
- **Names a mod registers (CC 2.1.333).** For a mod, the validator lists the names spelled at its `$.command.register`, `$.tool.register`, and `$.agent.register` calls, and `--json` carries them too, with a mark on calls that may register other names than the ones listed.
- **`ui.key` hooks that may take Enter (CC 2.1.333).** The validator lists mods whose `ui.key` hook may take the Enter key in the prompt box, which can stop the person from sending a prompt. Narrow such a hook's matcher, or pass Enter on.
- **Files in `bin/` (CC 2.1.336, CC 2.1.346).** The validator reports a plugin with files in its `bin/` folder, which claude.ai refuses. In CC 2.1.336-2.1.345 it is a warning and `--strict` fails such a plugin; since CC 2.1.346 it is a note, so `--strict` no longer fails on it. See `../../command-development/references/marketplace-considerations.md`.

Marketplace-level checks (plugin and marketplace names Claude Code cannot install, CC 2.1.283; custom-named marketplace files, CC 2.1.318) are covered in `../../marketplace-structure/overview.md` (Validation).

**Plugin and marketplace in one folder (CC 2.1.289).** When the directory passed to `claude plugin validate` holds both `.claude-plugin/marketplace.json` and `.claude-plugin/plugin.json`, Claude Code validates the marketplace and also the plugin's manifest and component files. Before CC 2.1.289 it skipped the plugin.

### Common Validation Errors

**Invalid name format**:

```json
{
  "name": "My Plugin" // ❌ Contains spaces
}
```

Fix: Use kebab-case

```json
{
  "name": "my-plugin" // ✅
}
```

**Absolute path**:

```json
{
  "commands": "/Users/name/commands" // ❌ Absolute path
}
```

Fix: Use relative path

```json
{
  "commands": "./commands" // ✅
}
```

**Missing ./ prefix**:

```json
{
  "hooks": "hooks/hooks.json" // ❌ No ./
}
```

Fix: Add ./ prefix

```json
{
  "hooks": "./hooks/hooks.json" // ✅
}
```

A version such as `"1.0"` is not an error, because Claude Code does not check `version` against semver. MAJOR.MINOR.PATCH, such as `"1.0.0"`, is still recommended.

## Minimal vs. Complete Examples

### Minimal Plugin

Bare minimum for a working plugin:

```json
{
  "name": "hello-world"
}
```

Relies entirely on default directory discovery.

### Recommended Plugin

Good metadata for distribution:

```json
{
  "name": "code-review-assistant",
  "version": "1.0.0",
  "description": "Automates code review with style checks and suggestions",
  "author": {
    "name": "Jane Developer",
    "email": "jane@example.com"
  },
  "homepage": "https://docs.example.com/code-review",
  "repository": "https://github.com/janedev/code-review-assistant",
  "license": "MIT",
  "keywords": ["code-review", "automation", "quality", "ci-cd"]
}
```

### Complete Plugin

Full configuration with all features:

```json
{
  "name": "enterprise-devops",
  "version": "2.3.1",
  "description": "Comprehensive DevOps automation for enterprise CI/CD pipelines",
  "author": {
    "name": "DevOps Team",
    "email": "devops@company.com",
    "url": "https://company.com/devops"
  },
  "homepage": "https://docs.company.com/plugins/devops",
  "repository": "https://github.com/company/devops-plugin.git",
  "license": "Apache-2.0",
  "keywords": [
    "devops",
    "ci-cd",
    "automation",
    "kubernetes",
    "docker",
    "deployment"
  ],
  "commands": ["./commands", "./admin-commands"],
  "agents": [
    "./specialized-agents/kubernetes-expert.md",
    "./specialized-agents/security-auditor.md"
  ],
  "hooks": "./config/hooks.json",
  "mcpServers": "./.mcp.json"
}
```

## Best Practices

### Metadata

1. **Always include version**: Track changes and updates
2. **Write clear descriptions**: Help users understand plugin purpose
3. **Provide contact information**: Enable user support
4. **Link to documentation**: Reduce support burden
5. **Choose appropriate license**: Match project goals

### Paths

1. **Use defaults when possible**: Minimize configuration
2. **Organize logically**: Group related components
3. **Document custom paths**: Explain why non-standard layout used
4. **Test path resolution**: Verify on multiple systems

### Maintenance

1. **Bump version on changes**: Follow semantic versioning
2. **Update keywords**: Reflect new functionality
3. **Keep description current**: Match actual capabilities
4. **Maintain changelog**: Track version history
5. **Update repository links**: Keep URLs current

### Distribution

1. **Complete metadata before publishing**: All fields filled
2. **Test on clean install**: Verify plugin works without dev environment
3. **Validate manifest**: Use validation tools
4. **Include README**: Document installation and usage
5. **Specify license file**: Include LICENSE file in plugin root
