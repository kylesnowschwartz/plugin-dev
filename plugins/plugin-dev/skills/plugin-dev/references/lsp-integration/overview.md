
# LSP Integration for Claude Code Plugins

## Overview

Language Server Protocol (LSP) servers provide code intelligence features like go-to-definition, find references, and hover information. Claude Code plugins can bundle or configure LSP servers to enhance Claude's understanding of code.

**Key capabilities:**

- Enable go-to-definition for code navigation
- Find all references to symbols
- Get hover information and documentation
- Support language-specific features (completions, diagnostics)

## LSP Server Configuration

Plugins can provide LSP servers in the plugin manifest:

### Basic Configuration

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

### Default File Configuration

`.lsp.json` at the plugin root is the default location for LSP configuration. Claude Code reads it on plugin load whether or not `plugin.json` mentions it, and merges its servers with any declared under `lspServers` — the same merging behavior the Component Path Fields table in [manifest-reference.md](../plugin-structure/references/manifest-reference.md) records for `mcpServers` and `hooks`.

```json
{
  "go": {
    "command": "gopls",
    "args": ["serve"],
    "extensionToLanguage": {
      ".go": "go"
    }
  }
}
```

Set `lspServers` in `plugin.json` to add further configuration sources alongside it, not to point at it:

```json
{
  "name": "my-plugin",
  "lspServers": "./config/extra-lsp.json"
}
```

**Path must exist inside the plugin (CC 2.1.283):** `claude plugin validate` fails a plugin whose `lspServers` path is missing or points outside the plugin directory. Earlier versions passed it.

### Configuration Fields

**command** (required): The LSP server executable

**args** (optional): Command-line arguments for the server

**extensionToLanguage** (required): Maps file extensions to language IDs. Upper-case extensions such as `.R` work since CC 2.1.334; before that, the server got those documents as plain text

```json
{
  "extensionToLanguage": {
    ".py": "python",
    ".pyi": "python",
    ".pyw": "python"
  }
}
```

**env** (optional): Environment variables for the server process

```json
{
  "env": {
    "PYTHONPATH": "${CLAUDE_PLUGIN_ROOT}/lib"
  }
}
```

**transport** (optional): Communication transport - `stdio` (default) or `socket`. Socket transport connects to the server via TCP port instead of stdin/stdout:

```json
{
  "lspServers": {
    "dart": {
      "transport": "socket",
      "command": "dart",
      "args": ["language-server", "--port", "8123"],
      "extensionToLanguage": { ".dart": "dart" }
    }
  }
}
```

**initializationOptions** (optional): Options passed to the server during LSP initialization. Use this to configure server-specific behavior at startup:

```json
{
  "initializationOptions": {
    "typescript": {
      "tsdk": "./node_modules/typescript/lib"
    },
    "diagnostics": true,
    "formatting": { "tabSize": 2 }
  }
}
```

**settings** (optional): Settings passed via `workspace/didChangeConfiguration`

**Placeholders in `initializationOptions` and `settings` (CC 2.1.288):** `${user_config.*}` and `${CLAUDE_PLUGIN_ROOT}` placeholders in these two fields are replaced with the configured values (or the manifest defaults). Before CC 2.1.288 the server received the literal placeholder strings, so a plugin that must support older versions should not depend on substitution here.

**workspaceFolder** (optional): Workspace folder path for the server, sent as its root folder when the server initializes. Defaults to the session's current working directory. `${CLAUDE_PROJECT_DIR}` sets it to the project root; there is no editor-style `${workspaceFolder}` placeholder, so that string is treated as an unset environment variable and logs a "Missing environment variables in plugin LSP config" error

**startupTimeout** (optional): Maximum time to wait for server startup in milliseconds. Since CC 2.1.333, a server that exits while starting fails the call at once, and a call to a server that stays silent while starting gives up after 60 seconds by default. Before CC 2.1.333 either case could hang the turn

**shutdownTimeout** (optional): Maximum time to wait for graceful shutdown in milliseconds

**requestTimeout** (optional, CC 2.1.288): Milliseconds to wait for the server to answer a request, a positive integer. Defaults to `60000`. Before CC 2.1.288, LSP tool calls could hang indefinitely when a server used dynamic capability registration or stopped responding; requests now time out. Raise it for servers with slow first requests, such as large-workspace indexing

**restartOnCrash** (optional): Whether to automatically restart the server if it crashes

**maxRestarts** (optional): Maximum number of restart attempts before giving up

## What Claude Gains from LSP

When an LSP plugin is installed and its language server binary is available, Claude gains two key capabilities:

### Automatic Diagnostics

After every file edit Claude makes, the language server analyzes the changes and reports errors and warnings back automatically. Claude sees type errors, missing imports, and syntax issues without needing to run a compiler or linter. If Claude introduces an error, it notices and fixes the issue in the same turn.

### Code Navigation

Claude can use the language server to:

- Jump to definitions
- Find all references to a symbol
- Get type information on hover
- List symbols in a file or workspace
- Find implementations of interfaces
- Trace call hierarchies

These operations give Claude more precise navigation than grep-based search.

> **CC 2.1.162:** When using `workspaceSymbol` operations, always provide a non-empty `query` parameter. Many language servers return no results for an empty query string. The query is passed through to the language server for server-side filtering.

## Pre-built LSP Plugins

Claude Code provides official LSP plugins for common languages. Install from the marketplace:

| Language   | Plugin              | Binary Required              |
| ---------- | ------------------- | ---------------------------- |
| C/C++      | `clangd-lsp`        | `clangd`                     |
| C#         | `csharp-lsp`        | `csharp-ls`                  |
| Go         | `gopls-lsp`         | `gopls`                      |
| Java       | `jdtls-lsp`         | `jdtls`                      |
| Kotlin     | `kotlin-lsp`        | `kotlin-language-server`     |
| Lua        | `lua-lsp`           | `lua-language-server`        |
| PHP        | `php-lsp`           | `intelephense`               |
| Python     | `pyright-lsp`       | `pyright-langserver`         |
| Rust       | `rust-analyzer-lsp` | `rust-analyzer`              |
| Swift      | `swift-lsp`         | `sourcekit-lsp`              |
| TypeScript | `typescript-lsp`    | `typescript-language-server` |

Install the language server binary first, then install the plugin:

```bash
# Example: Python
pip install pyright  # or: npm install -g pyright
claude plugin install pyright-lsp@your-marketplace
```

**Troubleshooting**: If you see `Executable not found in $PATH` in the `/plugin` Errors tab, install the required binary from the table above.

## Creating Custom LSP Integration

### Step 1: Choose or Build LSP Server

Options:

1. **Use existing LSP server** - Most languages have official or community servers
2. **Bundle with plugin** - Include server binary in plugin
3. **Require user installation** - Document server installation in README

### Step 2: Configure in plugin.json

```json
{
  "name": "go-lsp",
  "version": "1.0.0",
  "description": "Go language server integration",
  "lspServers": {
    "go": {
      "command": "gopls",
      "args": ["serve"],
      "extensionToLanguage": {
        ".go": "go",
        ".mod": "go.mod"
      }
    }
  }
}
```

### Step 3: Bundle Server (Optional)

For self-contained plugins, bundle the server:

```
my-lsp-plugin/
├── .claude-plugin/
│   └── plugin.json
└── servers/
    └── my-lsp-server
```

Use `${CLAUDE_PLUGIN_ROOT}` for the command path:

```json
{
  "lspServers": {
    "mylang": {
      "command": "${CLAUDE_PLUGIN_ROOT}/servers/my-lsp-server",
      "args": ["--stdio"],
      "extensionToLanguage": {
        ".mylang": "mylang"
      }
    }
  }
}
```

`${CLAUDE_PLUGIN_DATA}`, `${CLAUDE_PROJECT_DIR}`, and the user's own `${VAR}` / `${VAR:-default}` environment variables expand in LSP server config too, in `command`, each `args` entry, `env` values, and `workspaceFolder`. A bare `$VAR` is not expanded. `${CLAUDE_PLUGIN_DATA}` points at `~/.claude/plugins/data/<plugin>-<marketplace>`, a per-plugin directory created on install and removed on uninstall — use it for server caches and index files rather than writing inside the plugin directory.

### Step 4: Document Requirements

In your plugin README:

- List required external dependencies
- Provide installation instructions
- Note supported language versions
- Describe available features

## Extension to Language Mapping

The `extensionToLanguage` field maps file extensions to LSP language identifiers:

### Common Mappings

```json
{
  "extensionToLanguage": {
    ".py": "python",
    ".js": "javascript",
    ".ts": "typescript",
    ".jsx": "javascriptreact",
    ".tsx": "typescriptreact",
    ".rs": "rust",
    ".go": "go",
    ".java": "java",
    ".rb": "ruby",
    ".php": "php",
    ".c": "c",
    ".cpp": "cpp",
    ".h": "c",
    ".hpp": "cpp",
    ".cs": "csharp"
  }
}
```

### Multiple Extensions

A single language can have multiple extensions:

```json
{
  "extensionToLanguage": {
    ".ts": "typescript",
    ".mts": "typescript",
    ".cts": "typescript",
    ".d.ts": "typescript"
  }
}
```

## LSP Server Lifecycle

### Startup

A language server starts the first time Claude edits a file with one of the plugin's extensions, while the plugin is enabled. It does not start with the session.

### Communication

- Uses stdio for client-server communication
- Follows LSP specification for messages
- Claude Code manages the connection

### Shutdown

Servers terminate when:

- Claude Code session ends
- Plugin is disabled
- Server crashes (auto-restart may occur)

**Shutdown sequence:** Claude Code sends the LSP `shutdown` request and then `exit`. As of CC 2.1.269, **`exit` is sent even when `shutdown` fails.** Servers that reject the `shutdown` params — rust-analyzer is the known case — were previously left running after session end, leaking a process per session.

**Implications for plugin authors:**

- A server that does not implement `shutdown` cleanly still gets torn down; you do not need a wrapper script to reap it
- `shutdownTimeout` still governs how long Claude Code waits for a graceful exit before forcing termination
- On CC versions before 2.1.269, document the leak for servers known to reject `shutdown`

### LSP Fixes (CC 2.1.334)

- **`.lsp.json` with a byte-order mark.** A plugin's `.lsp.json` that starts with a UTF-8 BOM is read correctly; before CC 2.1.334 it was misread. Save the file without a BOM for users on older versions.
- **Plugin reloads.** LSP tool calls no longer report no server for a file while a plugin reloads.
- **Results.** The LSP tool leaves out git-ignored files, including ones with non-ASCII names; gives correct Windows paths for servers that encode the drive colon as `%3A`; and gives the line of the symbol's name rather than of an annotation or comment above it.

### Background Sessions and Subagents

- **Background subagents can use the LSP tool (CC 2.1.280).** Before CC 2.1.280, a background subagent could not use the LSP tool even with an LSP plugin active, which covers most subagents now that the Agent tool runs them in the background by default. On older versions, agents that depend on LSP navigation should run in the foreground.
- **A server exit no longer ends `claude --bg` (CC 2.1.277).** Background sessions used to exit when a plugin's LSP server exited or closed its stdin. A crashing or short-lived server now only loses LSP features. It still deserves a fix, but it no longer kills the session.

## Best Practices

### Performance

1. **Lazy initialization** - Servers start when needed, not at session start
2. **Minimal configuration** - Only enable features you need
3. **Resource limits** - Consider memory/CPU impact of servers

### Compatibility

1. **Check LSP version** - Ensure server supports required protocol version
2. **Test cross-platform** - Verify on macOS, Linux, Windows
3. **Handle missing servers** - Gracefully degrade if server not installed

### Documentation

1. **List prerequisites** - External tools, versions required
2. **Provide setup guide** - Step-by-step installation
3. **Document features** - Which LSP capabilities are supported

## Troubleshooting

### Server Not Starting

**Check:**

- Command path is correct
- Server is installed and executable
- Required dependencies are available
- `${CLAUDE_PLUGIN_ROOT}` is used for bundled servers

**Start-failure warning (CC 2.1.323):** when a plugin's language server cannot start, Claude Code shows a warning naming the server and what to check. On older versions, look in the `/plugin` Errors tab and the debug log instead.

### No Code Intelligence

**Check:**

- File extension matches `extensionToLanguage` mapping
- Language ID is correct for the server
- Server supports the requested feature

### Debug Mode

Enable debug logging:

```bash
claude --debug
```

Look for:

- LSP server startup messages
- Communication logs
- Error responses

## Quick Reference

### Minimal LSP Configuration

```json
{
  "lspServers": {
    "language": {
      "command": "server-command",
      "extensionToLanguage": {
        ".ext": "language-id"
      }
    }
  }
}
```

### Full LSP Configuration

```json
{
  "lspServers": {
    "language": {
      "command": "${CLAUDE_PLUGIN_ROOT}/servers/lsp-server",
      "args": ["--stdio", "--log-level", "warn"],
      "transport": "stdio",
      "extensionToLanguage": {
        ".ext1": "language",
        ".ext2": "language"
      },
      "env": {
        "CONFIG_PATH": "${CLAUDE_PLUGIN_ROOT}/config"
      },
      "initializationOptions": {
        "diagnostics": true
      },
      "settings": {
        "language": { "lint": { "enabled": true } }
      },
      "workspaceFolder": "${CLAUDE_PROJECT_DIR}",
      "startupTimeout": 30000,
      "shutdownTimeout": 5000,
      "restartOnCrash": true,
      "maxRestarts": 3
    }
  }
}
```

### Best Practices Summary

**DO:**

- Use `${CLAUDE_PLUGIN_ROOT}` for bundled server paths
- Map all relevant file extensions
- Document external dependencies
- Test on multiple platforms
- Handle server unavailability gracefully

**DON'T:**

- Hardcode absolute paths
- Assume servers are pre-installed
- Bundle large binaries without consideration
- Ignore server startup errors

## Additional Resources

### Reference Files

For detailed information, consult:

- **`references/popular-lsp-servers.md`** - Curated list of LSP servers by language with installation commands
- **`references/lsp-capabilities.md`** - LSP protocol capabilities and what they enable

### Examples

- **`examples/minimal-lsp-plugin/`** - Complete directory structure for a minimal LSP plugin
- **`examples/lsp-json-configs.md`** - Various `.lsp.json` configuration patterns

### External Resources

- **LSP Specification**: <https://microsoft.github.io/language-server-protocol/>
- **Claude Code Plugins Reference**: <https://code.claude.com/docs/en/plugins-reference>
- **Language Server List**: <https://langserver.org/>
