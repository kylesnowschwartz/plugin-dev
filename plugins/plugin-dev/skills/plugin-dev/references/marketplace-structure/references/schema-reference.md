# Marketplace Schema Reference

Complete field reference for `marketplace.json` and plugin entries.

## Marketplace Root Fields

### Required Fields

| Field     | Type   | Constraints            | Description                        |
| --------- | ------ | ---------------------- | ---------------------------------- |
| `name`    | string | kebab-case, 3-50 chars | Unique marketplace identifier      |
| `owner`   | object | See Owner Object       | Marketplace maintainer information |
| `plugins` | array  | At least 1 entry       | List of available plugins          |

### Optional Metadata Object

```json
{
  "metadata": {
    "description": "string",
    "version": "string",
    "pluginRoot": "string",
    "headersHelper": "string or object"
  }
}
```

| Field           | Type             | Description                                    |
| --------------- | ---------------- | ---------------------------------------------- |
| `description`   | string           | Brief marketplace description (1-200 chars)    |
| `version`       | string           | Marketplace version (semver X.Y.Z recommended) |
| `pluginRoot`    | string           | Base path prefixed to bare-name plugin sources |
| `headersHelper` | string or object | Authentication helper for HTTP requests (CC 2.1.238) |

### Marketplace headersHelper (CC 2.1.238)

Plugin marketplaces now support `headersHelper` for minting HTTP headers when accessing private marketplace resources:

```json
{
  "metadata": {
    "headersHelper": {
      "command": "/path/to/auth-helper",
      "env": {
        "TOKEN_SERVICE": "https://auth.company.com"
      }
    }
  }
}
```

**Behavior:**

- Executes the helper command to generate authorization headers
- Headers are included in HTTP requests to the marketplace
- Enables dynamic authentication for private or enterprise marketplaces
- Similar to MCP `headersHelper` but applied at the marketplace level

**Use cases:**

- Private marketplaces requiring OAuth or API key authentication
- Enterprise marketplaces with rotating credentials
- SSO-integrated plugin distribution
- Token refresh without manual intervention

**Security considerations:**

- Helper commands run with user permissions
- Ensure helper sources are from trusted marketplace definitions
- Credentials are minted fresh per-request for security

**Secret redaction fixes (CC 2.1.268, 2.1.269):**

- Plugin and marketplace errors no longer print a token or password embedded in a git source URL (CC 2.1.268)
- `headersHelper` consent prompts no longer show a URL path that could be misread as a different host, so the host a user is approving is unambiguous (CC 2.1.269)
- Plugin errors no longer redact a relative Windows path whose folder name starts with `@` as `[redacted URL]` (CC 2.1.269)

Even with these fixes, do not put credentials in a marketplace source URL. Mint them in the helper so they never enter a path that might be logged.

## Owner Object

### Required Owner Fields

| Field  | Type   | Description                              |
| ------ | ------ | ---------------------------------------- |
| `name` | string | Maintainer name (person or organization) |

### Optional Owner Fields

| Field   | Type   | Description                        |
| ------- | ------ | ---------------------------------- |
| `email` | string | Contact email address              |
| `url`   | string | Maintainer homepage or profile URL |

### Example

```json
{
  "owner": {
    "name": "DevTools Team",
    "email": "devtools@company.com",
    "url": "https://github.com/company"
  }
}
```

## Plugin Entry Fields

### Required Plugin Fields

| Field    | Type             | Description                                               |
| -------- | ---------------- | --------------------------------------------------------- |
| `name`   | string           | Plugin identifier (kebab-case, unique within marketplace) |
| `source` | string or object | Where to fetch the plugin (see Source Types)              |

### Optional Standard Metadata

| Field         | Type   | Description                                     |
| ------------- | ------ | ----------------------------------------------- |
| `description` | string | Brief plugin description                        |
| `version`     | string | Plugin version (semver X.Y.Z)                   |
| `author`      | object | Plugin author (same format as owner)            |
| `homepage`    | string | Plugin documentation URL                        |
| `repository`  | string | Source code repository URL                      |
| `license`     | string | SPDX license identifier (MIT, Apache-2.0, etc.) |
| `keywords`    | array  | String tags for discovery                       |
| `category`    | string | Plugin category (productivity, security, etc.)  |
| `tags`        | array  | Additional searchability tags                   |

### Marketplace-Specific Fields

| Field    | Type    | Default | Description                            |
| -------- | ------- | ------- | -------------------------------------- |
| `strict` | boolean | `true`  | Require `plugin.json` in plugin folder |

### Component Configuration Fields

The entry can declare `commands`, `agents`, `skills`, `outputStyles`, `experimental.themes`, and `hooks`. What happens to them depends on whether the plugin folder has its own `plugin.json` — see Strict Mode Details below.

| Field          | Type             | Description                                         |
| -------------- | ---------------- | --------------------------------------------------- |
| `commands`     | string or array  | Custom paths to command files or directories        |
| `agents`       | string or array  | Custom paths to agent files                         |
| `skills`       | string or array  | Custom paths to skill directories                   |
| `outputStyles` | string or array  | Custom paths to output style files                  |
| `hooks`        | object           | Inline hooks configuration object (see note below)  |
| `mcpServers`   | string or object | MCP server configurations or path                   |

An entry's `hooks` must be an inline object. Per the official marketplace reference, "The file-path and array forms are not yet supported in a marketplace entry"; such an entry's hooks never load, and since CC 2.1.349 `claude plugin validate` warns about it. Keep a hooks file inside the plugin (`hooks/hooks.json`) instead.

`mcpServers` and `lspServers` in an entry apply only when the plugin folder has no `plugin.json` and the entry stands in as the manifest.

## Source Types

### Relative Path (String)

For plugins in the same repository:

```json
{
  "source": "./plugins/my-plugin"
}
```

A `./relative/path` source always resolves from the marketplace root and ignores `metadata.pluginRoot`.

### Bare Name (String)

```json
{
  "source": "my-plugin"
}
```

A bare-name source (no `./` prefix) resolves under `metadata.pluginRoot`, e.g. `pluginRoot: "./plugins"` plus `source: "my-plugin"` resolves to `<marketplace>/plugins/my-plugin`. A bare-name source without `metadata.pluginRoot` set is an error.

### GitHub Repository (Object)

```json
{
  "source": {
    "source": "github",
    "repo": "owner/repo-name",
    "ref": "v1.0",
    "sha": "abc123..."
  }
}
```

| Field     | Type    | Required | Description                                   |
| --------- | ------- | -------- | --------------------------------------------- |
| `source`  | string  | Yes      | Must be `"github"`                            |
| `repo`    | string  | Yes      | GitHub repository in `owner/repo` format      |
| `ref`     | string  | No       | Branch, tag, or the full lowercase SHA of a commit on a branch or tag (SHA: CC 2.1.325; see note below) |
| `sha`     | string  | No       | Exact commit SHA for integrity pinning        |
| `skipLfs` | boolean | No       | **No effect since CC 2.1.274**; still accepted so existing entries load. Added in CC 2.1.153 to skip Git LFS downloads, but clones now always leave LFS files as pointers (`git lfs pull` in the checkout fetches them) |

### Git URL (Object)

For GitLab, Bitbucket, or self-hosted git repositories:

```json
{
  "source": {
    "source": "url",
    "url": "https://gitlab.com/team/plugin.git",
    "ref": "main"
  }
}
```

| Field     | Type    | Required | Description                                   |
| --------- | ------- | -------- | --------------------------------------------- |
| `source`  | string  | Yes      | Must be `"url"`                               |
| `url`     | string  | Yes      | Full git clone URL                            |
| `ref`     | string  | No       | Branch, tag, or the full lowercase SHA of a commit on a branch or tag (SHA: CC 2.1.325; see note below) |
| `sha`     | string  | No       | Exact commit SHA for integrity                |
| `skipLfs` | boolean | No       | **No effect since CC 2.1.274**; still accepted so existing entries load. Added in CC 2.1.153 to skip Git LFS downloads, but clones now always leave LFS files as pointers (`git lfs pull` in the checkout fetches them) |

**A commit SHA in `ref` (CC 2.1.325).** `ref` accepts the full ID of any commit on a branch or tag. Clients older than that cannot clone such a pin, so a marketplace pinned this way stops loading for them. The official marketplace reference gives v2.1.324 as the minimum, but 2.1.324 has no release notes; treat CC 2.1.325 as the safe floor. To pin a commit while supporting older clients, keep a branch or tag in `ref` and put the commit in `sha`.

### Host Pattern (Object)

Match plugins by URL pattern for internal registries:

```json
{
  "source": {
    "hostPattern": "https://git.company.com/*"
  }
}
```

| Field         | Type   | Required | Description                    |
| ------------- | ------ | -------- | ------------------------------ |
| `hostPattern` | string | Yes      | URL pattern with `*` wildcards |

### Command Source (Object) (CC 2.1.229)

Execute a local command that outputs a plugin directory path:

```json
{
  "source": {
    "command": "/path/to/plugin-fetcher --version latest"
  }
}
```

| Field     | Type   | Required | Description                                           |
| --------- | ------ | -------- | ----------------------------------------------------- |
| `command` | string | Yes      | Platform-shell command that emits a plugin directory path |

**Behavior:**

- The command must emit exactly one absolute plugin-directory path to stdout
- The command must finish populating the directory before exiting
- Commands are re-resolved for installs, updates, and once-per-session background checks
- After resolution, the plugin is copied into the local cache

**Use cases:**

- Dynamic plugin provisioning from internal package managers
- Just-in-time plugin builds or transformations
- Integration with corporate artifact repositories
- Custom authentication flows for private plugin sources

**Example with arguments:**

```json
{
  "name": "internal-tools",
  "source": {
    "command": "corporate-plugin-fetch --plugin internal-tools --env production"
  },
  "description": "Tools fetched from internal registry"
}
```

**Security considerations:**

- Commands run with the user's shell permissions
- Ensure command sources come from trusted marketplace definitions
- Commands should validate their output paths before emitting

## Complete Plugin Entry Example

**Note:** The `${CLAUDE_PLUGIN_ROOT}` variable in the example below resolves to the plugin's absolute installation path. Use this variable for portable paths in hooks and MCP server configurations, ensuring paths work regardless of where the plugin is installed.

Advanced plugin entry with all optional fields:

```json
{
  "name": "enterprise-tools",
  "source": {
    "source": "github",
    "repo": "company/enterprise-plugin"
  },
  "description": "Enterprise workflow automation tools",
  "version": "2.1.0",
  "author": {
    "name": "Enterprise Team",
    "email": "enterprise@company.com"
  },
  "homepage": "https://docs.company.com/plugins/enterprise-tools",
  "repository": "https://github.com/company/enterprise-plugin",
  "license": "MIT",
  "keywords": ["enterprise", "workflow", "automation"],
  "category": "productivity",
  "tags": ["enterprise", "automation"],
  "commands": ["./commands/core/", "./commands/enterprise/"],
  "agents": ["./agents/security-reviewer.md", "./agents/compliance-checker.md"],
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Write|Edit",
        "hooks": [
          {
            "type": "command",
            "command": "\"${CLAUDE_PLUGIN_ROOT}/scripts/validate.sh\""
          }
        ]
      }
    ]
  },
  "mcpServers": {
    "enterprise-db": {
      "command": "${CLAUDE_PLUGIN_ROOT}/servers/db-server",
      "args": ["--config", "${CLAUDE_PLUGIN_ROOT}/config.json"]
    }
  },
  "strict": false
}
```

## Strict Mode Details

### strict: true (Default)

- Plugin directory must contain `.claude-plugin/plugin.json`
- Entry component paths supplement the plugin's own rather than replacing them: `commands`, `agents`, `skills`, `outputStyles`, and `experimental.themes` are appended to the paths the manifest already resolved, and entry `hooks` merge over the manifest's hooks key by key
- `mcpServers` and `lspServers` in the entry are not applied — the plugin's own manifest is the only source for them
- Entry `displayName`, `description`, `author`, `homepage`, `repository`, `license`, and `keywords` override the manifest's values when set

### strict: false

- `plugin.json` is optional in plugin directory
- Marketplace entry serves as complete plugin manifest if no `plugin.json` exists
- When a `plugin.json` does exist and the entry also declares components, the plugin fails to load: `Plugin <name> has conflicting manifests: both plugin.json and marketplace entry specify components. Set strict: true in marketplace entry or remove component specs from one location.`
- Useful for curating external plugins or lightweight plugin directories

### When to Use strict: false

| Scenario                   | Reasoning                                                |
| -------------------------- | -------------------------------------------------------- |
| External plugins           | Cannot modify external source to add plugin.json         |
| Minimal plugins            | Plugin has only commands/agents without needing manifest |
| Complete metadata in entry | All plugin info provided in marketplace entry            |
| Legacy plugins             | Older plugins without manifest file                      |

## Validation Rules

### Marketplace Level

- `name` must be kebab-case (lowercase letters, numbers, hyphens)
- `name` must be 3-50 characters
- `owner.name` is required
- `plugins` array must have at least one entry
- No duplicate plugin names in `plugins` array

### Plugin Entry Level

- `name` must be kebab-case
- `name` must be unique within the marketplace
- `source` must be valid (string path or recognized source object)
- `version` should follow semver if provided
- `license` should be valid SPDX identifier if provided

### Source Validation

- Relative paths: Must start with `./` or `../`
- GitHub sources: `repo` must be `owner/repo` format
- URL sources: Must be valid git URL

## Schema Relationship

Plugin entries build on the plugin manifest schema:

```text
plugin.json schema (all fields optional in marketplace entry)
    + marketplace-specific fields (source, strict, category, tags)
    = marketplace plugin entry
```

This means any field valid in `plugin.json` can also be used in a marketplace entry.

## Enterprise Settings

Organizations can control marketplace behavior through managed settings:

| Setting                   | Type    | Description                                                             |
| ------------------------- | ------- | ----------------------------------------------------------------------- |
| `strictKnownMarketplaces` | array   | Allowlist of approved marketplace entries (see below)                   |
| `enabledPlugins`          | object  | Map of `plugin@marketplace` to `true` (force-enable) or `false` (block) |
| `extraKnownMarketplaces`  | object  | Additional approved marketplaces beyond built-in ones                   |

`strictKnownMarketplaces` is a **list of entries, never a boolean**. Entries take the `owner/*` wildcard form or a source object, and may carry a `pathPattern` regex. Writing `true` does not enable strict mode. See [overview.md](../overview.md#owner-wildcard-entries-cc-21223) for wildcard syntax.

### Example Managed Settings

```json
{
  "strictKnownMarketplaces": ["company-internal/*", "approved-vendor/*"],
  "enabledPlugins": {
    "security-scanner@company-tools": true
  },
  "extraKnownMarketplaces": {
    "company-tools": {
      "source": {
        "source": "github",
        "repo": "company/claude-plugins"
      }
    }
  }
}
```

These settings are configured by administrators and cannot be overridden by individual users.
