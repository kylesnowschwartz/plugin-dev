
# Marketplace Structure

A plugin marketplace is a catalog of available plugins that enables centralized discovery, version management, and distribution. This topic covers creating and maintaining marketplaces for team or community plugin distribution.

## Overview

Marketplaces provide:

- **Centralized discovery** - Browse plugins from multiple sources in one place
- **Version management** - Track and update plugin versions automatically
- **Team distribution** - Share required plugins across an organization
- **Flexible sources** - Support for relative paths, GitHub repos, and git URLs

### When to Create a Marketplace vs. a Plugin

| Create a Plugin                     | Create a Marketplace                 |
| ----------------------------------- | ------------------------------------ |
| Single-purpose extension            | Collection of related plugins        |
| Used directly by end users          | Distributes multiple plugins         |
| One team or individual maintains it | Curates plugins from various sources |
| Installed via `/plugin install`     | Added via `/plugin marketplace add`  |

## Directory Structure

Place `marketplace.json` in the `.claude-plugin/` directory at the repository root:

```text
marketplace-repo/
├── .claude-plugin/
│   └── marketplace.json      # Required: Marketplace manifest
├── plugins/                  # Optional: Local plugin directories
│   ├── plugin-one/
│   │   └── .claude-plugin/
│   │       └── plugin.json
│   └── plugin-two/
│       └── .claude-plugin/
│           └── plugin.json
└── README.md                 # Recommended: Marketplace documentation
```

## Marketplace Schema

The `marketplace.json` manifest defines the marketplace and its available plugins.

### Required Fields

| Field     | Type   | Description                                    |
| --------- | ------ | ---------------------------------------------- |
| `name`    | string | Marketplace identifier (kebab-case, no spaces) |
| `owner`   | object | Marketplace maintainer information             |
| `plugins` | array  | List of available plugin entries               |

### Owner Object

```json
{
  "owner": {
    "name": "Team Name",
    "email": "team@example.com",
    "url": "https://github.com/team"
  }
}
```

### Optional Metadata

```json
{
  "metadata": {
    "description": "Brief marketplace description",
    "version": "1.0.0",
    "pluginRoot": "./plugins"
  }
}
```

The `pluginRoot` field is prefixed only to bare-name plugin sources (e.g. `"source": "my-plugin"`); it does not apply to `./relative/path` sources, which always resolve from the marketplace root.

```json
// metadata.pluginRoot: "./plugins"
{ "name": "my-plugin", "source": "my-plugin" }        // resolves to <marketplace>/plugins/my-plugin
{ "name": "my-plugin", "source": "./plugins/my-plugin" } // resolves to <marketplace>/plugins/my-plugin
{ "name": "my-plugin", "source": "./my-plugin" }       // WRONG: resolves to <marketplace>/my-plugin, ignoring pluginRoot
```

## Plugin Entry Format

Each plugin in the `plugins` array requires:

| Field    | Type             | Description                                               |
| -------- | ---------------- | --------------------------------------------------------- |
| `name`   | string           | Plugin identifier (kebab-case, unique within marketplace) |
| `source` | string or object | Where to fetch the plugin                                 |

### Optional Plugin Fields

Standard metadata fields:

- `description` - Brief plugin description
- `version` - Plugin version (semver)
- `author` - Author information object
- `homepage` - Documentation URL
- `repository` - Source code URL
- `license` - SPDX license identifier
- `keywords` - Tags for discovery
- `category` - Plugin category
- `tags` - Additional searchability tags

Component configuration fields:

- `commands` - Custom paths to command files or directories
- `agents` - Custom paths to agent files
- `hooks` - Inline hooks configuration object. A file path or an array never loads in a marketplace entry, and `claude plugin validate` warns about it since CC 2.1.349
- `mcpServers` - MCP server configurations

For complete field reference, see `references/schema-reference.md`.

## Plugin Sources

### Relative Paths

For plugins within the same repository:

```json
{
  "name": "my-plugin",
  "source": "./plugins/my-plugin"
}
```

### GitHub Repositories

```json
{
  "name": "github-plugin",
  "source": {
    "source": "github",
    "repo": "owner/plugin-repo"
  }
}
```

### Git URLs

For GitLab, Bitbucket, or self-hosted git:

```json
{
  "name": "git-plugin",
  "source": {
    "source": "url",
    "url": "https://gitlab.com/team/plugin.git"
  }
}
```

### npm Packages

```json
{
  "name": "npm-plugin",
  "source": {
    "source": "npm",
    "package": "@acme/claude-plugin",
    "version": "^1.4.0"
  }
}
```

`version` takes a version or range, and `registry` sets a custom registry URL. **Since CC 2.1.275, npm plugins are fetched with `npm pack --ignore-scripts` and integrity-verified, so the package's install scripts (`preinstall`, `install`, `postinstall`, `prepare`) never run.** Publish the plugin already built. Anything generated on the user's machine belongs in a `SessionStart` hook that writes to `${CLAUDE_PLUGIN_DATA}`. **Since CC 2.1.286, installs refuse npm sources that are git repositories or folders, and install plugin dependencies only from registry packages.** An npm source must name a package published to a registry; use a `github`, `url`, or archive source for anything that is not. **Since CC 2.1.354, plugins installed from npm need npm 7 or later** on the user's machine; a wrapper around `npm` has to pass on `NODE_OPTIONS` and stay in the same folder.

**Git LFS (CC 2.1.274):** GitHub and git URL sources, and the marketplace repository itself, are cloned with Git LFS files left as pointer files. Keep runtime files out of LFS. A user who needs the content runs `git lfs pull` in the checkout.

### Pinning to Specific Versions

Lock plugins to exact versions for reproducibility:

```json
{
  "name": "github-plugin",
  "source": {
    "source": "github",
    "repo": "owner/plugin-repo",
    "ref": "v1.2.0",
    "sha": "abc123def456..."
  }
}
```

- `ref` — Branch, tag, or (CC 2.1.325) the full SHA of a commit on a branch or tag. Clients older than CC 2.1.325 cannot clone a SHA pin, so the marketplace stops loading for them; the official reference gives v2.1.324 as the minimum, a version with no release notes. See `references/schema-reference.md`
- `sha` — Exact commit SHA for integrity verification

`hostPattern` is not a plugin source. It is a regular expression used in the managed settings `strictKnownMarketplaces` and `blockedMarketplaces`, for example `{ "source": "hostPattern", "hostPattern": "^git\\.example\\.com$" }`.

### Command Sources (CC 2.1.229)

Execute a local command that outputs a plugin directory path:

```json
{
  "name": "dynamic-plugin",
  "source": {
    "source": "command",
    "command": "/usr/local/bin/fetch-plugin --name dynamic-plugin"
  }
}
```

The command must emit exactly one absolute plugin-directory path to stdout and finish populating the directory before exiting. Commands are re-resolved for installs, updates, and once-per-session background checks. See `references/schema-reference.md` for full documentation.

## Strict vs. Non-Strict Mode

The `strict` field controls whether plugins must have their own `plugin.json`:

| Mode                     | Behavior                                                              |
| ------------------------ | --------------------------------------------------------------------- |
| `strict: true` (default) | Plugin must include `plugin.json`; marketplace entry supplements it   |
| `strict: false`          | `plugin.json` optional; marketplace entry serves as complete manifest |

Use `strict: false` when:

- Curating external plugins without modifying their source
- Providing all metadata in the marketplace entry
- Plugin directories contain only commands/agents/skills without manifest

```json
{
  "name": "external-plugin",
  "source": {
    "source": "github",
    "repo": "external/plugin"
  },
  "description": "Complete metadata here",
  "version": "2.0.0",
  "strict": false
}
```

## Enterprise Features

### Managed Marketplace Restrictions

Organizations can restrict plugin sources via managed settings:

- `strictKnownMarketplaces` — A **list** of approved marketplace entries; only plugins from entries on the list are allowed. Not a boolean
- `extraKnownMarketplaces` — Add organization-approved marketplace URLs in managed settings

**Managed `extraKnownMarketplaces` take over their names (CC 2.1.321).** A marketplace name declared in managed `extraKnownMarketplaces` cannot be added from another source, an entry with that name from elsewhere is hidden, and the plugins the declared marketplace lists are reinstalled from it. When the take-over replaces a marketplace the user added from an undeclared source, its saved data is set aside for `cleanupPeriodDays`, and its plugin options and secrets are kept until the user runs `claude plugin restore-set-aside`. A plugin published under a marketplace name that an organization also declares therefore comes from the organization's source for its users, and options set against the old source do not carry over automatically.

**Managed marketplaces will auto-update by default (announced in CC 2.1.331).** The CC 2.1.331 changelog announces that in a release on or after November 30, 2026, marketplaces in managed `extraKnownMarketplaces` will auto-update by default. To opt one out, set `"autoUpdate": false` on its entry. Since CC 2.1.329, `/status` has a "Marketplace auto-update" row that names managed marketplaces that get no automatic updates, and why. This is an announced default, not current behavior as of CC 2.1.332.

**`prependPlugins`, `appendPlugins`, and `pluginDigests` (CC 2.1.325).** Plugins of a remote marketplace that managed settings declare, enable, and list in `prependPlugins` or `appendPlugins` count as the organization's. `pluginDigests` is deprecated and ignored.

**`pluginRedirects` (CC 2.1.352).** A managed setting that moves users from a plugin to a vetted copy in a marketplace the organization manages, keeping the plugin's enabled state and non-secret options. Changelog (2.1.352): "organizations can move users from a plugin to a vetted copy in a marketplace they manage, keeping its enabled state and non-secret options". The changelog names only non-secret options as kept, so users may need to enter secrets again. Before CC 2.1.353, when the old marketplace stopped listing the plugin and `forceRemoveDeletedPlugins` was on, the plugin's settings, secrets, and data could be deleted before the redirect moved it. The official docs do not describe the setting yet, including its value format.

### Organization Plugin Blocking (CC 2.1.85)

Organizations can block specific plugins via `managed-settings.json`. Blocked plugins cannot be installed or enabled and are hidden from marketplace views. This is separate from marketplace restrictions — even plugins from approved marketplaces can be individually blocked.

**Marketplace blocking enforcement (CC 2.1.117):** Marketplace blocking is now enforced at install time. Plugins from blocked marketplaces (`blockedMarketplaces` in managed settings) cannot be installed via `plugin install`.

**Options refused for blocked plugins (CC 2.1.337).** `claude plugin configure`, `claude plugin install --config`, and `/plugin install` refuse options for a plugin that the user's organization blocks.

**`requiredByOrganization` (CC 2.1.335).** `claude plugin list --json` marks plugins the organization requires with `requiredByOrganization`. A script that checks what is installed can use it to tell required plugins apart from ones the user chose.

Plugin developers distributing to enterprise users should document the plugin name clearly so admins can add it to their allow list if needed.

### Owner Wildcard Entries (CC 2.1.223)

The `strictKnownMarketplaces` and `blockedMarketplaces` managed settings now support owner wildcard syntax for bulk marketplace management:

**Syntax:** `"owner/*"` matches all plugins from a specific owner.

**Example managed settings:**

```json
{
  "strictKnownMarketplaces": ["company-internal/*", "approved-vendor/*"],
  "blockedMarketplaces": ["untrusted-org/*"]
}
```

**Use cases:**

- **Allow all plugins from a trusted owner:** Add `"trusted-company/*"` to `strictKnownMarketplaces`
- **Block all plugins from an untrusted source:** Add `"blocked-org/*"` to `blockedMarketplaces`
- **Enterprise policy enforcement:** Restrict users to only approved plugin sources at the owner level

**Implications for plugin developers:**

- Organizations can now allow or block entire plugin catalogs by owner name
- Consistent owner naming helps with enterprise policy management
- Document your marketplace owner name so enterprise admins can whitelist it

### Private Repository Authentication

For private marketplace repositories, set authentication tokens:

- `GITHUB_TOKEN` — GitHub private repos
- `GITLAB_TOKEN` — GitLab private repos
- `BITBUCKET_TOKEN` — Bitbucket private repos

See `references/distribution-patterns.md` for detailed authentication setup.

### Reserved Marketplace Names

Anthropic reserves certain marketplace names. **Since CC 2.1.280, a marketplace whose name imitates a reserved name is refused when added, and one that was already added stops loading.** Existing users of such a marketplace lose its plugins on upgrade, so rename before publishing.

Names the CC 2.1.280 binary treats as reserved or impersonating:

- **Official names**, usable only by Anthropic's own repositories. Examples are `claude-plugins-official`, `claude-plugins-community`, `claude-community`, `anthropic-plugins`, `anthropic-marketplace`, `claude-code-plugins`, `claude-code-marketplace`, `agent-skills`, and `claude-plugin-directory`.
- **Imitations**: names that pair `official` with `anthropic` or `claude` in either order, and names that start with `anthropic` or `claude` followed by `marketplace`, `plugins`, or `official`, whatever the separator. Names containing non-ASCII characters are also refused.
- **Source names** Claude Code uses for its own plugin sources: `inline`, `builtin`, `skills-dir`, `synced`, and `claude-plugin-test`. Before CC 2.1.323, `npm`, `pip`, `uv`, `cargo`, `github`, and `gh` were also refused as reserved names; CC 2.1.323 accepts them as marketplace names. The official marketplace reference still lists those six as reserved, so a marketplace that must work on older versions should avoid them.

Give a marketplace a name built on your organization or project, for example `acme-tools`.

### URL-Based Marketplace Limitations

Relative plugin source paths do not resolve in a marketplace added by the URL of its `marketplace.json`, because Claude Code fetches only that file. Give each plugin an object source instead, such as `github`, `git-subdir`, or an `archive` URL, or host the marketplace in a git repository.

## Plugin Discovery Behavior

### Directory-Aware Suggestions (CC 2.1.154)

The Discover tab considers the current working directory when suggesting plugins. When users browse plugins, they may see "suggested for this directory" annotations on plugins that are particularly relevant to their project type.

**How it works:**

- Claude Code analyzes the current directory's contents (package.json, Cargo.toml, pyproject.toml, etc.)
- Plugins with matching `keywords` or `category` fields are surfaced with directory-aware suggestions
- This helps users discover relevant plugins without searching

**Implications for marketplace maintainers:**

- Use accurate `keywords` in plugin entries to enable directory-aware discovery
- Include technology-specific keywords (e.g., `["react", "typescript", "frontend"]`)
- Set appropriate `category` fields for plugins
- Consider the directory contexts where each plugin would be useful

## Best Practices

### Organization

- **One theme per marketplace** - Group related plugins (e.g., "frontend-tools", "security-plugins")
- **Clear naming** - Use descriptive kebab-case names for both marketplace and plugins
- **Version all entries** - Include `version` for every plugin entry
- **Document each plugin** - Provide `description` for discoverability

### Versioning

- Use semantic versioning (X.Y.Z) for marketplace `metadata.version`
- Update marketplace version when adding, removing, or updating plugins
- Consider a CHANGELOG.md for tracking changes

### Distribution

- **GitHub hosting** - Simplest distribution via `/plugin marketplace add owner/repo`
- **Team settings** - Configure `extraKnownMarketplaces` in `.claude/settings.json`. Since CC 2.1.349, interactive sessions no longer load uninstalled plugins from the project's `enabledPlugins`; team members install them or run `/reload-plugins` (see `references/distribution-patterns.md`, Pattern 2)
- **Local testing** - Add with `/plugin marketplace add ./path` during development

**`--add-dir` directories need their own trust (CC 2.1.319):** a directory added with `--add-dir` registers its plugin marketplaces only once that directory's own trust dialog has been accepted. A team that relies on marketplace settings in such a directory should tell users to accept its trust dialog; before CC 2.1.319 the marketplaces registered without it.

**Install with the marketplace source (CC 2.1.275):** `/plugin install <plugin> --marketplace <source>` offers to add the marketplace before installing the plugin. A README can give one command that works for users who have not added the marketplace yet, for example `/plugin install my-plugin --marketplace owner/repo`.

**Same flag on the CLI (CC 2.1.292):** `claude plugin install <plugin> --marketplace <source>` adds the marketplace if needed, under the same policy checks as `claude plugin marketplace add` (an organization's `strictKnownMarketplaces` list, for example, can refuse it), then installs the plugin from it. A README install section can give the shell form, `claude plugin install my-plugin --marketplace owner/repo`, beside the slash-command form.

**Install from a git address (CC 2.1.337):** in the terminal, `/plugin install <git address>` installs a plugin straight from a `git@`, `https://`, or `owner/repo` address, with no marketplace step, and the plugin can be used right away. Changelog (2.1.337): "Added `/plugin install <git address>` in the terminal: type or paste a `git@`, `https://` or `owner/repo` address to install a plugin and use it right away". The official docs do not describe it yet; a README that must work on older versions should keep the `--marketplace` form.

**Catalog Refresh on Install (CC 2.1.221):** `/plugin install` now automatically refreshes a stale marketplace catalog before reporting "not found." This improves the installation experience when users try to install recently-added plugins that aren't yet in their local cache.

For detailed distribution patterns, see `references/distribution-patterns.md`.

### Validation

Validate marketplace structure before publishing:

```bash
# Check JSON syntax
jq . .claude-plugin/marketplace.json

# Verify required fields
jq 'has("name") and has("owner") and has("plugins")' .claude-plugin/marketplace.json

# Validate with Claude Code itself, from the marketplace root
claude plugin validate .
```

**Uninstallable names fail validation (CC 2.1.283).** `claude plugin validate` used to accept some plugin or marketplace names in `marketplace.json` that Claude Code could not actually install. Such names now fail validation. A marketplace that passed on an older version can fail on CC 2.1.283, so re-run validation after upgrading and rename any entry it reports. The reserved and imitation names above are a separate check, applied when the marketplace is added.

**Uninstallable names are refused at add time (CC 2.1.295-2.1.296).** `claude plugin marketplace add` used to report success for a marketplace whose name no plugin can be installed under; since CC 2.1.295 it refuses the add. A marketplace named like a built-in JavaScript property, such as `constructor`, made `marketplace add`, `marketplace update`, and `plugin install` fail with an internal error before CC 2.1.296; `add` now refuses such names with a clear message. Name marketplaces after the organization or project, as above.

**Custom-named marketplace files (CC 2.1.318).** `claude plugin validate` used to pass a marketplace file with a name other than `marketplace.json` that `claude plugin marketplace add` then rejected. Since CC 2.1.318 the validator fails such a file too. On older versions, a passing validation of a custom-named file does not prove it can be added; keep the file at `.claude-plugin/marketplace.json`, or test it with `claude plugin marketplace add`.

**README install line (CC 2.1.295).** When a plugin's README has no install line, `claude plugin validate` prints advice with the line to paste. The advice never changes the exit code, even with `--strict`. Adding the line, for example `claude plugin install my-plugin@my-marketplace`, silences it.

**A folder with both manifests validates both (CC 2.1.289).** When the directory holds both `.claude-plugin/marketplace.json` and `.claude-plugin/plugin.json`, `claude plugin validate` checks the marketplace and also the plugin's manifest and component files. Earlier versions skipped the plugin in that case, so on older versions run `claude plugin validate` on the plugin separately.

**`Runs` list (CC 2.1.333).** `claude plugin validate` output lists the commands and servers that the marketplace's or plugin's own files name. Review it before publishing; it is the quickest way to see what installing an entry will run.

**Testing locally (CC 2.1.281):** `--plugin-dir` on a folder of plugins, whose direct child folders each hold a `.claude-plugin/plugin.json`, now loads those plugins even when the folder also has its own `.claude-plugin/marketplace.json`. Earlier versions loaded such a folder as one empty plugin. Plugins nested deeper, such as `plugins/<name>/`, are not direct children: point `--plugin-dir` at the folder that holds them, or at each plugin directory.

Use the `plugin-validator` agent with marketplace support for comprehensive validation.

## Complete Example

```json
{
  "name": "team-tools",
  "owner": {
    "name": "DevTools Team",
    "email": "devtools@company.com",
    "url": "https://github.com/company"
  },
  "metadata": {
    "description": "Internal development tools for the engineering team",
    "version": "1.0.0"
  },
  "plugins": [
    {
      "name": "code-formatter",
      "source": "./plugins/formatter",
      "description": "Automatic code formatting on save",
      "version": "2.1.0"
    },
    {
      "name": "security-scanner",
      "source": {
        "source": "github",
        "repo": "company/security-plugin"
      },
      "description": "Security vulnerability detection",
      "version": "1.5.0",
      "category": "security"
    }
  ]
}
```

## Additional Resources

- `references/schema-reference.md` - Complete field reference for marketplace.json
- `references/distribution-patterns.md` - Hosting and team distribution strategies
- `examples/minimal-marketplace.md` - Single plugin marketplace template
- `examples/team-marketplace.md` - Internal company marketplace template
- `examples/community-marketplace.md` - Public multi-plugin marketplace template

## Related Topics and Agents

- **plugin-structure** topic (`../plugin-structure/overview.md`) - For individual plugin `plugin.json` details
- **plugin-validator** agent - For validating marketplace structure

## Working Example

This repository (`plugin-dev`) is itself a marketplace. Examine `.claude-plugin/marketplace.json` at the repository root for a real-world example of marketplace structure and plugin organization.
