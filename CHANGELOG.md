# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.63.1] - 2026-12-28

Documentation drift fixes. CC version range: none (drift-only). No Claude Code releases came after 2.1.358, so the changelog baseline stays at 2.1.358. The `doc-drift-auditor` sweep listed 20 items: Stage 2 confirmed 19, which are fixed here, and left one unknown (`Skill(plugin-name *)`), which is unchanged. `scripts/check-doc-drift.sh` was clean.

### Fixed

- **agent-development**: `Task(...)` allow rules were described as limiting which agents can be spawned. They only pre-approve; the docs now use `Agent(type)` deny rules, and note that a `tools: Agent(type)` list applies only to an agent run with `claude --agent`
- **agent-development**: the field table and template notes now include `effort`, `isolation`, `background`, and `experimental`, and the template is no longer called complete. The built-in agents are named `claude-code-guide` and `web-fetch`
- **agent-development**: `experimental.cacheTtl` accepts `5m` or `1h`, not a number of seconds. This was found in the Stage 4 review and is not one of the 19 audit items
- **hook-development**: PreModelSwitch output uses `permissionDecision` (`allow`, `deny`, `ask`) and `permissionDecisionReason`, and does not accept `additionalContext`
- **hook-development**: the WorktreeCreate examples send all output except the path to stderr, and the hook unit test checks for a `deny` decision instead of exit code 2
- **hook-development / skill-development / agent-development / plugin-structure**: `prompt` hook examples that asked for checks needing tools are now `agent` hooks or judge only the hook input
- **plugin-structure**: the standard plugin's Stop hook exits 2 with its findings on stderr, so it blocks; it used to exit 1, which does not
- **plugin-structure**: `version` is not validated against semver, so the "Invalid version" example is gone
- **plugin-structure / marketplace-structure**: `${CLAUDE_PLUGIN_ROOT}` points at the source directory for relative-path plugins in a marketplace added from a local path, and at the cached copy for plugins that are copied on install
- **mcp-integration / plugin-structure**: `/reload-plugins` applies a plugin's MCP server changes without a restart; its limits in non-interactive sessions and the `--force` case are stated
- **marketplace-structure**: relative sources do not resolve in a marketplace added by `marketplace.json` URL; use object sources, not "absolute paths"
- **command-development**: shell-style defaults such as `${FORMAT:-json}` are not substituted in command text; the sample frontmatter validator accepts full model IDs; a layout diagram shows `plugin.json` in `.claude-plugin/`
- **plugin-validator agent**: accepts all five hook types, hook entries without a `matcher`, `fable`, and full model IDs, and rejects marketplace sources that contain `..`
- **skill-development / skill-reviewer agent**: `background` added to both skill field lists
- **marketplace-structure / skill-development**: topic directories are no longer called skills

## [0.63.0] - 2026-12-25

Sync with Claude Code 2.1.354-2.1.358 (2.1.355, 2.1.356, and 2.1.357 are bug fixes only, and 2.1.358 has no plugin-facing item). This release covers 15 Must Update items, 4 of them promoted from May Update by Stage 2, and two of the six remaining May Update items. It also fixes all 29 Stage 2-confirmed Doc Drift Audit claims, one related stale claim, and ships the drift-guard change that was pending under Unreleased. There were no deterministic drift findings, and `docs/claude-code-facts.json` changed only in `claude_code_version`. Most changelog items are not in the official docs yet and rest on the changelog. The vendored mod reference is refreshed to Claude Code 2.1.358.

### Added

- **plugin-structure**: the `sandbox.filesystem.ask` setting, for paths that sandboxed commands cannot open until the user allows them (CC 2.1.354)
- **plugin-structure / agent-development**: `headless-ci-mode.md` notes on `--json-schema` with a plugin agent that has a `tools` list, and on `claude -p` exiting before background subagents report back (CC 2.1.354)
- **marketplace-structure / plugin-structure**: plugins installed from npm need npm 7 or later (CC 2.1.354)
- **hook-development**: SessionStart, Setup, CwdChanged, and FileChanged hooks run when the config folder is read-only; prompt hooks fall back to an older model behind a gateway; a WorktreeCreate hook can meet a folder left by a failed Remote Control start (CC 2.1.354)
- **agent-development**: a background subagent with its own worktree could edit the main checkout after a resume before CC 2.1.354
- **mcp-integration**: more reserved server names, and cloud and Remote Control sessions skipping connectors that use one; `claude mcp login` without a terminal no longer signs the user out; Windows project files that link to a network share load once the folder is trusted (CC 2.1.354)

### Changed

- **hook-development**: `mcp_tool` hooks retry, and may run twice, when their server connection is lost; the CC 2.1.353 blocking default is gone, and guards need `"onFailure": "block"` (CC 2.1.354)
- **hook-development / agent-development**: SubagentStop hooks cannot block or read structured output; use a PreToolUse hook on `StructuredOutput` (CC 2.1.354)
- **hook-development**: a managed PostToolUse hook that rewrites a failed tool call's output cannot turn it into a success (CC 2.1.354)
- **agent-development / skill-development / command-development**: `opus` and `sonnet` resolve to Opus 5.6 and Sonnet 5.6 on most plans and providers, with the exceptions listed (CC 2.1.354)
- **skill-development / command-development**: a `model` alias uses the session's version of the family on Bedrock, Google Cloud, and Foundry, respects `availableModels`, and lasts one turn (CC 2.1.354)
- **Drift guard (maintainer tooling, not shipped in the plugin)**: `scripts/extract-cc-facts.sh` reads every fact from the Agent SDK type file and no longer reads the Claude Code binary. The skipped `mcp_tool` hook message and the plugin option prefix are gone from `docs/claude-code-facts.json`, and `scripts/check-doc-drift.sh` drops check N, which compared the docs with those two facts.

### Fixed

- **command-development / skill-development**: positional arguments are 0-indexed, so `$0` is the first argument. Every command example that used `$1` for it is corrected. Missing-argument checks test `$ARGUMENTS`, because a placeholder with no argument stays as literal text
- **command-development**: `$IF(...)` and `${1:-default}` are not command syntax and are replaced with instructions to Claude; `Skill(name *)` matches one skill with any arguments; the least-used descriptions are dropped first, whatever their scope
- **marketplace-structure**: `command` sources need `"source": "command"`; `hostPattern` is a managed-settings matcher, not a plugin source; `headersHelper` is not a `metadata` field; relative sources must not contain `..`
- **plugin-structure**: plugin renames use a top-level `renames` map, not `previousNames`; `claude plugin install` takes no zip URL, `--sha256`, or bare npm or pip name; `sandbox.credentials` is an object and `sandbox.network.strictAllowlist` a boolean; external plugins are enabled with `enabledPlugins`; `claude plugin init` writes to `~/.claude/skills/`; `lspServers` defaults to `.lsp.json`
- **plugin-structure**: skills and custom commands work in `claude -p "/skill-name"`
- **hook-development**: input fields for PreModelSwitch, PostModelSwitch, MessageDisplay, and ElicitationResult; hook state files are keyed on `session_id`, not `$$`; the combined Stop example uses an `agent` hook; the TypeScript SDK types all 35 events
- **agent-development / mcp-integration**: background subagents keep their MCP tools, and their permission prompts appear in the main session; `--agent <name>` runs a session as one agent, and `--agents` takes definitions; permission rules run deny, then ask, then allow, whatever their specificity
- **mcp-integration / lsp-integration**: MCP scope file locations, the example tool name, and server startup timing (MCP at session start, LSP on the first matching edit)
- **plugin-settings**: `timeFormat` values are `12-hour`, `24-hour`, and `24-hour-utc`; `maxEffortLevel` accepts `max`
- **skill-development**: the read-only skill template uses `disallowed-tools`; `agent: general` is now `general-purpose`; a skill's own `UserPromptSubmit` hook fires on later prompts

## [0.62.0] - 2026-12-21

Sync with Claude Code 2.1.339-2.1.353 (the changelog has no 2.1.338 or 2.1.342-2.1.344 entries; 2.1.350 and 2.1.351 are bug fixes only). This release covers 22 Must Update items: 20 from Stage 1, 1 added by Stage 2 from the changelog (auto mode no longer refusing calls a hook changed), and 1 promoted from May Update by Stage 2 (`/plugin install` at user scope and open sessions loading new plugins). One part of a May Update item was applied with it. The other May Update items were skipped. There were no deterministic drift findings and no Doc Drift Audit items, and `docs/claude-code-facts.json` changed only in `claude_code_version`. Several items rest on the changelog alone where the official docs are older: MCP skills GA, the SubagentStop handback change, `mcp_tool` hooks failing closed on a lost connection, user-settings precedence for `disableAllHooks` and `disableSkillShellExecution`, MCP parameter permission rules, and the 64-subagent default. This release also ships the drift-guard change that was pending under Unreleased. The vendored mod reference is refreshed to Claude Code 2.1.353.

### Added

- **hook-development**: `UserPromptSubmit` input `attachments` (CC 2.1.348); `model` and `context_window.context_window_size` on PreToolUse, PermissionRequest, PostToolUse, and Stop inputs (CC 2.1.345); PostToolUse sees an empty success for a command moved to the background (CC 2.1.349, CC 2.1.352); SubagentStop can block a subagent that reports through `SubagentHandback`, and `last_assistant_message` holds the report (CC 2.1.353); HTTP hook hosts belong in `sandbox.network.allowedDomains` with the Bash sandbox on (CC 2.1.339)
- **hook-development / skill-development / agent-development**: auto mode ignores approvals from hooks declared in skills, commands, and agents; hooks in settings and plugins can still approve (CC 2.1.345)
- **marketplace-structure / plugin-structure**: the managed `pluginRedirects` setting (CC 2.1.352) and its 2.1.353 data-loss fix
- **mcp-integration / agent-development**: deny and ask rules on one parameter of an MCP tool, such as `mcp__github__create_pull_request(repo:acme*)` (CC 2.1.352)
- **plugin-structure**: `claude plugin validate --strict` fails a `commands`, `outputStyles`, or `workflows` file whose extension means it never loads (CC 2.1.353); `headless-ci-mode.md` sections on `claude -p` exiting 1 when a skill or command cannot build its prompt (CC 2.1.346) and on inline shell lines with piped arguments being left for Claude (CC 2.1.348)
- **skill-development / command-development / agent-development**: skills, commands, and agents from a project or plugin do not load with frontmatter over 64 KB (CC 2.1.340)

### Changed

- **skill-development / mcp-integration**: skills from MCP servers are generally available (CC 2.1.353), and third-party clouds need managed `disableDirectMcpSkills: false` and exclude `claude -p` (CC 2.1.347)
- **hook-development**: `mcp_tool` hooks can block the guarded action when their server's connection or session is lost, even without `onFailure: "block"`; set `"onFailure": "continue"` to let it go ahead (CC 2.1.353). Failing background hooks are shown, and Claude gets the message of an `async` hook that exits 2 (CC 2.1.345). The `updatedInput` under auto mode sections now record the CC 2.1.340 and CC 2.1.353 fixes and the CC 2.1.339 warning, and describe the 2.1.287 retry-once behavior as past
- **hook-development / skill-development / command-development / plugin-settings**: `disableAllHooks`, `disableSkillShellExecution`, and `"skipWebFetchPreflight": false` in user settings win over a project's `.claude/settings.json`, but not over `settings.local.json` (CC 2.1.353)
- **skill-development / command-development**: `$N` is one digit (use `$ARGUMENTS[10]`), and `$N` after one or two capitals stays literal (CC 2.1.347); `claude -p` notes for inline shell lines and prompt-build failures (CC 2.1.346, CC 2.1.348)
- **marketplace-structure / plugin-structure / plugin-settings**: project `enabledPlugins` no longer auto-installs plugins in interactive sessions once `extraKnownMarketplaces` are set up, and startup no longer downloads a user's `enabledPlugins` plugin when only the project declares its marketplace (CC 2.1.349). `team-marketplace.md` and `distribution-patterns.md` no longer promise auto-install
- **plugin-structure / hook-development**: open sessions load newly installed plugins on their own and `/plugin install <name>@<marketplace>` installs at user scope right away (CC 2.1.339); the note that the official docs still describe the next session or `/reload-plugins` is gone
- **agent-development**: the default limit on concurrent subagents is 64, or 32 with 4 GB of memory or less, set by `CLAUDE_CODE_MAX_CONCURRENT_SUBAGENTS` (CC 2.1.349)
- **Drift guard (maintainer tooling, not shipped in the plugin)**: `scripts/extract-cc-facts.sh` reads the hook events, hook types, and enums from the type file of the Agent SDK npm release built for the installed Claude Code version, and the skipped `mcp_tool` hook message and plugin option prefix from the binary's strings. The Claude Code binary holds compiled bytecode since about 2.1.349, so facts that came from code structure are gone from `docs/claude-code-facts.json`: the dispatch class of each event, the events that refuse HTTP hooks, the `userConfig` option schema, and the plugin variable list. `scripts/check-doc-drift.sh` drops check M, and checks B, C and D compare the event sections, the prose counts, and the validator script with the Types column of the Hook Events Reference table.

### Fixed

- **plugin-structure / command-development**: `claude plugin validate` reports files in `bin/` as a note, not a warning, so `--strict` no longer fails on them (CC 2.1.346). The overview, `manifest-reference.md`, and `marketplace-considerations.md` no longer say `--strict` fails such a plugin on current versions
- **marketplace-structure**: a marketplace entry's `hooks` is typed as an inline object; the file-path and array forms never load, and `claude plugin validate` warns about them (CC 2.1.349)

## [0.61.0] - 2026-12-07

Sync with Claude Code 2.1.335-2.1.337. This release covers 17 Must Update items (one promoted from May Update by Stage 2), the 22 deterministic drift findings and 2 ground truth changes from the new `Interrupt` hook event, and both Stage 2-confirmed Doc Drift Audit items. All 27 May Update items were skipped. `docs/claude-code-facts.json` gained `Interrupt` (35 hook events; 21 dispatched without a conversation), and `scripts/check-doc-drift.sh` now reports no findings. The `Interrupt` input schema is not in the official docs; it was read from the CC 2.1.337 binary and the vendored mod types. The vendored mod reference is refreshed to Claude Code 2.1.337.

### Added

- **hook-development**: the `Interrupt` hook event (CC 2.1.335), the 35th event. It has an `event-schemas.md` section with the `source`, `reason`, and optional `via` input fields, `source` matcher values, output ignored, and command, HTTP, and `mcp_tool` hooks only. It also has a `hook-input-schemas.md` table, a row in the overview's event table, a Critical Gotcha, and cross-links from Stop and StopFailure. `scripts/validate-hook-schema.sh` accepts `Interrupt` and rejects prompt and agent hooks on it
- **hook-development**: `mcp_server.built_in` on tool hook inputs (CC 2.1.337): set when Claude Desktop or the VS Code extension says a server is its own; a missing value means unknown
- **skill-development**: the `background` frontmatter field (default `true`, only with `context: fork`; `false` keeps the skill in the conversation) and "Run in background" in Desktop, cloud, and Remote Control sessions (CC 2.1.337)
- **mod-development**: a "Changes in CC 2.1.335-2.1.337" subsection in `overview.md`: `on()` inside `session.start`, `session.stop` `source` and `via`, cloud sessions and `../` hooks, `$.process.open`, `view.isScrolledBack`, pane `overflowY="scroll"`, unbound `ui.key` chords, the `Progress` spinner, clickable Markdown file paths, picture-card `Button`s, pane tab and scroll changes, and the lost-input fix. `patterns/links-and-buttons.md` has a picture-card note
- **plugin-structure**: CC 2.1.335, 2.1.336, and 2.1.337 entries in the mod version history in `references/advanced-topics.md`
- **plugin-structure**: plugins fetched during a headless first start may not load until a later start (`references/headless-ci-mode.md`, CC 2.1.335). Cloud sessions now load a repository's `.claude/skills` plugins, and `../` hooks fail there (CC 2.1.335)
- **marketplace-structure**: `/plugin install <git address>` (CC 2.1.337), `requiredByOrganization` in `claude plugin list --json` (CC 2.1.335), and options refused for organization-blocked plugins (CC 2.1.337)

### Changed

- **hook-development, plugin-structure, skill-development**: every event count moves from 34 to 35, and the count of events dispatched without a conversation from 20 to 21
- **hook-development**: PostToolUse notes on Read's PDF page images (CC 2.1.335) and on Windows cloud session tool consent skipping some hooks (CC 2.1.337, from the bundled prompt text). Also: managed hooks and a status line from Enterprise Admin Console organizations, which no longer pass `ANTHROPIC_BASE_URL` to managed hooks (CC 2.1.336); plugins installed elsewhere or by a SessionStart hook load without `/reload-plugins` (CC 2.1.337); a plugin's hooks are no longer dropped after `/reload-plugins` (CC 2.1.336); and a Security note against `../` in hook commands (CC 2.1.335)
- **plugin-structure / command-development**: `claude plugin validate` warns on files in a plugin's `bin/` folder, and `--strict` fails (CC 2.1.336). `marketplace-considerations.md` no longer says the client has no such check
- **plugin-structure**: status line `used_percentage` and `remaining_percentage` count against the auto-compact window (CC 2.1.336)
- **plugin-settings**: the `/reload-plugins` hook-drop fix (CC 2.1.336) and options refused for organization-blocked plugins (CC 2.1.337)
- **mod-development**: `patterns/managed-machine-skips.md` says a hook registered inside `session.start` misses earlier events

### Fixed

- **plugin-dev skill**: `SKILL.md` no longer lists worktrees and settings precedence as having no local reference. It points to worktree isolation in agent-development, the worktree hook events in hook-development, and Settings Scope Precedence in plugin-settings, and the plugin-settings row of the topic index names settings scope precedence
- **CI (not shipped in the plugin)**: the hooks event checklist in `.github/workflows/component-validation.yml` includes `Interrupt`
- **Drift guard (maintainer tooling, not shipped in the plugin)**: `scripts/extract-cc-facts.sh` leaves out a hook input that is handed straight to a callback hook when it reads each event's dispatch class, so the second `WorktreeCreate` input in Claude Code 2.1.336 and later no longer stops the extraction

## [0.60.0] - 2026-12-05

Events that a built-in security mod skips for user-installed mods, measured on Claude Code 2.1.337.

### Added

- **mod-development**: `patterns/managed-machine-skips.md` lists the events that `cc-plugin-sec-default` skips for user-installed mods, the events it skips only for an organization's tools, agents, and rows, the events that run, and two `session.append` replacements on the door `delivery`; `overview.md` has a rule that points to it
- **mod-development**: `scripts/probe-skipped-events.sh` runs one short headless session with one throwaway mod per event and prints which events ran, which were skipped, which this build refused, and which did not fire

### Changed

- **plugin-structure**: the managed-machine note in `references/advanced-topics.md` gives the lists for CC 2.1.337. It adds `prompt.section`, `prompt.attachment`, `session.compact`, and the `session.append` doors `attachment`, `hook-context`, and `compaction` to the skipped events, says that compaction has no event that reaches a user mod, and says that the security mod is also active in Team and Enterprise organizations

## [0.59.1] - 2026-12-03

### Changed

- **plugin-dev skill**: the description says to load the skill before writing hook config, settings keys, or plugin structures into a mock, spec, template, or data file

### Added

- **Hook development**: `overview.md` says to run live install, uninstall, and blocking-hook tests under a throwaway `HOME`, and not to run a binary under test from the real `~/.claude`

## [0.59.0] - 2026-12-02

Sync with Claude Code 2.1.333-2.1.334. This release covers 25 Must Update items (two promoted from May Update by Stage 2) and both Stage 2-confirmed Doc Drift Audit items. All 9 May Update items were skipped. `scripts/check-doc-drift.sh` reported no findings, and `docs/claude-code-facts.json` changed only in `claude_code_version` (2.1.334). The vendored mod reference is refreshed to Claude Code 2.1.334. System-prompts has no 2.1.334 entry, so 2.1.334 items rest on the changelog alone.

### Added

- **mod-development**: a "Changes in CC 2.1.333-2.1.334" subsection in `overview.md` covering what can break an existing mod: `/compact` output moving from door `command` to door `compaction` (breaking), the new `session.load`, `session.state`, and `session.end` (`unload`) events reaching `*` and `session.*` hooks, new `next.origin` fields breaking exact-compare tests, `lasts: "transcript"`, `prompt.attachment` reuse on resume and re-ask after an update, SessionStart heard twice, `ui.key` and Enter, `$.agent.spawn` `cwd`, and `placement: "full"` panes
- **plugin-structure**: CC 2.1.333 and 2.1.334 entries in the mod version history in `references/advanced-topics.md`, listing the mod API additions (`$.ui.render`, `CommandRow`/`Ask`/`Placeholder` render sites, `$.session.load`/`waitUntil`/`messages`, `promptCache`, read-only `engine` state, `$.fs` compare-and-set and new file calls, `$.store` compare-and-set, `$.http.stream`, `$.model.stream`, `$.model.complete` `schema`/`thinking`, `dispose()`, `tool.run` `content`/`isEnd`, toast and `$.ui.open` options, `claude_code.plugin_event` OTel records, and more)
- **plugin-structure**: the `/plugin` Built-in tab, the `Used by` row, and the UI features that became built-in plugins or mods (CC 2.1.333)
- **plugin-structure / marketplace-structure**: `claude plugin validate` `Runs` list, the names a mod registers (also in `--json`), and mods whose `ui.key` hook may take Enter (CC 2.1.333)
- **plugin-settings**: a userConfig Defaults and List Options subsection: `${user_config.KEY}` in skills and agents uses the declared `default`, and an untouched list option stays a list on save (CC 2.1.334)
- **lsp-integration**: an LSP Fixes subsection (`.lsp.json` BOM, plugin reloads, tool-result fixes, CC 2.1.334), the 60-second give-up for silent servers (CC 2.1.333), and upper-case extensions (CC 2.1.334)
- **plugin-structure**: `--allowedTools` and `--tools` take the list as one value in `references/headless-ci-mode.md` (CC 2.1.333)

### Changed

- **hook-development**: `asyncRewake` wakes stop after 8 in a row, set by `CLAUDE_CODE_STOP_HOOK_BLOCK_CAP` (CC 2.1.333); a plugin's SessionStart hook runs when the plugin finishes loading late (CC 2.1.334); managed PostToolUse rewrites the tool cannot use give Claude an error (CC 2.1.334); HTTP hooks' `watchPaths` are honored and FileChanged watching fixes (CC 2.1.333-2.1.334); TaskCompleted gets the updated subject and description (CC 2.1.334); SessionEnd on self-hosted runners, zip plugins, and archived cloud sessions (CC 2.1.333-2.1.334); `/hooks` lists plugin hooks whose matcher the event does not take (CC 2.1.334); subagent `effort.level` after a model fallback (CC 2.1.333)
- **skill-development**: two skill folders with the same name in one plugin pick a stable winner and get a `/plugin` warning (CC 2.1.333); nested braces in `paths` (CC 2.1.334); CRLF frontmatter with an unquoted colon or glob (CC 2.1.333), also in command-development and agent-development
- **plugin-structure**: `claude plugin details` lists agents named by file (CC 2.1.334); oversized plugin installs are refused (CC 2.1.334)
- **agent-development**: a subagent's own MCP server no longer gets a same-named server's tool descriptions (CC 2.1.333)

### Fixed

- **plugin-dev skill**: `SKILL.md` no longer lists permission rules and modes or sandboxing as having no local reference; it points to `permission-modes-rules.md` and to the sandbox settings in `advanced-topics.md`
- **skill-development**: the guidance no longer holds up plugin-dev's own `description` as the one to copy; it explains why that description is imperative and over 1,024 characters, and that ordinary skills should follow the third-person, under-1,024-character rules

## [0.58.0] - 2026-12-01

The skill loads for more questions about Claude Code. On the 40 must-load prompts in `evals/skill-trigger/` (two runs each, only this plugin loaded), the load rate went from 47 of 80 runs (59%) to 74 of 80 (93%), with no loads on the 15 unrelated prompts before or after.

### Changed

- **plugin-dev skill**: the description names settings, permission rules and modes, sandbox, `CLAUDE.md`, `AGENTS.md`, rules and memory files, the Agent SDK, worktrees, background agents, and workflows, gives examples of casual requests, and excludes React hooks, git hooks, and GitHub Actions workflows
- **plugin-dev skill**: `SKILL.md` lists the topics that have no local reference and points to the `claude-code-guide` subagent and the official docs index for them

### Added

- **Maintainer tooling**: `evals/skill-trigger/` (65 cases for `claude plugin eval`) and `scripts/eval-skill-trigger.sh`, which prints the skill's load rate per group; neither ships with the plugin

## [0.57.0] - 2026-11-28

Sync with Claude Code 2.1.324-2.1.332 (the upstream changelog has no 2.1.324 entry; the entries read were 2.1.325-2.1.332). This release covers 24 Must Update items, among them a new hook event, the 17 deterministic drift findings it caused, and four Stage 2-confirmed Doc Drift Audit items. All 14 May Update items were skipped. `scripts/check-doc-drift.sh` went from 17 findings to 0. `docs/claude-code-facts.json` gained `PreSkillShellCommand` in `hook_events` and `hook_event_dispatch` (`conversation`), and `claude_code_version` moved from 2.1.323 to 2.1.332. The vendored mod reference is refreshed to Claude Code 2.1.332.

### Added

- **hook-development**: the `PreSkillShellCommand` hook event (CC 2.1.332), which brings the total to 34. It gets a section in `references/event-schemas.md` covering input, PreToolUse-format output, deny by exit 2, `permissionDecision: "deny"`, or `decision: "block"`, the skill still loading, `ask`/`defer`/`updatedInput` treated as deny, the `Bash|PowerShell` matcher, and the start-up dialog on CC 2.1.331 and older. It also gets an input table in `references/hook-input-schemas.md`, a row in the overview's event table, a Critical Gotcha saying PreToolUse does not see inline commands, and a place in `scripts/validate-hook-schema.sh` `VALID_EVENTS`
- **skill-development / command-development**: cross-links from the inline `[BANG]` command docs to `PreSkillShellCommand`
- **skill-development**: a Skills from MCP Servers section in `references/skill-loading-and-runtime.md` (beta; announced in CC 2.1.332, while the official docs require v2.1.331) listing the frontmatter fields MCP skills ignore; mcp-integration links to it
- **skill-development / command-development**: reserved names beyond `anthropic-skills`: the `synced` folder name, `ship`/`ship-local`/`steward` where `/ship` is available, and `computer-use` on Macs with computer use on (CC 2.1.332)
- **plugin-structure**: a `dependencies` and `optionalDependencies` section in `references/manifest-reference.md` (`optionalDependencies` CC 2.1.331; schema not yet documented upstream)
- **plugin-structure**: `claude plugin validate` reports unsafe paths and links (CC 2.1.325); malformed `plugin.json` display fields no longer block loading (CC 2.1.326); `claude plugin install --json` `commandPrinted` and `commandFailed` (CC 2.1.330); managed `prependPlugins`/`appendPlugins` plugins count as the organization's and `pluginDigests` is deprecated (CC 2.1.325); managed HTTP hook allowlist change (CC 2.1.326); `CLAUDE_CODE_DISABLE_DEFERRED_TOOL_RESUME` in `references/headless-ci-mode.md` (CC 2.1.328)
- **marketplace-structure**: `ref` accepts a full commit SHA (CC 2.1.325; the official reference says v2.1.324), and older clients cannot load such a pin; managed `extraKnownMarketplaces` are announced to auto-update by default on or after 2026-11-30, with `"autoUpdate": false` to opt out (CC 2.1.331)
- **mcp-integration**: `.mcpb`/`.dxt` bundles unpack under the plugins directory (CC 2.1.325) and are deleted on uninstall (CC 2.1.326)
- **hook-development**: managed PostToolUse hooks skip calls refused before they ran, which PostToolBatch still receives (CC 2.1.328); `background_tasks` lists Monitor scripts as `monitor` (CC 2.1.329); WorktreeCreate refuses paths through a symlink (CC 2.1.325); HTTP hooks ignore `Content-Length` and `Transfer-Encoding` headers (CC 2.1.326); `CLAUDE_CODE_DISABLE_DEFERRED_TOOL_RESUME` (CC 2.1.328)
- **skill-development**: `claude plugin eval` keeps its deny rules over a plugin's permission hook (CC 2.1.327); `.claude/skills` inside a `--plugin-dir` plugin no longer load from a session started above it (CC 2.1.325); scheduled tasks and `/loop` ask before running a skill with `allowed-tools` or hooks (CC 2.1.325); a skill's `model` stays off subagents, forks, compaction, and `/recap` (CC 2.1.330)

### Changed

- **hook-development**: event counts updated from 33 to 34 across hook-development, plugin-structure, and skill-development, and the conversation-event count from 13 to 14
- **hook-development**: `onFailure: "block"` also works on `mcp_tool` hooks (CC 2.1.328); PermissionDenied `retry: true` now tells Claude to retry only a call the user asked for (CC 2.1.331); prompt hooks accept model aliases (CC 2.1.330); `decision: "block"` holds in more cases (CC 2.1.326); PreToolUse `updatedInput` is kept in more cases when several hooks answer (CC 2.1.326)
- **mod-development/vendor**: refreshed to Claude Code 2.1.332 by `scripts/sync-mod-api.sh`
- **CI**: the hooks checklist in `.github/workflows/component-validation.yml` lists `PreSkillShellCommand`

### Fixed

- **hook-development**: Stop Patterns 2 and 6 in `references/patterns.md` were `prompt` hooks that asked the model to review the transcript and check for Write/Edit use, but a prompt hook cannot open the transcript. Both are now `agent` hooks, as `references/advanced.md` describes
- **plugin-structure**: `references/github-actions.md` presented `--allowedTools 'Read,Grep,Glob'` as restricting a CI job to read-only tools. `--allowedTools` only auto-approves. The section now uses `--tools` (or `--disallowedTools`) and explains the difference
- **mod-development / plugin-structure**: the hot-reload bullet said only the person can turn on a session's mods. In auto (while the classifier runs) and bypass modes, the first mod file turns them on without asking, and `dontAsk` neither asks nor loads them, per the vendored `plugin-authoring` skill
- **agent-development / marketplace-structure**: the topic overviews called themselves "this skill"; they now say "this topic"

## [0.56.0] - 2026-11-13

Sync with Claude Code 2.1.320-2.1.323 (the upstream changelog has no 2.1.320 entry; the plugin-relevant entries are in 2.1.321 and 2.1.323). This release covers 20 Must Update items, one of them a Stage 2-confirmed Doc Drift Audit contradiction. All 20 May Update items were skipped. `scripts/check-doc-drift.sh` was clean, and `docs/claude-code-facts.json` changed only in `claude_code_version` (2.1.319 to 2.1.323). The vendored mod reference is refreshed to Claude Code 2.1.323.

### Added

- **plugin-structure**: an `engines` section in `references/manifest-reference.md` and a bullet in the overview: `engines["claude-code"]` states a Claude Code version range, a plugin outside it is not installed, updated, or loaded, and install and update pick the newest version that fits (CC 2.1.323)
- **plugin-structure**: install changes in `references/advanced-topics.md`: installs fail when a git submodule is not on its recorded commit, install commands that write to stderr show a warning, and `claude plugin install --json` reports `unsetOptionCount` (CC 2.1.323)
- **plugin-structure / hook-development**: in untrusted workspaces (`--trust-workspace false`, untrusted VS Code folders), repository settings can no longer disable the user's hooks or turn plugins on or off (CC 2.1.323)
- **plugin-structure / mod-development**: mod notes for CC 2.1.321-2.1.323: a mod's own `$.tool.call` and `$.mcp.call` raise no permission prompt, mods Claude writes turn on without asking in auto and bypass modes and do not load in `dontAsk`, headless sessions reload `.claude/skills` mods (`CLAUDE_CODE_PLUGIN_DIR_WATCH=0` turns it off), `isPromptCovered`, `tool.list` scope, `tool.check` attribution, no rewording of Claude Code's confirmations, `engine.create` by name only, and `claude plugin validate` type checks and `engine.create` form checks. mod-development gains a Changes in CC 2.1.321-2.1.323 subsection
- **hook-development**: PreCompact, PostCompact, and post-compaction SessionStart inputs carry `agent_id` and `agent_type` when a subagent compacts (CC 2.1.323)
- **hook-development**: a PreToolUse `allow` followed by a permission-check error is decided as if no hook answered, and a PermissionRequest rewrite that fails the check asks again or refuses (CC 2.1.323); a PreToolUse `ask` survives another hook's unhonorable `defer`, and embedding apps get the other hook's `ask` reason (CC 2.1.321)
- **hook-development**: a PreToolUse `mcp_tool` hook answer over 16 MiB refuses the call (CC 2.1.321)
- **hook-development**: PostToolUse hooks cannot replace the AskUserQuestion answer or the ExitPlanMode plan in Cowork cloud sessions (CC 2.1.321), or the ExitPlanMode plan from user settings in cloud scheduled tasks (CC 2.1.323)
- **marketplace-structure**: managed `extraKnownMarketplaces` take over their declared names, and data from an undeclared source is set aside until `claude plugin restore-set-aside` (CC 2.1.321); the submodule commit check in troubleshooting (CC 2.1.323)
- **skill-development**: `.claude/skills` folders inside `~/.claude/plugins` no longer load as nested skills (CC 2.1.321); inline git commands stop in bare-repository worktrees until allowed, outside auto and bypass (CC 2.1.323)
- **skill-development / command-development**: names holding a Bamum letter are refused (CC 2.1.321)
- **agent-development**: split-pane teammates check that requests come from their team lead (CC 2.1.323)
- **lsp-integration**: a warning when a plugin's language server cannot start (CC 2.1.323)
- **mcp-integration**: project `.mcp.json` approvals match the exact server name, and `MCP_SDK_GENERATION=v1` runs the v2 client in a compatibility mode (CC 2.1.323)

### Changed

- **plugin-structure**: the Per-Subagent Status Line section is now historical: CC 2.1.323 removed `subagentStatusLine`, and settings that still hold it load but have no effect. The plugin environment variable note in `manifest-reference.md` scopes the `${CLAUDE_PLUGIN_ROOT}` substitution to CC 2.1.319-2.1.322
- **plugin-structure / agent-development**: a plugin's `agent` setting is marked deprecated; it still applies but warns at startup, in `claude plugin list`, and in `claude plugin validate` (CC 2.1.323)
- **marketplace-structure**: `npm`, `pip`, `uv`, `cargo`, `github`, and `gh` are no longer listed as reserved source names from CC 2.1.323, with a note that older versions and the official reference still treat them as reserved
- **mod-development/vendor**: refreshed to Claude Code 2.1.323 by `scripts/sync-mod-api.sh`

### Fixed

- **agent-development**: `examples/complete-agent-examples.md` pointed readers to `references/advanced-agent-fields.md` for `permissionMode`, `disallowedTools`, and `skills`, which that file does not cover. It now sends `disallowedTools` and `skills` to the topic overview and `permissionMode` to `references/permission-modes-rules.md`, and lists `autoCompactWindow` among the fields advanced-agent-fields.md documents

## [0.55.0] - 2026-11-08

Sync with Claude Code 2.1.313-2.1.319 (the upstream changelog has no 2.1.313 or 2.1.315 entries). This release covers 22 Must Update items (two promoted by Stage 2) and fixes all three Doc Drift Audit contradictions. One of 24 May Update items was applied. `scripts/check-doc-drift.sh` was clean, and `docs/claude-code-facts.json` changed only in `claude_code_version` (2.1.312 to 2.1.319). The release also ships the mod-development topic added since 0.54.1; its vendored `plugin-authoring` copy is now refreshed to Claude Code 2.1.319.

### Added

- **mcp-integration**: an MCP Tasks (public beta) section in `operations.md`. Tasks were available from CC 2.1.304 where Anthropic's feature flag enabled them and were announced, and enabled without feature-flag fetching (Bedrock, Vertex, Foundry, gateways, `DISABLE_TELEMETRY`), in CC 2.1.319. Covers `CLAUDE_CODE_DISABLE_MCP_TASK_BACKGROUND`, `CLAUDE_CODE_DISABLE_MCP_TASKS` (CC 2.1.319), the conditions a call needs, and the server-author rules, including the `Unsupported result type` failure before CC 2.1.317
- **agent-development**: an Effort When Nothing Names One section: `CLAUDE_CODE_SUBAGENT_EFFORT` (CC 2.1.316), and subagents or teammates on a different model using that model's saved effort or default (CC 2.1.317)
- **agent-development**: `permissions.denyInsteadOfPrompting` (CC 2.1.319) in a new Settings That Change Prompting section, and `permissions.blockWritesOutsideWorkingDirectories` (CC 2.1.314) beside its read counterpart; hook-development notes that the latter does not limit hook programs
- **hook-development**: PostToolUse hooks run, with up to 10 seconds, on tool calls that finish after an interrupt (CC 2.1.319), with the official docs' Ctrl+Enter, Enter, and Esc behavior
- **hook-development**: PreToolUse and PermissionRequest hooks with a `Bash` matcher run on Monitor commands and can deny or ask but not approve or rewrite them, and `if` conditions such as `Monitor(tail *)` match Monitor commands (CC 2.1.314)
- **hook-development**: PreCompact output is cut at 10,000 characters per hook (CC 2.1.314)
- **hook-development**: `onFailure: "block"` for Agent SDK hook callbacks (CC 2.1.317; TypeScript SDK 0.3.317+, Python SDK 0.2.177+, `hook_on_failure_supported`)
- **hook-development / agent-development / mcp-integration**: deny and ask rules, hook matchers, and `disallowedTools` entries written with a claude.ai connector's terminal name apply in Claude Desktop (CC 2.1.319), never extending allow rules
- **hook-development**: in Cowork cloud sessions under auto mode, a hook's `allow` of an MCP call counts as no answer (CC 2.1.314); async hook success output is labeled with the hook's name (CC 2.1.318, system-prompts)
- **plugin-structure**: exiting skips the "Background work is running" prompt for plugin monitors (CC 2.1.317); `claude plugin update`, "Update now", and auto-update install dependencies a new version adds (CC 2.1.319)
- **marketplace-structure / plugin-structure**: `--add-dir` directories register marketplaces only after their own trust dialog (CC 2.1.319); `claude plugin validate` no longer passes a custom-named marketplace file that `marketplace add` rejects (CC 2.1.318)
- **skill-development**: with the Bash sandbox on, nested `.claude/skills` below the starting folder load only after starting there or `/cd` there (CC 2.1.319)
- **mcp-integration**: `deniedMcpServers` URL entries also block matching Anthropic-provided servers and connectors in cloud sessions and on self-hosted runners (CC 2.1.318); `headersHelper` receives `CLAUDE_PLUGIN_ROOT`, which CC 2.1.316 stopped corrupting
- **mod-development / plugin-structure**: mod API notes for CC 2.1.317-2.1.319: `$.model.fork` `effort`, `prompt.submit` attachments in the user's turn, the share offer and packaging on request, and the hot-reload and headless `turn.step` fixes
- **hook-development**: `claude -p --resume` exits 1 when a deferred call's MCP server is missing (CC 2.1.319)
- **mod-development**: a new topic for mods (TypeScript hooks modules), routed from the `plugin-dev` skill. `overview.md` covers when to choose a mod, the built-in `plugin-authoring` skill (still loaded before writing a mod, for the running build's types and hot reload), and an index of 20 pattern files under `patterns/`: a tool that draws its own result row, row data on disk, per-row state, pictures in the terminal including tmux, links and buttons, prompt jumps, copy buttons, band and pane patterns, and API gotchas. Each pattern lists the problem, API calls, a code sketch, the minimum Claude Code version, gotchas, and sources with a confidence label
- **mod-development/vendor**: Claude Code 2.1.316's built-in `plugin-authoring` material, copied unchanged: `examples/`, `reference.md`, `types/claude-code.d.ts`, plus the skill's main text as the Skill tool prints it
- `scripts/sync-mod-api.sh`: refreshes the vendored copy, including the skill's main text, by loading `plugin-authoring` in a one-turn headless session. The upstream sync runs it in Stage 0
- **Drift check O** (`mod-vendor-version`): `scripts/check-doc-drift.sh` reports a vendored mod reference older than `claude_code_version` in the facts file

### Changed

- **plugin-dev skill**: the description and topic index cover mods, and the mods paragraph routes to `references/mod-development/overview.md`
- **mod-development/vendor**: refreshed to Claude Code 2.1.319 by `scripts/sync-mod-api.sh`

### Fixed

- **skill-development / command-development**: the skill listing budget no longer claims 8,000 characters for a "default 200K-token window" (the default `opus` model has a 1M-token window) or a project, user, plugin admission order. It is 1% of the active model's context window, overflow drops the least-invoked skills' descriptions first, and `skillListingBudgetFraction`, `skillListingMaxDescChars`, and `skillOverrides` `"name-only"` (for non-plugin skills) are documented.
- **skill-development**: the `skillOverrides` section in `references/skill-loading-and-runtime.md` showed a single global string with three values. It now shows the per-skill object form, the four values (`"on"`, `"name-only"`, `"user-invocable-only"`, `"off"`), and that plugin skills are not affected (they are managed through `/plugin`). The `SLASH_COMMAND_TOOL_CHAR_BUDGET` examples no longer label a fixed count as an increase or decrease
- **plugin-structure / hook-development / mcp-integration**: sensitive `${user_config.KEY}` values are substituted in MCP/LSP server config and exec-form hook `args`; only skill and agent content is limited to non-sensitive values. The manifest reference had applied the restriction to every field, contradicting the validator advice to move MCP header credentials into `sensitive: true` options
- **plugin-structure / hook-development / mcp-integration**: monitor processes and `headersHelper` scripts receive no `CLAUDE_PLUGIN_OPTION_<KEY>` variables, so the docs no longer tell authors to read them there
- **plugin-structure**: a plugin can set `subagentStatusLine` through its `settings.json`; the docs had said only the user configures it. `${CLAUDE_PLUGIN_ROOT}` is substituted in it since CC 2.1.319
- **hook-development**: PowerShell hooks whose command begins with a type cast, `param`, `using`, or an attribute block on exit 2 only since CC 2.1.316

## [0.54.1] - 2026-10-29

Sync with Claude Code 2.1.311-2.1.312. This release covers ten Must Update items (one promoted by Stage 2). All eleven May Update items were skipped. The `doc-drift-auditor` sweep found no contradictions. `scripts/check-doc-drift.sh` was clean, and `docs/claude-code-facts.json` was unchanged (it already recorded 2.1.312).

### Added

- **hook-development / agent-development**: `SubagentStop` hooks run once, when the subagent finishes; before CC 2.1.311 they ran about twice a minute for each running subagent
- **agent-development**: subagents can use tools from MCP servers that finish connecting after the subagent starts (CC 2.1.311)
- **agent-development**: a subagent's isolated worktree is no longer removed while a background subagent it started is still working in it (CC 2.1.311)
- **agent-development / plugin-structure**: Cowork cloud sessions ignore an `agent` named by a plugin's `settings.json` or the user's settings (CC 2.1.311)
- **plugin-structure / mcp-integration**: a `--plugin-dir` folder of plugins with an empty `.mcp.json` at its top loads each plugin, not one combined plugin (CC 2.1.311)
- **skill-development**: per-directory and `paths:` skills are found after a Bash `cd` deeper into a git repository (CC 2.1.312)
- **command-development**: before CC 2.1.312, one command with an invalid name stopped all commands from loading and could leave `claude -p` with no output
- **plugin-settings**: OpenTelemetry `mcp_server.name` reports the real name of fixed-URL remote MCP servers declared by official-marketplace plugins instead of `custom` (CC 2.1.312)

### Changed

- **hook-development**: prompt and agent hooks run at most 24 at a time per session, sub-agents included, plus at most 12 that have waited past their event's timeout, replacing the CC 2.1.302 cap of 12 per event; a `timeout` under 1 second counts as 1 second (CC 2.1.312)
- **agent-development**: subagent `autoCompactWindow` also lowers a window set by `CLAUDE_CODE_AUTO_COMPACT_WINDOW`, where it had no effect before; it still never raises the window (CC 2.1.312)

## [0.54.0] - 2026-10-25

Sync with Claude Code 2.1.309-2.1.310. This release covers ten Must Update items (one promoted by Stage 2) and five Stage 2-confirmed contradictions from the `doc-drift-auditor` sweep. All eight May Update items were skipped. `scripts/check-doc-drift.sh` was clean before and after, and the `docs/claude-code-facts.json` diff changed only `claude_code_version`.

### Added

- **plugin-structure / agent-development**: the Monitor tool and plugin monitors need CC 2.1.310+ on Bedrock, Claude Platform on AWS, Vertex, and Foundry, or with `DISABLE_TELEMETRY` or `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` set; long foreground sleeps are blocked there too (CC 2.1.310)
- **skill-development**: a skill in an `--add-dir` folder whose name clashes with another skill is offered as `/<folder>:<name>` instead of being unreachable (CC 2.1.309)
- **agent-development**: split-pane teammates start with the tool deny rules and `--tools` list from the lead's command line (CC 2.1.309)
- **agent-development**: more Bash permission-path gaps closed: `Edit(path)` deny against subshell redirects, variables set by commands whose redirect can fail, wrapped or prefixed `cd` before git, PowerShell `Set-Location`/`cd` with extra arguments, and the bypass-mode `rm`/`rmdir` prompt in Desktop and VS Code (CC 2.1.309)
- **plugin-settings**: a nested CLAUDE.md or on-demand rules file over the per-file size limit loads only its start (CC 2.1.309)
- **mcp-integration**: the `--mcp-config` file is write-protected from sandboxed commands and auto-accepted edits, and disabled servers stay disabled in `-p` and SDK sessions (CC 2.1.309); an elicitation left unanswered in a non-interactive session times out with an error telling Claude not to repeat the call (CC 2.1.310)
- **plugin-structure**: 2.1.309 mod history: `turn.step` model aliases resolve, and a too-deeply-nested hooks module names its file
- **plugin-structure**: claude.ai-synced plugins and skills are no longer removed after a disk read error (CC 2.1.309)

### Changed

- **hook-development**: Windows hooks also fail closed when Git Bash is missing for `"shell": "powershell"` hooks (CC 2.1.309) and for commands made only of quoted strings (CC 2.1.310), with the "Git Bash not found" (exit 127) blocking reason. Hooks run in PowerShell block on exit code 2 only since CC 2.1.309

### Fixed

- **skill-development**: the Security-Focused Skill template used `allowed-tools` as if it removed Write, Edit, and Bash. It now uses `disallowed-tools`, and notes that `allowed-tools` only pre-approves
- **command-development**: the overview's frontmatter table described `allowed-tools` as the tools a command may use. It is pre-approval, not a boundary
- **plugin-settings**: `read-settings-hook.sh` wrote its deny JSON to stderr and exited 2, so the JSON was never parsed. It now prints the decision (with `hookEventName` and `permissionDecisionReason`) to stdout and exits 0
- **hook-development**: the Long-Running Hooks pitfall said a 120-second hook times out and blocks. The command-hook default is 600 s (30 s on UserPromptSubmit, 10 s on MessageDisplay), and a timeout fails open unless `onFailure: "block"` is set
- **hook-development**: the Proper Error Handling example wrote its `systemMessage` JSON to stderr with exit 0, where it is never parsed. It now writes to stdout

## [0.53.0] - 2026-10-22

Sync with Claude Code 2.1.304-2.1.308. 2.1.308 is bug fixes only. This release covers fourteen Must Update items (one promoted by Stage 2) and nine Stage 2-confirmed contradictions from the `doc-drift-auditor` sweep. All four May Update items were skipped. `scripts/check-doc-drift.sh` was clean before and after, and the `docs/claude-code-facts.json` diff changed only `claude_code_version`.

### Added

- **hook-development / skill-development**: the skills of one source (a repository, the user's skills folder, or one plugin) can register at most 1,024 hooks and 16,384 matcher characters per session (CC 2.1.304)
- **skill-development / command-development / plugin-structure**: under a plugins-only hooks policy, a main-conversation skill whose hooks are kept out loses its `allowed-tools` (CC 2.1.304). Plugins that Claude Desktop mounts by path lose `allowed-tools` under `allowManagedPermissionRulesOnly` (CC 2.1.305)
- **mcp-integration**: tool search is on by default behind a custom `ANTHROPIC_BASE_URL`, and a gateway or provider that rejects it is retried without it (CC 2.1.304-2.1.305)
- **mcp-integration**: `allowedMcpServers` filters `managed-mcp.json` entries only for `${VAR}` in command, args, URL, or headers, not `env`; use `deniedMcpServers` for a server that now loads (CC 2.1.305)
- **mcp-integration**: cloud sessions do not wait on the first turn for claude.ai-synced plugin stdio servers unless they set `alwaysLoad: true` (CC 2.1.304)
- **mcp-integration**: HTTP MCP calls interrupted by a dropped connection are retried only for read-only or idempotent tools (CC 2.1.307). The link to MCP tool annotations is marked as an inference
- **hook-development**: a PreToolUse deny reason is kept when an Agent SDK callback hook on the same call times out (CC 2.1.304)
- **hook-development**: in VS Code, SessionStart command hook time no longer counts toward the 60-second start limit, up to 10 minutes total (CC 2.1.304), and a "Running start-up hooks" spinner shows while SessionStart or Setup hooks run (CC 2.1.305)
- **plugin-structure / agent-development**: `--max-turns`, Stop, and ended input end a headless run even when a plugin spawns or re-runs subagents (CC 2.1.304)
- **plugin-structure / hook-development**: 2.1.304 mod version history: `decider: "person"`, `e.isReadOnly`, per-layer `settings.read`, the skipped-hook transcript line, `claude plugin validate` placement notes removed, and the failed-reload fix

### Changed

- **skill-development**: compaction re-sends the skill list by itself, and `/reload-skills` sends only new or changed skills (CC 2.1.304). The docs had presented `/reload-skills` as the way to recover the list after compaction
- **hook-development / skill-development**: a skill's `once` hook no longer removes another skill's identical hook (CC 2.1.304)
- **agent-development**: approving a teammate shutdown request from the main session no longer exits the CLI (CC 2.1.304)

### Fixed

- **hook-development**: `advanced.md` showed PostToolUse `updatedToolOutput`/`updatedMCPToolOutput` and PostToolUseFailure `additionalContext` at the top level. They belong inside `hookSpecificOutput`, as `event-schemas.md` and the official hooks docs show
- **hook-development**: `advanced.md` said TeammateIdle and TaskCompleted use exit codes only. JSON `{"continue": false, "stopReason": "..."}` also stops the teammate, and TaskCompleted ignores it when `TaskUpdate` triggered the event
- **hook-development**: the hook tool-input table listed the spawn tool as `Task`. Hooks see it as `Agent`; `Task` is a permission-rule alias only
- **hook-development**: `advanced.md` and `overview.md` grouped skill-frontmatter `UserPromptSubmit` with events that usually never fire. Since CC 2.1.299 it fires on later prompts while the skill stays active
- **agent-development / plugin-structure**: `permission-modes-rules.md` and `advanced-topics.md` described the CC 2.1.285 auto-mode default for `claude -p` and the Agent SDK as current. They now note the CC 2.1.302 reversion to `default`
- **agent-development**: team leads were said to always get `TaskCreate`, `TaskUpdate`, and `TaskList`. Those tools are model-gated for team leads too
- **plugin-structure**: `manifest-reference.md` implied a root-level `SKILL.md` needs `"skills": "."`. A plugin with a root `SKILL.md`, no `skills/`, and no `skills` key loads it as a single skill
- **command-development**: the note said examples use plain backticks, while the examples use the `[BANG]` placeholder. It now explains that `[BANG]` stands for the exclamation mark

## [0.52.0] - 2026-10-19

Sync with Claude Code 2.1.297-2.1.303. The changelog has entries only for 2.1.299-2.1.303, and 2.1.303 is bug fixes only. This release covers twenty-three Must Update items (one promoted by Stage 2), three May Update items, and four Stage 2-confirmed contradictions from the `doc-drift-auditor` sweep. `scripts/check-doc-drift.sh` was clean before and after, and the `docs/claude-code-facts.json` diff changed only `claude_code_version`.

### Added

- **hook-development**: prompt and agent hooks are capped at 12 concurrent runs per event, and the rest queue (CC 2.1.302)
- **hook-development**: `updatedInput` from PreToolUse and PermissionRequest hooks is validated against the tool schema. Unknown keys are dropped, and input the tool rejects denies the call, including a partial object missing required fields (CC 2.1.300). `event-schemas.md` had said `updatedInput` is merged into the tool input; it replaces the input, so hooks return the complete object
- **hook-development**: a PreToolUse `allow` no longer lets a write run in plan mode (CC 2.1.299)
- **hook-development**: UserPromptSubmit runs before a skill or slash command expands, so a block also stops its embedded shell commands. The ordering against UserPromptExpansion is now documented (CC 2.1.299)
- **hook-development / skill-development**: a skill's own frontmatter UserPromptSubmit hook first runs on the prompt after the one that invokes the skill (CC 2.1.299)
- **hook-development**: agent hooks honor `model`. Aliases resolve, a subagent's model no longer overrides the hook's, and an unavailable model falls back to the caller's model instead of allowing the action (CC 2.1.300)
- **hook-development / plugin-structure**: plugin hooks fail closed when they cannot be handed an action or cannot answer, and handed-back values nested deeper than 28,000 levels are refused (CC 2.1.299). This is documented with the changelog's mod-path scope caveat
- **hook-development**: Windows PreToolUse and PermissionRequest hooks with no `shell` fail closed without Git for Windows (CC 2.1.299)
- **hook-development**: plugin WorktreeCreate and WorktreeRemove hooks run under `--worktree` but not yet under `--tmux` (CC 2.1.300). Quitting asks before removing a hook-made worktree that may hold unpushed commits (CC 2.1.301)
- **hook-development**: SessionEnd hooks run reliably on exit while a background command runs, and exit force-kills background commands after 1.5 seconds (CC 2.1.300)
- **agent-development / mcp-integration**: MCP allow rules and agent `tools:` entries reach only the server they name exactly. Servers whose names contain `__` need `mcp__<whole name>__*`, and deny and ask rules for such servers now apply (CC 2.1.299)
- **command-development / skill-development**: skills and commands whose file or folder names have hidden, direction-changing, or blank-like characters, `<`, or `>` are not offered until renamed, and such a `name:` is ignored (CC 2.1.299)
- **command-development / skill-development**: only the first 64 argument names, each up to 64 characters, are filled in (CC 2.1.301)
- **skill-development / plugin-structure**: `claude plugin eval` has `--disallow-tools` and a `disallowed_tools` case field, and a run that ends on an API error scores 0 and makes the suite exit 1 (CC 2.1.299)
- **mcp-integration**: MCP OAuth sign-in, refresh, and sign-out send configured `headers`/`headersHelper` (CC 2.1.299). Descriptions from Anthropic's first-party servers at `api.anthropic.com` are exempt from the 4,096-character cap (CC 2.1.299)
- **mcp-integration**: compatibility fixes for empty `.mcp.json`, single-string `enabledMcpjsonServers`, `constructor`-like server names, protocol 2026-07-28 servers, rejected tool schemas, and post-compaction connects (CC 2.1.299-2.1.302)
- **plugin-structure**: 2.1.299 mod version history, covering managed-hook enforcement against user mods, `validate` naming skipped mod hooks, and the `$.env.set` and deep-nesting fixes
- **skill-development**: `/reload-skills` re-sends the full skill list after compaction (CC 2.1.299), and skills are listed again after `/rewind` (CC 2.1.301)

### Changed

- **plugin-structure / hook-development**: `claude -p` and Agent SDK sessions with no permission mode start in `default` mode, not auto, on third-party providers, with telemetry off, or on a fresh install (CC 2.1.302). `headless-ci-mode.md` had said these sessions start in auto mode
- **agent-development / plugin-structure**: fork subagents are on by default in `claude -p`, the Agent SDK, desktop, and VS Code, and `CLAUDE_CODE_FORK_SUBAGENT=0` turns them off (CC 2.1.302). The claim that forking had been on "in all sessions" since 2.1.232 now says the terminal only. The official docs still lag this change
- **agent-development**: desktop and VS Code always run the main conversation's subagents in the background, and a subagent's own Agent calls in `-p`, the SDK, desktop, and VS Code run in the foreground by default (CC 2.1.302)
- **plugin-structure**: plugin `bin/` executables are found by the PowerShell tool (CC 2.1.302)
- **hook-development**: the `ask` permission prompt names its source, `[plugin:<name>]` or `[skill]` (CC 2.1.301)

### Fixed

- **hook-development**: the Context-Aware Prompt Hooks example used a `$TRANSCRIPT_PATH` placeholder in a `prompt` hook and said the model could read the transcript file. Prompt hooks have only `$ARGUMENTS` and no tools, so the example is now an `agent` hook that reads `transcript_path` from `$ARGUMENTS`
- **hook-development**: the exec-form `args` examples passed bare `$CLAUDE_PLUGIN_OPTION_API_TOKEN` and `$FILE_PATH`, which pass through verbatim with no shell. They now use non-sensitive `${user_config.KEY}` options, and the page lists the only placeholders `args` substitutes: `${CLAUDE_PLUGIN_ROOT}`, `${CLAUDE_PLUGIN_DATA}`, `${CLAUDE_PROJECT_DIR}`, and non-sensitive `${user_config.KEY}`. Sensitive options and secrets are read from `$CLAUDE_PLUGIN_OPTION_<KEY>` inside the script
- **hook-development**: Pattern 9 said flag files need a Claude Code restart. Each hook run re-checks the file, so no restart is needed
- **command-development**: the "Questions not appearing" troubleshooting treated `allowed-tools` as a gate on AskUserQuestion. It now points to `disallowed-tools`, the only field that removes a tool

## [0.51.1] - 2026-10-13

Documentation drift fixes. CC version range: none (drift-only). No Claude Code releases came after 2.1.296, so the changelog baseline stays at 2.1.296. The `doc-drift-auditor` sweep found six contradictions. Facts.json does not cover them, and Stage 2 confirmed each one against the official Claude Code docs or the directory contents. `scripts/check-doc-drift.sh` was clean.

### Fixed

- **allowed-tools**: `agent-development/overview.md`, `command-development/references/frontmatter-reference.md`, `skill-development/references/advanced-frontmatter.md` (comparison table), `plugin-structure/overview.md`, and the remaining sites in `advanced-frontmatter.md` (intro, use list, both-fields note), `frontmatter-reference.md` (purpose, comparison table, best practices), `skill-development/overview.md`, `skill-creation-workflow.md`, and `command-development/references/documentation-patterns.md` described `allowed-tools` as restricting tool access, like an agent's `tools` field. It pre-approves the listed tools so they run without a prompt. Unlisted tools stay callable under the normal permission settings, so `allowed-tools: Read, Grep` is not a read-only boundary. The fixed sites now point to `disallowed-tools` for removing tools
- **marketplace-structure**: `enabledPlugins` was shown as an array in `schema-reference.md` (type and managed-settings example), `distribution-patterns.md`, and both settings examples in `team-marketplace.md`. It is an object map of `plugin@marketplace` to `true` (force-enable) or `false` (block), matching `plugin-structure/references/advanced-topics.md`
- **mcp-integration**: `overview.md` and the `server-types.md` comparison tied OAuth to SSE and listed HTTP as headers or tokens only, and they told authors to "Use SSE when: Need OAuth authentication". Claude Code runs the OAuth 2.0 + PKCE flow for HTTP servers too, as `authentication.md` already said. Both files now also note that the SSE transport is deprecated upstream in favour of HTTP. The `overview.md` and `server-types.md` conclusions and `server-discovery.md` now point hosted OAuth servers to HTTP as well
- **plugin-structure**: `manifest-reference.md` gave `version` a default of `"0.1.0"`. There is no fixed default: when neither the manifest nor the marketplace entry sets it, the version is the 12-character commit SHA (git-backed sources), the SHA-256 digest (`archive`), or `unknown` (npm or a local directory outside git). The page also now says that semver is recommended, not checked
- **skill-development**: `skill-creation-workflow.md` and `overview.md` called plugin-dev's topic directories "skills". They credited them with SKILL.md files, trigger phrases, and word and file counts that do not exist. The directories are now described as topic references with no SKILL.md, the stale counts are gone, and `skills/plugin-dev/SKILL.md` is named as the model skill. The topic-reference links in `skill-creation-workflow.md` now resolve (`../../<topic>/`)
- **plugin-structure (headless/CI)**: `headless-ci-mode.md` and `github-actions.md` said a skill with `user-invocable: false` loads into context and is used automatically. That field only hides the skill from the `/` menu and blocks `/name`. Any skill whose description matches the task can be used automatically, and its body loads only when it is invoked

## [0.51.0] - 2026-10-10

Sync with Claude Code 2.1.293-2.1.296. This release covers eighteen Must Update items (one promoted by Stage 2, and seven missed changelog bullets folded into existing items by Stage 2) and one May Update item. The `doc-drift-auditor` sweep found no contradictions. `scripts/check-doc-drift.sh` was clean before and after, and the `docs/claude-code-facts.json` diff was `claude_code_version`-only.

### Added

- **agent-development**: `autoCompactWindow` agent frontmatter and `--agents` field, an integer token count that only lowers the window a subagent inherits and has no effect on a main `--agent` session; type and 100,000-1,000,000 range read from the 2.1.296 binary (CC 2.1.296)
- **hook-development**: `onFailure` for command and HTTP hooks; `"block"` makes a hook that cannot start, times out, exits with an unexpected code, or prints invalid JSON block the action as exit code 2 would, and it is ignored for async hooks and on Stop, SubagentStop, TaskCompleted, and TeammateIdle (CC 2.1.295)
- **agent-development**: `CLAUDE_CODE_WORKFLOW_SUBAGENT_MODEL` runs every workflow agent on one model (CC 2.1.296)
- **plugin-structure**: `subagentStatusLine` per-subagent status line, with `agentType` in its payload (CC 2.1.293)
- **plugin-structure**: mod version history for CC 2.1.293, 2.1.295, and 2.1.296 (`isDeferred` on `$.tool.register`, `mock.session`, `$.ui.notify`, `Button` children, and the guard, reload, and `config.set` fixes)
- **agent-development**: `claude --debug` names unrecognized frontmatter fields in custom agent files (CC 2.1.296)
- **hook-development**: wording guidance for instruction-style `prompt` and `agent` hooks, which CC 2.1.294 now judges correctly
- **marketplace-structure / plugin-structure**: `claude plugin validate` README install-line advice (CC 2.1.295); `marketplace add` refusals for uninstallable and `constructor`-like names (CC 2.1.295-2.1.296); settings-file warnings, submodule fetching, the Errors tab confirmation, and the Windows HTTPS clone retry
- **plugin-settings / plugin-structure**: avoid `constructor` and `prototype` as `userConfig` option keys (CC 2.1.295 options, CC 2.1.296 secrets)

### Changed

- **mcp-integration**: the MCP tool description and server instruction cap is 4,096 characters (CC 2.1.296), and descriptions loaded through tool search are cut at 16,384 (CC 2.1.295); the official docs still say 2,048
- **agent-development / skill-development**: `haiku` resolves to Claude Haiku 5.5 on the Anthropic API (CC 2.1.293); the 2.1.296 binary leaves Haiku 5.5 out of the task-tracking tool set, so `model: haiku` agents there lose TaskCreate and TodoWrite
- **agent-development / skill-development**: subagents preload at most 32 skills from `skills`, each once (CC 2.1.295)
- **mcp-integration**: WebSocket messages over 16 MiB close the connection (CC 2.1.295); claude.ai connectors negotiate protocol 2026-07-28 by default (CC 2.1.295); runtime fixes for headless reconnect backoff, pagination cursors, file extensions, switched-off servers, Windows stdio shutdown, and the HTTP memory leak (CC 2.1.293-2.1.296)
- **hook-development**: managed PreToolUse `"continue": false` denials and managed prompt-hook blocks end the turn (CC 2.1.296); managed PostToolUse `updatedMCPToolOutput` applies (CC 2.1.296); `CLAUDE_ENV_FILE` reaches Bash after `/resume` and `/branch` (CC 2.1.295) and PowerShell (CC 2.1.296); async hook multi-line JSON and SessionStart resume fixes (CC 2.1.295); `--debug` hook timing (CC 2.1.296); `FORCE_COLOR=3` in background sessions (CC 2.1.295); same-name plugins leaving hooks out (CC 2.1.296)
- **agent-development**: `--tools` and `--restricted` cover late-registering built-in tools (CC 2.1.295), and per-agent tool lists are no longer described as session-wide (CC 2.1.293)
- **skill-development**: `allowed-tools` and `effort` dropped in `-p` runs, and forked skills from Workflow subagents returning to the main conversation, both fixed (CC 2.1.295); claude.ai-synced skill fixes (CC 2.1.293, 2.1.296); `claude plugin eval` Docker Desktop fix (CC 2.1.293)
- **plugin-structure / plugin-settings**: claude.ai-synced plugin dependency and hook fixes (CC 2.1.295-2.1.296), and the tampered server-managed settings cache fix (CC 2.1.295)

## [0.50.1] - 2026-10-10

### Changed

- Mod (function-hook plugin) authoring now defers to Claude Code's built-in `plugin-authoring` skill. That skill writes API types for the running build, ships working examples, and starts hot reload, none of which plugin-dev can do. The `plugin-dev` skill description drops "function hooks", "Claude Mods", and "mods" as triggers and names the built-in skill instead. The Function-Hook Plugins section of `references/plugin-structure/references/advanced-topics.md` drops its copies of the layout, module shape, rendering, hot-reload, and validation guidance, and keeps when to choose a mod, the auto-mode and managed-rule risks, and a per-version history of mod changes.

## [0.50.0] - 2026-10-07

Sync with Claude Code 2.1.290-2.1.292. This release covers eighteen Must Update items (two promoted by Stage 2) and three Stage 2-confirmed contradictions from the `doc-drift-auditor` sweep. 2.1.291 had no plugin-relevant entries. `scripts/check-doc-drift.sh` was clean before and after.

### Added

- **marketplace-structure / plugin-structure**: `claude plugin install <plugin> --marketplace <source>` adds the marketplace if needed, under the same policy checks as `claude plugin marketplace add`, then installs (CC 2.1.292)
- **agent-development**: Agent tool `effort` parameter for per-spawn reasoning effort, and how it relates to the agent definition's effort and the Workflow `agent()` option (CC 2.1.292)
- **agent-development / skill-development**: Claude Code's 256-character name limit; a longer agent name is rejected, and a longer skill or plugin-file `name` is ignored (CC 2.1.292)
- **plugin-structure**: mods API additions: `prompt.autocomplete`, workflow agents in `agent.spawn`, `$.model.complete` prompt caching (CC 2.1.292); `tool.check` `agentId` and `ceiling`, `turn.step` `serverToolUses`, `ThemeKey`/`Color` typings (CC 2.1.290); `claude plugin validate` `gatingHooks` (CC 2.1.290) and refusal of redeclared `$.state` `var`s (CC 2.1.292); hook behavior fixes for deny-after-`next(e)`, `tool.check` dialogs, `tool.call` arguments, and long reasons (CC 2.1.290-2.1.292)
- **mcp-integration**: stdio servers negotiate protocol 2026-07-28 by default, `MCP_PROTOCOL_NEGOTIATION=legacy` opts out, and slow servers are remembered for 7 days (CC 2.1.292); MCP tool names over 128 characters, prefix included, are left out with an MCP error (CC 2.1.292)
- **hook-development**: WebFetch `offset` in the tool-input table (CC 2.1.290) and Agent `effort` (CC 2.1.292)

### Changed

- **agent-development**: `permissionMode: auto` falls back when auto mode is unavailable (settings, circuit breaker, or unsupported model) (CC 2.1.292)
- **hook-development**: a PreToolUse `allow` no longer skips the prompt for reads from network (UNC) paths (CC 2.1.292); `<system-reminder>` tags in hook output are escaped (CC 2.1.292); permission rules and safety checks apply to input rewritten by `updatedInput` (CC 2.1.290)
- **agent-development / hook-development**: an in-process teammate's `agent_id` is its agent ID, with `name@team` in `teammate_id`, and TeammateIdle no longer fires from a teammate's subagents or forks (CC 2.1.290)
- **skill-development / command-development**: `allowed-tools` grants last only for the invoking turn after leaving auto or plan mode (CC 2.1.292); `[BANG]` shell commands with raw control characters are refused, and CRLF multi-line blocks work on Windows (CC 2.1.290)
- **skill-development**: a skill whose `name` differs from its folder name is found by `name`, and the listing shows both (CC 2.1.290)
- **mcp-integration**: `allowedMcpServers` URL rules and `disableClaudeAiConnectors` cover `.mcp.json`, plugin, and agent MCP entries (CC 2.1.290)
- **agent-development**: the interactive session's WebSearch budget refills at 100 calls/hour (`CLAUDE_CODE_WEB_SEARCH_REFILLS_PER_HOUR`) instead of stopping at 200 calls (CC 2.1.290); `CLAUDE_CODE_OVERLOADED_RETRY_BASE_DELAY_MS` (CC 2.1.292)
- **plugin-structure**: `claude plugin test` fails on a failed `expect` or a refused stub answer (CC 2.1.292); the built-in plugin-authoring skill gives a one-command mod install for READMEs (CC 2.1.290)
- **hook-development**: ConfigChange no longer fires spuriously from sandboxed Bash on Linux, and the `${CLAUDE_PLUGIN_ROOT}` quoting rule cites the async Stop hook loop fixed in CC 2.1.290

### Fixed

- **agent-development**: an agent with no `permissionMode` inherits the session's permission mode (usually auto), not `default`; the overview and `permission-modes-rules.md` no longer call `default` implicit
- **agent-development**: the agent-file conversion template in `agent-creation-prompt.md` uses a `description: |` block scalar, since a plain scalar holding `<example>` blocks is invalid YAML
- **plugin-structure**: `manifest-reference.md` limits `${user_config.KEY}` in hook commands to exec form; shell-form hooks, monitors, and `headersHelper` reject it (CC 2.1.207)
- **agent-development / skill-development / agents**: the 3-50 agent identifier rule and the 64-character skill name rule are labeled as plugin-dev and Agent Skills spec conventions, not Claude Code limits

## [0.49.0] - 2026-10-04

Sync with Claude Code 2.1.284-2.1.289. This release covers twenty-two Must Update items (one added and two promoted by Stage 2), one May Update item, and seven Stage 2-confirmed contradictions from the `doc-drift-auditor` sweep. `scripts/check-doc-drift.sh` was clean before and after, and the `docs/claude-code-facts.json` diff was `claude_code_version`-only.

### Added

- **plugin-structure**: Claude Mods announcement (CC 2.1.287) and new mod APIs: `$.ui.selection()` (CC 2.1.288), `agent.spawn` for teammates, idle and waiting states in `$.agent.list()`, and one agent id across plugin hook events (CC 2.1.289); a failing `Client` raising `ui.fault` (CC 2.1.289); the built-in `cc-plugin-you-should-know@builtin` mod (CC 2.1.287); `claude plugin test`; managed deny and ask rules holding over a mod's approval (CC 2.1.289)
- **plugin-structure**: `claude plugin configure <plugin>` with `--values-stdin` (CC 2.1.285) in the manifest reference, headless/CI guide, CLI section, and overview
- **plugin-structure / mcp-integration**: `claude plugin install --config <server>.<key>=<value>` for bundled `.mcpb` MCP servers, and unconfigured `.mcpb` servers being reported (CC 2.1.285)
- **mcp-integration**: per-tool `_meta['anthropic/alwaysLoad']` override (CC 2.1.285) and server `alwaysLoad: false` deferring every tool (CC 2.1.287); `claude mcp get` hiding plugin stdio command, args, and env values (CC 2.1.285); URL prompts on the 2025-11-25 protocol and the `bareElicitationCapability` config key (CC 2.1.287)
- **hook-development**: `asyncRewake` hook option (wakes Claude on exit 2; missing-script fix in CC 2.1.287); `{"decision": "block"}` declining Elicitation and ElicitationResult (CC 2.1.284); `updatedInput` under auto mode leaving the classifier with no verdict (system prompts 2.1.287); synchronous hooks no longer hanging on background processes (CC 2.1.285)
- **lsp-integration**: per-server `requestTimeout` (default 60000 ms) and `${user_config.*}`/`${CLAUDE_PLUGIN_ROOT}` substitution in `initializationOptions` and `settings` (CC 2.1.288)
- **agent-development**: `SubagentHandback` one-call report delivery (CC 2.1.285); plugin agents spawned by name as teammates keeping their prompt, tools, `disallowedTools`, and effort (CC 2.1.288)
- **skill-development**: a project or user skill named `verify` runs before commits, except docs-only and tests-only commits (CC 2.1.286)
- **plugin-structure / marketplace-structure**: `claude plugin validate` checks both the marketplace and the plugin when a folder holds both manifests (CC 2.1.289)

### Changed

- **plugin-structure**: the "Plugin authoring" skill now ships in the built-in plugin `cc-plugin-plugin-authoring` (CC 2.1.284), not as bundled system-prompt text; `/plugin-types` and `.claude/types` are gone, and API declarations come as `types/claude-code.d.ts`
- **plugin-structure / agent-development / hook-development**: auto mode is the default starting mode for interactive terminal and VS Code sessions (CC 2.1.284) and for `claude -p` and Python Agent SDK sessions on third-party providers or with telemetry off (CC 2.1.285). This replaces the Manual-default statement
- **hook-development**: PreToolUse and PermissionRequest hooks block the call when matching fails or the tool input cannot be serialized (CC 2.1.288); InstructionsLoaded reports `agent_id`/`agent_type` for subagent loads and effort, and rules load on Write and Edit (CC 2.1.288); `idle_prompt` no longer fires while background agents run (CC 2.1.288)
- **plugin-structure / skill-development / command-development**: under `allowManagedPermissionRulesOnly`, only plugins from an official Anthropic source or a managed-vouched source keep `allowed-tools` pre-approval (CC 2.1.284)
- **plugin-structure / marketplace-structure**: npm sources that are git repositories or folders are refused, and dependencies install only from registry packages (CC 2.1.286)
- **skill-development**: the pre-commit RAN/NOT RUN rule was removed from Claude's commit guidance (CC 2.1.286)

### Fixed

- **plugin-structure**: removed the workaround of symlinking external files into a plugin, which contradicts installation refusing symlinks that resolve outside the plugin root
- **hook-development / plugin-structure**: the plugin `hooks.json` examples in `migration.md` and `component-patterns.md` now use the required `hooks` wrapper
- **plugin-settings**: settings files are re-read on every hook run, so edits apply without a restart; the overview, examples, `parse-frontmatter.sh`, and `validate-settings.sh` no longer say a restart is needed, and writers are told to replace the file atomically
- **command-development**: the plugin data pattern writes to `${CLAUDE_PLUGIN_DATA}` instead of the cached plugin directory
- **command-development / skill-development**: `model: inherit` guidance reconciled; `check-frontmatter.sh` warns instead of erroring
- **agent-development**: the README permission example uses `mcp__plugin_<plugin-name>_<server-name>__*`
- **skill-development / command-development**: two "see the main SKILL.md" pointers now name the topic overview

## [0.48.0] - 2026-09-28

Sync with Claude Code 2.1.281-2.1.283. This release covers nineteen changelog-driven Must Update items (two promoted by Stage 2), one May Update item, and eight Stage 2-confirmed contradictions from the `doc-drift-auditor` sweep. It also ships the fixes that were pending under Unreleased. `scripts/check-doc-drift.sh` was clean before, and the `docs/claude-code-facts.json` diff was `claude_code_version`-only.

### Added

- **plugin-structure**: `claude plugin validate` checks section in `manifest-reference.md`. It covers component paths for `outputStyles`, `themes`, `monitors`, and `lspServers` that must exist and stay inside the plugin (CC 2.1.283); MCP errors and warnings (CC 2.1.281); the unquoted `${CLAUDE_PLUGIN_ROOT}` shell-form hook warning (CC 2.1.281); and hook-failure errors that name the plugin (CC 2.1.281). A summary is in the overview, and the `plugin-validator` agent checks the same things
- **plugin-structure**: listing metadata keys accepted in `plugin.json` since CC 2.1.281 (`icon`, `screenshots`, `classification`, `privacyPolicyUrl`, `supportUrl`, `termsOfServiceUrl`, `documentationUrl`, and alternate spellings), read from the 2.1.283 binary
- **plugin-structure**: `plugin_errors` in the stream-json `system/init` message, with the `path` field for `--plugin-dir` failures (CC 2.1.283), the entry shape from the binary, a jq load check, and the Remote Control caveat that a missing key is not a clean load
- **plugin-structure / marketplace-structure**: `--plugin-dir` on a folder of plugins that also has `.claude-plugin/marketplace.json` loads its plugins (CC 2.1.281). Only direct child folders load, so a `plugins/<name>/` layout needs the flag pointed at `plugins/`
- **plugin-structure**: plugins without `version` are restored at the installed commit when cached files are missing (CC 2.1.283)
- **marketplace-structure**: `claude plugin validate` fails plugin or marketplace names Claude Code cannot install (CC 2.1.283)
- **mcp-integration**: MCP validation checks (CC 2.1.281), URL-mode elicitation on 2026-07-28 protocol connections (CC 2.1.281), and `anthropic-skills` servers listing no skills or prompts (CC 2.1.282)
- **skill-development / command-development / agent-development**: `/doctor prompt-audit` (also `/checkup prompt-audit`, CC 2.1.283)
- **skill-development**: `claude plugin eval` requires git 2.31 or later when git is installed (CC 2.1.283); `Skill(skill:<name>)` deny rules match aliases and display names (CC 2.1.283)
- **hook-development**: `mcp_tool` hooks on blocking events wait for their server to connect, up to the MCP connect timeout (CC 2.1.281)
- **agent-development**: `--agents` accepts inline JSON and, with `-p`, a JSON file path, and allows an empty `prompt` (CC 2.1.281)
- **hook-development**: `validate-hook-schema.sh` warns on shell-form commands that leave `${CLAUDE_PLUGIN_ROOT}` unquoted
- **plugin-structure**, **command-development**: how a plugin's `bin/` directory reaches the shell — appended to the Bash tool's `PATH` behind existing entries, Bash tool only (hooks and MCP servers reference `${CLAUDE_PLUGIN_ROOT}/bin/<name>` explicitly), paths with shell metacharacters left off — and the claude.ai organization-settings rejection of plugins with a top-level `bin/`, with the `scripts/` workaround
- **mcp-integration**: credential variables that are read as empty toward a remote server's `url` and `headers` (Claude Code's own keys, cloud tokens, proxy and registry variables, `OTEL_*`), the warning text, and subprocess environment scrubbing

### Changed

- **plugin-structure / hook-development**: function-hook plugins ("mods") rewritten from the CC 2.1.283 bundled "Plugin authoring" skill. Element constructors come from `$.ui.resolve(e)`, not a JSX package import. The layout is `hooks/hooks.json` `{ "modules": [...] }` with `register(on, options)` and `($, e, next)` hooks, and no `experimental` manifest flag. The module has no DOM and no Node. Hot reload needs a once-per-session consent that only the user can answer, `$.state` and `$.store` persist across reloads, and the `types/index.d.ts` state contract is checked by `claude plugin validate`
- **skill-development / command-development / mcp-integration**: the `anthropic-skills` namespace is reserved since CC 2.1.282. Skill folders, command files, and workflow commands in it no longer load, and `Skill(anthropic-skills:*)` allow rules cover only claude.ai-synced skills. The CC 2.1.282 `claude-ai` reservation was reverted in CC 2.1.283; the binary's list is `anthropic-skills` alone
- **skill-development / command-development / plugin-structure**: under managed `allowManagedPermissionRulesOnly`, repository, user, and `--add-dir` skills and commands, and skills-directory plugin manifests, no longer pre-approve tools through `allowed-tools` (CC 2.1.282)
- **plugin-structure / agent-development**: interactive sessions on third-party providers or with telemetry off start in auto mode when no permission mode is configured (CC 2.1.283). This replaces the "start in `default` (Manual) mode" statement and qualifies the Manual-default note
- **agent-development**: the `/agents` wizard is gone; typing `/agents` only explains where it went (CC 2.1.281)
- **plugin-settings / plugin-structure**: the AGENTS.md fallback works on Bedrock, Vertex, Foundry, gateways, and telemetry-off sessions since CC 2.1.281. It was documented as not yet available there
- **skill-development**, **command-development**: `disable-model-invocation: true` skills are left out of the model-facing skill listing and refused by the Skill tool; the Auto-Discovery column says so
- **mcp-integration**, **lsp-integration**, **plugin-structure**: variable expansion in plugin MCP and LSP config covers `command`, each `args` entry, `env` values, remote `url` and `headers`, and LSP `workspaceFolder`, and includes `${CLAUDE_PROJECT_DIR}`; only the braced `${VAR}` form expands
- **lsp-integration**: `workspaceFolder` examples use `${CLAUDE_PROJECT_DIR}`; the editor-style `${workspaceFolder}` placeholder does not exist and logs a missing-variable error
- **hook-development**: prompt and agent hook examples use the real reply shape `{ok, reason?, impossible?}` and the one real placeholder `$ARGUMENTS`; `$TOOL_INPUT`, `$TOOL_NAME`, and `$USER_PROMPT` do not exist. The permission-confirmation pattern is a command hook returning `permissionDecision: "ask"`, since a prompt hook cannot open the permission dialog
- **agent-development**: `TeamCreate` and `TeamDelete` listed with the removed tools

### Fixed

- **plugin**: the shipped `hooks/hooks.json` quotes `${CLAUDE_PLUGIN_ROOT}`, clearing the `claude plugin validate` warning it raised on CC 2.1.281 and later. The other 45 hook and monitor `command` examples across plugin-structure, hook-development, and marketplace-structure are quoted the same way
- **mcp-integration**: `tool-usage.md` no longer says agents can call MCP tools without pre-approval. Background agents, the default, fail on unapproved permission requests
- **plugin-structure**: the overview's "changes take effect on the next Claude Code session" now matches immediate activation (CC 2.1.221) and apply-on-menu-close (CC 2.1.268)
- **plugin-structure**: `manifest-reference.md` no longer says a plugin without `.claude-plugin/plugin.json` is never recognized; `strict: false` marketplace entries can stand in for it
- **hook-development**: `hook-input-schemas.md` lists `tool_use_id` on PreToolUse and PostToolUseFailure as well as PostToolUse, and adds the `agent_needs_input` and `agent_completed` notification types (CC 2.1.198)
- **hook-development**: the `Setup` gotcha says only command hooks run there, rather than that it accepts only command hooks
- **command-development**: the `model: sonnet` example no longer calls `sonnet` the default; an omitted `model` inherits the conversation model
- **plugin-structure**: `github-actions.md` scopes the "slash commands don't work headless" statement to skill slash commands
- **scripts**: `validate-agent.sh`, `test-agent-trigger.sh`, `check-frontmatter.sh`, `validate-command.sh`, and `hook-linter.sh` report every warning instead of exiting at the first one (`((count++))` returns nonzero at zero under `set -e`), and `validate-agent.sh` and `test-agent-trigger.sh` finish when an optional frontmatter field is absent
- **upstream sync**: the apply stage now runs in its own `update-applier` agent, so the orchestrator no longer spends one turn per documentation edit and a large release range no longer hits the 150-turn limit (the 2026-09-22 run stopped mid-apply on a 55-item manifest)

## [0.47.0] - 2026-09-23

Sync with Claude Code 2.1.274-2.1.280 (the upstream changelog has no 2.1.279 entry). This release covers eighteen changelog-driven Must Update items, three May Update items, and thirteen Stage 2-confirmed contradictions from the `doc-drift-auditor` sweep. Where the manifest left the correct side open, the CC 2.1.280 binary or an empirical run settled it. `scripts/check-doc-drift.sh` was clean before and after, and the `docs/claude-code-facts.json` diff was `claude_code_version`-only.

### Added

- **hook-development**: `mcp_server` tool-event input field (CC 2.1.274). It is `{name, source}` on PreToolUse, PostToolUse, PostToolUseFailure, PermissionRequest and PermissionDenied for `mcp__*` tools. Trust decisions should key on `source`, never on the server name or tool-name prefix. Shape read from the 2.1.280 binary
- **hook-development**: top-level `$schema` in `hooks/hooks.json` is ignored at load (CC 2.1.274), and `validate-hook-schema.sh` now accepts it in the plugin wrapper
- **hook-development**: SubagentStop hooks with a specific matcher no longer fire for subagents with an empty agent type (CC 2.1.275)
- **mcp-integration**: `"type": "sdk"` entries are skipped with a warning in `.mcp.json`, plugins, settings and agent files (CC 2.1.274), because only an SDK host can register in-process servers
- **mcp-integration**: `CLAUDE_CODE_MAX_MCP_DESCRIPTION_LENGTH` (CC 2.1.280), with the cap stated exactly as 2,048 characters, and `CLAUDE_CODE_MCP_STARTUP_WAIT_MS` (CC 2.1.274) for the first non-interactive turn's MCP wait. The wait is also noted in `headless-ci-mode.md`
- **marketplace-structure**: npm plugin source section. npm sources are fetched with `npm pack --ignore-scripts` and integrity-verified (CC 2.1.275), so install scripts never run. The caveat is also in `advanced-topics.md` beside `claude plugin install npm-package-name`
- **marketplace-structure**: `/plugin install <plugin> --marketplace <source>` (CC 2.1.275)
- **marketplace-structure**: reserved marketplace names are refused on add and stop loading if already added (CC 2.1.280). The section now lists the official names, the imitation patterns and the reserved source names read from the binary, replacing the old one-line stub
- **plugin-settings**: AGENTS.md is read in a project with no CLAUDE.md (CC 2.1.277). Also noted in `github-actions.md`
- **agent-development**: subagent results reach the main agent framed as subagent output (CC 2.1.277), with guidance to write final reports as data, not directives
- **lsp-integration**: background subagents can use the LSP tool (CC 2.1.280), and `claude --bg` no longer exits when a plugin's LSP server exits (CC 2.1.277)
- **plugin-structure**: `claude -p` and SDK sessions exit with code 1 after an internal error instead of hanging (CC 2.1.277). `--forward-subagent-text` now includes `context: fork` skill subagents (CC 2.1.275)

### Changed

- **hook-development**: PermissionRequest no longer runs agent hooks (CC 2.1.280) and shows an error pointing to command or HTTP hooks. The change is documented in the overview, `event-schemas.md`, `advanced.md` and `advanced-topics.md`, and `validate-hook-schema.sh` reports it as an error. The Types cell stays `All` because config still accepts the hook
- **agent-development**: `opus` resolves to Claude Opus 5.5 (`claude-opus-5-5`, CC 2.1.280). `fable` and full model IDs are documented as valid `model` values, and `validate-agent.sh` and `create-agent-skeleton.sh` now accept them, matching the 2.1.280 agent schema
- **agent-development / plugin-settings**: CC 2.1.277 removed the TaskOutput tool. `taskOutputMaxChars` and `TASK_MAX_OUTPUT_LENGTH` are marked as having no effect. The `BashOutput`/`AgentOutput` alias sentence was rechecked against the 2.1.280 binary, which lists all three names among tools it no longer offers
- **marketplace-structure / plugin-structure**: Git LFS files are left as pointers in plugin and marketplace clones (CC 2.1.274). Per the binary, `skipLfs` now "has no effect" and was dropped from the source examples
- **plugin-structure**: a plugin or marketplace directory without its own git repository no longer takes its version from an enclosing repository (CC 2.1.274)

### Fixed

- **agent-development**: `Write(path)` permission rules are never matched by file permission checks (CC 2.1.275). `Edit(path)` covers Write, Edit and NotebookEdit, so the `Write(./output/*)` and `Write(tests/**)` rule examples were rewritten. The binary's guidance says hook `if` conditions still use each tool's own name, so the `if` example in `advanced.md` stays and now carries that distinction
- **hook-development / skill-development**: prompt and agent hook replies are validated against `{ok, reason?, impossible?}` and fail with `Schema validation failed` otherwise, per the 2.1.280 binary. The overview's "standard hook output" claim and the `{"decision": "stop"|"continue"}` examples in `advanced.md` and `advanced-frontmatter.md` were corrected
- **agent-development**: background is the Agent tool's default execution mode. The "Foreground (default)" line and the isolation-mode table contradicted the CC 2.1.198 note and the binary
- **agent-development**: `dontAsk` never prompts. Blocked Categories now say those operations are denied there, and the least-privilege tip no longer treats `dontAsk` as the looser mode
- **agent-development**: `bypassPermissions` is no longer described as bypassing every check. The same file lists the security monitor, `blockReadsOutsideWorkingDirectories` and the subshell-`rm` guard as exceptions
- **plugin-structure**: the agent-hook summary listed 5 blocked events. The authoritative count is the 20 non-conversation events, plus PermissionRequest at run time
- **command-development**: plugin commands in subdirectories were documented as auto-discovered and namespaced. A CC 2.1.280 `claude plugin details` run showed that default discovery is not recursive, that listed subdirectories load without a namespace, and that setting `commands` replaces the default, which matches `component-patterns.md`
- **plugin-structure**: plugin MCP/LSP config was said to expand "`CLAUDE_PLUGIN_ROOT` and `CLAUDE_PLUGIN_DATA` only". That claim is now scoped to the plugin variables in its table, and user env vars, `${user_config.KEY}` and `headers` are named
- **hook-development**: frontmatter hooks were said to receive `CLAUDE_PLUGIN_ROOT` "only" while the same topic recommended `${CLAUDE_PROJECT_DIR}` there. They receive both, but not `CLAUDE_PLUGIN_DATA`
- **hook-development**: PermissionRequest `updatedPermissions` in `advanced.md` was an object and is now the array of rule objects from `event-schemas.md`. `mcp_tool` hooks are described as "accepted on" all 33 events, with the Setup and SessionStart skips stated. The overview no longer lists `permission_mode` as a field every hook receives. `plan` mode is described as read-only exploration, not "no tool execution"
- **hook-development**: `scripts/README.md` named two hook types while the validator accepts five

## [0.46.0] - 2026-09-16

Sync with Claude Code 2.1.272-2.1.273. Six changelog-driven Must Update items (two promoted from May Update by Stage 2), eight May Update items applied, and twelve Stage 2-confirmed contradictions from the `doc-drift-auditor` sweep. CC 2.1.272 was "Bug fixes and reliability improvements" with no itemized entries, so every changelog-driven item comes from 2.1.273. `scripts/check-doc-drift.sh` was clean before and after the run, and the `docs/claude-code-facts.json` diff was `claude_code_version`-only.

### Added

- **mcp-integration**: "Reconnection Is Bounded" section in `server-types.md` — automatic reconnection applies to remote transports only (HTTP, SSE, WebSocket; never stdio) and retries **5 times with exponential backoff** (waits of 1s, 2s, 4s, 8s, doubling to a 30s cap) before marking the server failed. CC 2.1.273 adds a user-facing notification pointing at `/mcp` when reconnection gives up
- **mcp-integration**: `allowManagedMcpServersOnly` and `disableClaudeAiConnectors` administrator keys, plus the CC 2.1.273 fix that stops these and `deniedMcpServers` from being silently ignored when server-managed settings are also present. Notes `managedSourcesBehavior: "merge"` and warns that enterprise policy validated on a pre-2.1.273 build may not actually have applied
- **plugin-settings**: `syncClaudeAiSkills` setting and the `CLAUDE_CODE_SYNC_SKILLS` environment variable — a control separate from `syncClaudeAiPlugins`. Previously synced skills move to `~/.claude/skills/.trash` at next launch, the "recoverable trash" of the CC 2.1.273 changelog line
- **plugin-settings**: `OTEL_LOG_TOOL_DETAILS=1` now carries real agent, skill, plugin and MCP server names on cost and token metrics (CC 2.1.273) — a disclosure fact for enterprise deployment docs
- **agent-development**: `CLAUDE_AUTO_BACKGROUND_TASKS` and its ~2-minute mid-run backgrounding threshold, with the CC 2.1.273 fixes for SDK/`stream-json` dropping a backgrounded subagent's final report and for agents reported as failed when the final streamed reply omitted token usage or a model id
- **agent-development**: `permissions.blockReadsOutsideWorkingDirectories` — makes file tools refuse fenced paths in **every** permission mode, an explicit exception to the mode table, including the CC 2.1.273 memory-directory exclusion
- **agent-development**: "Recently Added Tool Names" recording `FetchInboxMessage` (CC 2.1.273) and `AppifactRepl` (CC 2.1.272), both system-prompts-sourced and flagged as lower confidence
- **skill-development**: git behavior constrained while a skill runs (CC 2.1.273) — skill-scoped refusal of force, delete, mirror, prune, hook-bypassing, push-option and receive-pack push forms, and the requirement that commit messages and PR bodies be supplied inline
- **plugin-structure**: `CLAUDE_CODE_AUTO_MODE_SERVER=1` (CC 2.1.273) — auto mode on Bedrock, Vertex and Foundry now uses the local classifier by default. Scoped explicitly to *which* classifier runs, not *which* commands are classified

### Changed

- **agent-development**: `Agent(...)` and `Task(...)` documented as **aliases** for the same agent-spawn tool in `settings.json` permission rules, with `Agent` canonical. Settled against the CC 2.1.273 binary, whose rule parser normalizes `Task` to `Agent` through an alias map (alongside `KillShell`/`KillBash` → `TaskStop` and `BashOutput`/`AgentOutput` → `TaskOutput`), and confirmed empirically: a deny list containing both spellings plus a bogus name warns only about the bogus one. Both existing spellings in the reference docs are valid; neither is unenforced
- **skill-development**: budget admission order (project → user → plugin) and name-shadowing precedence (Enterprise > Personal > Project > Plugin) labelled as two separate mechanisms in all four places they appear, instead of reading as one fact stated in contradictory orders
- **skill-development**: `skill-creator-original.md`'s `<5k words` SKILL.md body budget marked as the generic standalone-skill figure, with plugin skills' `<3k words` called out
- **hook-development**: `permission_mode` no longer claimed as present on every event — it is absent from SessionStart and InstructionsLoaded, and the reference now recommends reading it defensively

### Fixed

- **agent-development**: `permission-modes-rules.md` shipped the CC 2.1.268 "deny and ask rules survive obfuscation" guarantee as current fact. **CC 2.1.273 reverted it** — `Read`/`Edit` deny rules no longer cover Bash lines the permission checker cannot analyze, and commands like `time -p make build` prompt again instead of being denied. Plugin authors relying on the documented guarantee had weaker protection than stated. The adjacent CC 2.1.268 symlink paragraph was not reverted and is preserved, now with an explicit note saying so
- **hook-development**: PostToolUse's tool-output field is `tool_response`, not `tool_result` — corrected in `hook-input-schemas.md`, the `advanced.md` worked example, and the `test-hook.sh` fixture, where the wrong name silently yielded `null`
- **hook-development**: all five `test-hook.sh --create-sample` fixtures emitted `"permission_mode": "ask"`, which is not a member of the facts file's `permission_modes`. Replaced with `default`, and dropped from the SessionStart and SessionEnd payloads where the field is absent
- **hook-development**: the UserPromptSubmit fixture used `user_prompt` instead of `prompt`; the Stop fixture carried SessionEnd's `reason` and omitted `stop_hook_active`, making a Stop hook's loop guard untestable; and `--create-sample SessionEnd` emitted a SessionStart payload with neither `source` nor `reason`. Each fixture now matches its event schema
- **agent-development**: system-prompt length guidance given in **words** (up to 5,000 for a "comprehensive" agent) against a 10,000-**character** limit that `validate-agent.sh` actually enforces. Converted to character bands in `system-prompt-design.md` and `agent-creator.md`, which had been propagating the word figure into every generated agent
- **skill-development**: the Skill + Agent comparison table said `context: fork` "inherits parent context" while the same file and the agent-development overview said it does not inherit conversation history. Corrected to separate context with prompt-cache sharing
- **mcp-integration**: `examples/stdio-server.json` — indexed as a copy-paste config — passed `${CLAUDE_PROJECT_DIR}`, which the manifest reference states is not expanded in MCP server configuration. Switched to `${CLAUDE_PLUGIN_ROOT}` with a comment naming the variables that do expand

## [0.45.0] - 2026-09-15

Sync with Claude Code 2.1.271. Five changelog-driven updates, one ground-truth addition that also cleared the outstanding `DRIFT M` finding, and six Stage 2-confirmed contradictions from the `doc-drift-auditor` sweep.

### Added

- **agent-development**: `omitClaudeMd` agent frontmatter field (CC 2.1.271) — runs a subagent without user, project, and local CLAUDE.md files while managed policy files still load. Documented with the three facts the changelog omits, all read from the 2.1.271 binary: it takes effect **only** when the agent is spawned as a subagent (no effect on `--agent` main sessions), it is an optional boolean accepting `true`/`false` and the quoted string forms, and an invalid value raises **no** validation error — it silently falls through to undefined, unlike `background` and `memory`. Added to the frontmatter table, the field notes, and the optional-field list in `complete-agent-examples.md`
- **plugin-structure**: `--accept-command <sha256>` on `claude plugin install`/`update` (CC 2.1.271) — pins acceptance to exactly the marketplace-declared command a previous `--json` run reported as `shownCommand.sha256`, replacing `-y`. Covers command sources *and* the `headersHelper` that fetches the archive, is scoped to one plugin and catalog, and is required whenever stdin or stdout is not a TTY. Documented with the record-then-pin CI pattern
- **plugin-structure**: `userConfig` option field `options` — constrains a `string` option to a fixed list and makes `/config` render it as a picker. A stored value outside the list counts as **unset** rather than raising a validation error, so it pairs with `default`. Added as a table row and a worked example
- **mcp-integration**: unreadable enterprise `managed-mcp.json` is now fail-closed (CC 2.1.271) — the broken file keeps exclusive MCP control, no plugin-declared MCP servers load, and the session warns at startup. Documented as a troubleshooting path, since the plugin still reports as installed and enabled while supplying zero tools
- **plugin-structure**: per-command `allowed_domains` (CC 2.1.271), the 64 MiB self-hosted-runner host config limit and `--host-config-snapshot disk|memory`
- **agent-development**: cost-aware subagent delegation guidance (CC 2.1.271) — the bias toward inline work for small, known-target tasks, replacing the Agent tool's retired usage notes

### Changed

- **agent-development**: Monitor **tool** watches always carry a deadline (CC 2.1.271) — `timeout_ms` defaults to 300000ms, caps at 1800000ms, and drops to 600000ms under `-p`, with one `[Monitor timed out — re-arm if needed.]` notice at expiry. The no-timeout `persistent` option is gone
- **skill-development**, **command-development**, **plugin-structure**: inline `[BANG]` shell commands in skills and slash commands now follow default-mode permission rules instead of the auto-mode safety classifier (CC 2.1.271). `autoMode.classifyAllShell` no longer describes their handling, so the `classifyAllShell` section carries an explicit carve-out and authors are directed to ordinary `permissions.allow`/`deny` rules
- **mcp-integration**: `alwaysLoad` mid-conversation usability extended to Foundry and Claude Platform on AWS sessions (CC 2.1.271)

### Fixed

- **hook-development**, **skill-development**: agent and skill frontmatter `hooks:` were documented as accepting only `PreToolUse`, `PostToolUse`, and `Stop`, contradicting the agent topic's "all hook events are supported". Settled against the 2.1.271 binary: frontmatter hook registration iterates the full 33-event list with no allowlist, so the agent topic was right. The real constraint is **lifetime** — a frontmatter hook exists only while its component is active, so session-lifecycle events register without error but usually have no chance to fire. The exception, an agent run as the main session agent via `--agent`, is now stated explicitly. Corrected across four files in both topics — prose and comparison tables in `hook-development/references/advanced.md` and `skill-development/references/advanced-frontmatter.md`, plus the summary lines in each topic's `overview.md`
- **plugin-structure**: `manifest-reference.md` claimed constrained `userConfig` choices "are not expressible in the schema" and prescribed a manual-validation workaround for a feature the runtime provides. Two further closure sentences enumerated the accepted option keys without `options`, asserting it would fail validation
- **agent-development**: three templates shipped the exact plain-scalar `description:` form the same skill documents as fatal — including the Quick Start block labelled "copy-paste ready" — so the plugin's own generator and its examples disagreed. `overview.md`, `agent-creation-system-prompt.md`, and `agent-creation-prompt.md` now use `description: |` block scalars
- **plugin-structure**: Monitor-tool expiry advice ("watches expire", "re-arm an expired watch") was misfiled under the `experimental.monitors` manifest field. Host-armed monitors run for the **session lifetime** and their entries take no timeout field — the schema is exactly `name`, `command`, `description`, `when`. Replaced with the correct behavior and a cross-reference to the tool-side deadline rules

### Notes

- `manifest-reference.md:511` was deliberately left unedited. Stage 1 proposed rewording its "persistent Monitor tasks" description; Stage 2 checked the binary and found it verbatim-correct, so editing it would have *introduced* drift. The line that was actually wrong was :544
- `AskUserQuestion` availability in headless/`--print` mode remains unresolved, carried forward from v0.44.1

## [0.44.1] - 2026-09-13

Documentation drift fixes. No new Claude Code releases in range — the changelog baseline stays at 2.1.270, the version the ground-truth facts were read from. Nine contradictions found by the `doc-drift-auditor` sweep and confirmed by Stage 2 against `docs/claude-code-facts.json` (CC 2.1.270) and by parsing the affected files.

### Fixed

- **agent-development**: agent frontmatter examples and the `create-agent-skeleton.sh` generator emitted YAML that no parser accepts — a plain-scalar `description:` ending in `Examples:` followed by column-0 `<example>` blocks fails with `mapping values are not allowed here`. All five templates in `complete-agent-examples.md` and the generator's heredoc now use a `description: |` block scalar with indented examples, matching the shipped agents and `standard-plugin.md`
- **agent-development**: `create-agent-skeleton.sh` told authors `tools` takes an array; it is a comma-separated string, as the frontmatter reference and every worked example state
- **agent-creator agent**: emitted `skills:` as a YAML sequence against the reference's comma-separated string form, and used an unparseable inline `description:` placeholder
- **hook-development**: `examples/validate-write.sh` and `examples/validate-bash.sh` wrote their permission decisions to stderr under `exit 2`, where no JSON is parsed — every `"ask"` branch hard-blocked the call instead of showing a dialog. Decisions now go to stdout with `exit 0` and carry `hookEventName`/`permissionDecisionReason` in place of `systemMessage`
- **hook-development**: twelve snippets across `advanced.md`, `migration.md`, `patterns.md`, and `hook-input-schemas.md` emitted a top-level `{"decision": "deny"}` — a value the top-level `approve|block` enum does not define — on stderr under `exit 2`. Replaced with `hookSpecificOutput.permissionDecision` on stdout with `exit 0`
- **hook-development**: `event-schemas.md` omitted `mcp_tool` from the "Hook types:" line of all 13 conversation events while listing it for the other 20, contradicting the topic overview. Settled by `docs/claude-code-facts.json`: `hook_types` includes `mcp_tool` with no per-event exclusion, and `http_hook_unsupported_events` names only `SessionStart` and `Setup`
- **skill-development**: the visibility budget documented two incompatible eviction rules — "longer descriptions are excluded first" against source-priority ordering stated in two other files. Corrected subtractively to the corroborated priority rule (project, then user, then plugin)
- **skill-development**: `frontmatter-templates.md` described `context` as "extra context injected with the skill"; it takes `fork` and runs the skill in a subagent
- **skill-reviewer agent**: referred to "the skill-development skill"; it is a reference topic inside the one consolidated `plugin-dev` skill

### Notes

- `AskUserQuestion` availability in headless/`--print` mode remains unresolved. Stage 2 marked the finding **unknown** — `headless-ci-mode.md` calling the tool unavailable and `event-schemas.md` documenting a headless answer-injection pattern are not strictly incompatible, and neither the facts file nor upstream docs settle it. Neither side was edited

## [0.44.0] - 2026-09-13

Synced with Claude Code v2.1.268-v2.1.270.

### Added

- **skill-development**: `claude plugin eval` documented as generally available (CC 2.1.269) — case layout (`prompt.md` + `graders/`, optional `case.yaml`, `mocks/<server>/<tool>.md`), the six grader types (`regex`, `tool_used`, `tool_order`, `file_exists`, `llm`, `baseline`), `--eval-dir`, `--json` and HTML reports, MCP mock recording, and the directory-trust requirement
- **plugin-structure**: `experimental.evals` plugin.json field (CC 2.1.269) for pointing the eval harness at a case directory; `--json` on `claude plugin install`/`uninstall`/`update`/`enable`/`disable` with the `command`/`outcome`/`message`/`pluginId`/`scope`/`failureCode` object and `errorDetails`/`noteDetails` in `plugin list --json` (CC 2.1.268); `/plugin` menu changes applying on menu close (CC 2.1.268); plugin archive extraction hardening (CC 2.1.269); root-level `SKILL.md` discovery and unreadable-default reporting (CC 2.1.268); JSX surface-specific limitations and mobile rendering (CC 2.1.268); `permission_denials` covering path-deny-blocked Read/Edit/Write in stream-json (CC 2.1.269); organization plugins loading headless and on Desktop (CC 2.1.269)
- **hook-development**: SessionEnd's 1.5-second budget documented as shared across hooks, raised by a longer per-hook `timeout` up to a 60-second ceiling (CC 2.1.268); PermissionRequest hooks firing in `--print` mode (CC 2.1.268); SessionStart hooks no longer gating the first render on `--continue`/`--resume` (CC 2.1.268)
- **agent-development**: `!`-prefixed deny/ask rules scoped to their own settings source (CC 2.1.269); `Edit()` deny rules and the write-path check covering Bash `tee` destinations (CC 2.1.269); deny/ask rules applying through symlinked directories and opaque Bash wrappers (CC 2.1.268); plain `WebFetch` rules no longer gating Artifact reads and updates (CC 2.1.268); `CLAUDE_CODE_WORKFLOW_MAX_CONCURRENT_AGENTS` (CC 2.1.269); respawn trust boundary for in-process teammates (CC 2.1.268); model-gating of task-tracking tools (CC 2.1.268)
- **lsp-integration**: `exit` sent even when `shutdown` fails, so servers that reject `shutdown` params are no longer left running at session end (CC 2.1.269)
- **mcp-integration**: `alwaysLoad` servers connecting mid-conversation usable on the next turn, synced plugin servers reconnecting on remote resume, and query-parameter reordering no longer forcing a reconnect (CC 2.1.269); `${VAR}` secrets redacted in MCP diagnostics (CC 2.1.268)
- **marketplace-structure**: `headersHelper` and git-source secret redaction fixes (CC 2.1.268, 2.1.269)

### Fixed

- **skill-development**: model invocation documented as the default rather than the opposite — the "Skills Require Explicit Invocation" section claimed Claude "cannot invoke it autonomously" and that every activation needs `/skillname`, contradicting auto-discovery, the Skill tool, and the `disable-model-invocation` opt-out documented elsewhere
- **skill-development / command-development**: the Skill-tool character budget is 1% of the context window in characters (8,000 for a 200K window), not 15,000 and not ~2%/~16KB; the per-skill description cap in the model-facing listing is 1,536 characters, so the "250 characters, full description still used for matching" claim was wrong on both halves
- **marketplace-structure**: `strictKnownMarketplaces` is a list of owner-wildcard entries, not a boolean — the schema table, its example, and the overview bullet all said `true`
- **agent-development**: nested subagent depth is 3 levels, not 5; the orchestration guidance built on the 5-level figure was stale CC 2.1.172-era text
- **hook-development**: `permissionDecision: "defer"` suspends the tool call; it is not a pass-through to the normal permission flow (`passthrough` is a separate, distinct behavior)
- **hook-development / plugin-settings**: plugin hooks refresh via `/reload-plugins` within a session; the blanket "hooks cannot be hot-swapped, restart `claude`" claim now applies only to hooks declared in `settings.json` (fixed in three places)
- **lsp-integration**: `claude /install-plugin` is not a command — replaced with `claude plugin install` and `--plugin-dir` in the LSP overview and the minimal-LSP example README
- **plugin-structure**: the "What Does NOT Work in Headless Mode" slash-command bullet narrowed to skill slash commands, which the same file's `claude -p "/reload-plugins"` example contradicted; sandbox confinement claims corrected (CC 2.1.268)
- **skill-reviewer agent / skill-development**: the agent's optional-frontmatter list and the frontmatter-template table were stale subsets, omitting `disallowed-tools`, `model`, `hooks`, `paths`, and `argument-hint`
- **plugin-structure**: monitor watches documented as expiring — use bounded watches, check for an existing monitor before arming, re-arm expired ones (CC 2.1.268)
- **drift guard**: check D reads the hook validator's type-switch arms with a linear regex, so it finishes on any script shape instead of hanging; the version-sync check is removed because `version-check.yml` already enforces it
- **upstream sync**: CI installs the exact Claude Code release named by the newest upstream changelog heading, and the audited changelog range never extends past the version recorded in `docs/claude-code-facts.json`, so `Last audited:` names only releases whose binary the run inspected

## [0.43.1] - 2026-09-13

### Fixed

- **plugin-structure**: `plugin.json` examples validate: `repository` is a string URL, `author` is an object (no string form), `agents` and `commands` take file paths (a directory is not accepted for `agents`; setting either field turns off auto-loading of its default directory), `monitors` and `themes` live under `experimental` (the top-level forms still load but are deprecated); `commands`, `agents`, `outputStyles`, `experimental.themes`, and `experimental.monitors` replace their default directories, `skills` adds to it, and `hooks`, `mcpServers`, `lspServers` merge; the LSP `${CLAUDE_PLUGIN_ROOT}` example carries the required `extensionToLanguage`
- **compatibility log**: the correction-audit row no longer names a Claude Code version in its range column, so the changelog-driven baseline is read only from the `Last audited:` header

### Added

- **Drift guard (maintainer tooling, not shipped in the plugin)**: `scripts/extract-cc-facts.sh` extracts hook events, per-event hook-type support, `userConfig` schema, permission modes, and enum values from the installed Claude Code binary into `docs/claude-code-facts.json`; `scripts/check-doc-drift.sh` compares the references, validator script, and CI allowlist against those facts, runs `claude plugin validate` over every documented `plugin.json`, resolves every relative path, and blocks names of removed features
- **update-from-upstream pipeline**: Stage 0 runs the drift guard against the newest CLI before reading changelogs; Stage 1b dispatches the `doc-drift-auditor` agent for prose contradictions; the changelog-differ reads the version baseline only from the `Last audited:` header and treats a facts-file diff as an upstream change; the manifest verifier re-runs cited checks; the reviewer fails on any drift line
- **CI**: `upstream-sync.yml` installs the latest Claude Code CLI and passes it to the action (the action's default is 2.1.19); `doc-drift.yml` installs the same CLI and runs the full drift check, including `claude plugin validate --json` over every documented `plugin.json`, on pull requests touching the plugin, the pipeline, the facts file, or the scripts. Drift-only sync runs use `claude/doc-drift-<date>` branches and open no PR when nothing beyond the CLI version changed

## [0.43.0] - 2026-09-13

Corrects references that had drifted from Claude Code behaviour, reported in [#62](https://github.com/kylesnowschwartz/plugin-dev/issues/62), plus internal contradictions found in a full sweep of the references. Every claim below is checked against Claude Code 2.1.270.

### Fixed

- **plugin-structure**: `userConfig` options require `type` (`string`, `number`, `boolean`, `directory`, `file`), `title`, and `description`; documented the optional `required`, `default`, `multiple`, `sensitive`, `min`, `max` fields, the strict schema, the option-key identifier rule, and the absence of an enum type. The documented example passes `claude plugin validate`
- **plugin-structure**: sensitive `userConfig` values live inside the existing `Claude Code-credentials` keychain item under `pluginSecrets/<plugin>@<marketplace>/<KEY>`, not a separate item
- **marketplace-structure**: `metadata.pluginRoot` applies only to bare-name plugin sources; `./relative` sources resolve from the marketplace root and ignore it. Fixed the two example marketplaces that combined `pluginRoot` with `./` sources
- **hook-development**: event table corrected to the 33 events Claude Code dispatches. Added `UserPromptExpansion`, `PostToolBatch`, `TaskCreated`, and `Setup` with input schemas; removed `PostSession` and `BackgroundTasksChanged`, which do not exist. Removed the "No Setup event" gotcha
- **hook-development**: prompt and agent hooks run on 13 events only (`PreToolUse`, `PostToolUse`, `PostToolUseFailure`, `PostToolBatch`, `PermissionRequest`, `PermissionDenied`, `UserPromptSubmit`, `UserPromptExpansion`, `Stop`, `SubagentStop`, `TeammateIdle`, `TaskCreated`, `TaskCompleted`); the other 20 are dispatched without a live conversation and reject them with `hook_type_unsupported`. HTTP hooks are unavailable on `SessionStart` and `Setup`; `mcp_tool` is accepted wherever `command` is but is skipped on `Setup` and on `SessionStart` at launch (no MCP client context). `validate-hook-schema.sh` and the CI component-validation allowlist follow the same matrix
- **hook-development**: `SessionStart` matchers include `fork`; `SessionEnd` reasons are `clear`, `resume`, `logout`, `prompt_input_exit`, `other`; `permission_mode` is an optional string carrying `default`, `acceptEdits`, `bypassPermissions`, `plan`, `dontAsk`, or `auto`; Python SDK hook coverage cited from the `claude-agent-sdk` source
- **hook-development**: `references/event-schemas.md` is the single per-event matcher reference; `references/advanced.md` explains matcher syntax and no longer carries a partial, stale table
- **agent-development**: `permissionMode` values are `default`, `acceptEdits`, `dontAsk`, `bypassPermissions`, `plan`, `auto`; `delegate` is not a permission mode; `dontAsk` denies anything that would have prompted rather than skipping checks
- **plugin-structure**: agent examples use the `name`/`description`/`model`/`color` frontmatter with `description: |` block scalars (the one-line form is invalid YAML) instead of the older `capabilities` field; command frontmatter has no `name` field; the TUI command is `/plugin`
- **command-development**: `check-frontmatter.sh` accepts and validates `disallowed-tools`
- **plugin-validator agent**: accepts bare-name marketplace sources when `metadata.pluginRoot` is set
- **skill-development**: SKILL.md body guidance is consistently under 3,000 words; scoped-hook tables say 33 events
- Broken relative paths and "hook-development skill" wording fixed across agent-development, command-development, plugin-structure, plugin-settings, and SKILL.md; `mcp-integration` transport list includes WebSocket

### Added

- **plugin-structure**: `CLAUDE_PLUGIN_DATA` — per-plugin state directory at `~/.claude/plugins/data/<plugin>-<marketplace>`, created on install and removed on uninstall, available to plugin hooks and MCP/LSP server configs but not to skill-frontmatter hooks
- **plugin-structure**: `claude plugin install` does not prompt for `userConfig`; documented the "not yet set" message, the absence of `CLAUDE_PLUGIN_OPTION_*` until configured, and `--config KEY=VALUE` for unattended installs (also in headless-ci-mode)
- **plugin-structure**: `lspServers` section in the manifest reference
- **marketplace-structure**: for a local-directory marketplace, `${CLAUDE_PLUGIN_ROOT}` is the source directory itself, so edits apply on the next session without reinstall
- **hook-development**: PreToolUse `ask` renders as `Hook PreToolUse:<Tool> requires confirmation ... [plugin:<name>]` interactively and becomes a block in headless mode; `background_tasks` and `session_crons` input fields on `Stop` and `SubagentStop`

## [0.42.0] - 2026-09-10

### Added

- **plugin-settings**: Documented `maxEffortLevel` setting to cap effort level (thinking budget) across all providers for cost control (CC 2.1.267)
- **plugin-structure**: Documented `--system-prompt-snapshot off` flag for forcing fresh prompt rendering, useful for debugging cached prompt issues (CC 2.1.267)
- **plugin-structure**: Documented function-hook plugin engine interface expansion — settings and environment access, inbound session deliveries among hook events (CC 2.1.267)
- **plugin-structure**: Documented hook-failure handlers — `.catch` handlers, one-time transcript notices for failures and unloaded modules, debug logging of every occurrence (CC 2.1.267)
- **plugin-structure**: Documented JSX surface element constructor clarification — destructuring requirement for Box/Text/Svg, keyed box hover style scoping (CC 2.1.267)
- **hook-development**: Documented Bash `description` parameter now requires plain-language command summaries rather than repeating command text (CC 2.1.267)
- **plugin-structure**: Documented `--plugin-dir` flag extended to support plugin folders — directories containing multiple plugins are now auto-loaded (CC 2.1.265)

## [0.41.0] - 2026-09-07

### Added

- **skill-development**: Documented `/skill-doctor` restored to GA status — identifies unused skills consuming context budget, diagnoses triggering problems, analyzes description effectiveness, suggests trigger phrase improvements (CC 2.1.261)
- **plugin-settings**: Documented `bashOutputMaxChars` and `taskOutputMaxChars` settings — control maximum output size up to 128K characters (CC 2.1.261)
- **plugin-settings**: Documented `timeFormat` and `timeZone` settings for customizing time display (CC 2.1.257)
- **agent-development**: Documented `--append-subagent-system-prompt-file` flag for handling oversized subagent system prompts (CC 2.1.261)
- **plugin-structure**: Documented SDK initialize plugins parameter for programmatic plugin loading without CLI expansion (CC 2.1.261)
- **plugin-structure**: Documented `/reload-plugins` command now available in headless sessions (CC 2.1.260)
- **plugin-structure**: Documented function-hook plugins — new pattern for hooks defined as JavaScript/TypeScript functions with JSX runtime access and hot reload support (CC 2.1.260-2.1.261)
- **plugin-structure**: Documented JSX runtime primitives (Box, Text, Svg) for UI rendering in function-hook plugins (CC 2.1.257, expanded 2.1.259)
- **plugin-structure**: Documented plugin authoring guidance simplification — reduced boilerplate, clearer separation between render and logic hooks (CC 2.1.261)
- **mcp-integration**: Documented expanded `allowedMcpServers` behavior with glob patterns and prefix matching (CC 2.1.259)
- **mcp-integration**: Documented `managedMcpServers` enterprise setting for organization-provisioned HTTP/SSE MCP servers (CC 2.1.259)

## [0.40.0] - 2026-08-31

### Added

- **hook-development**: Documented PreModelSwitch and PostModelSwitch hook events (30th and 31st events) for model switching control and observability — PreModelSwitch can block, confirm, or annotate; PostModelSwitch is observability-only (CC 2.1.251)
- **plugin-structure**: Documented Remote Control subagent tool call streaming — live streaming of subagent tool calls to Remote Control clients extends `--forward-subagent-text` capability (CC 2.1.251)
- **plugin-structure**: Documented plugin path traversal security fix — installation now rejects plugins with `..` path segments or symlinks escaping the plugin root (CC 2.1.251)
- **hook-development**: Documented symlink vulnerability fix in Read/Write/Edit tools — stricter symlink handling rejects symlinks resolving outside sandbox paths (CC 2.1.251)
- **hook-development**: Documented Grep/Glob symlink deny rule fix — permission rules now correctly apply to symlinked paths (CC 2.1.251)
- **mcp-integration**: Documented schedule local MCP server limitation — local MCP servers cannot be attached to cloud routines; only Claude.ai connectors work (CC 2.1.251)

### Changed

- **skill-development**: Plugin Eval (`claude plugin eval`) and Skill Doctor (`/skill-doctor`) marked as removed from bundled prompts (CC 2.1.251)
- **skill-development**: Built-in skill patterns (Workflow authoring reference, Cost optimization skill, Admin API reference) marked as removed from bundled prompts as part of major documentation removal (CC 2.1.251)

## [0.39.0] - 2026-08-28

### Added

- **agent-development**: Documented SendFeedback tool for drafting feedback reports directly within Claude Code sessions (CC 2.1.247)
- **agent-development**: Documented experimental.cacheTtl agent frontmatter field for per-agent prompt cache TTL configuration (CC 2.1.248)
- **agent-development**: Documented Coordinator mode forced-inheritance variant — worker model parameter ignored, downshifting guidance explicit (CC 2.1.248)
- **skill-development**: Documented Workflow authoring reference skill — demonstrates pattern of extracting detailed technical content from tool descriptions into dedicated reference skills (CC 2.1.248)
- **skill-development**: Documented Cost optimization skill — demonstrates advanced Admin API integration patterns for data-driven workflow design (CC 2.1.247)
- **skill-development**: Documented Admin API reference for enterprise integrations (CC 2.1.247)
- **skill-development**: Documented Writing for the user strict formatting requirements — standalone, answer-first messages without em dashes, parentheticals, or reasoning commentary (CC 2.1.247)
- **skill-development**: Documented /loop fixed-interval variant removal — only dynamic-mode variant remains (CC 2.1.248)
- **hook-development**: Documented invalid JSON from hooks now reported as error — hooks returning invalid JSON are no longer silently treated as plain text (CC 2.1.248)
- **plugin-settings**: Documented syncClaudeAiPlugins setting for controlling whether plugins are synchronized from Claude.ai (CC 2.1.246)
- **plugin-structure**: Documented plugin.json UTF-8 BOM fix — installation failure caused by byte-order mark now fixed (CC 2.1.246)

## [0.38.0] - 2026-08-22

### Added

- **agent-development**: Documented cross-session `notify_when_idle` parameter for one-shot idle notifications — use instead of polling or status-chasing messages (CC 2.1.236)
- **agent-development**: Documented SendMessage ambiguous recipient display — user-facing explanations for inexact names, unavailable sessions, and exact-name confirmation requirements (CC 2.1.239)
- **agent-development**: Documented coordinator mode capability-aware routing — user-message routing based on worker capabilities, `blocked` worker outcomes, concise launch updates, teammates as addressable agents (CC 2.1.239)
- **plugin-structure**: Documented built-in "Concise" output style — leads with results, skips preamble, preserves detail when requested (CC 2.1.237)
- **marketplace-structure**: Documented plugin marketplace `headersHelper` support for minting HTTP headers for private marketplace authentication (CC 2.1.238)
- **skill-development**: Documented previously invoked skills context broadening — request/argument text anywhere in restored skill bodies is now historical context after compaction (CC 2.1.239)
- **hook-development**: Documented Edit/Write path-sensitive read-before-edit guidance — files inside working directory no longer require prior Read call (CC 2.1.236)

## [0.37.0] - 2026-08-19

### Added

- **agent-development**: Documented non-fork subagent delegation consolidation — unified, capability-aware guidance that adapts based on general-purpose agent availability, superseding separate foreground/background delegation examples (CC 2.1.235)
- **agent-development**: Documented subagent forking enabled by default — fork is now the standard behavior, "fork experiment" renamed to "fork gate" (CC 2.1.232)
- **agent-development**: Documented session-to-session messaging via @-mentions — peer discovery with `name [ref]` addressing syntax, `<cross-session-message>` wrappers, remote-bridge reply-only constraints (CC 2.1.232)
- **agent-development**: Documented capability-aware `subagent_type` behavior — omitting `subagent_type` now triggers fallback behavior when general-purpose agents unavailable, plan-specific subagent restrictions apply (CC 2.1.235)
- **agent-development**: Documented ListAgents cloud session limitations — cloud sessions can receive messages but cannot yet reply to another session (CC 2.1.232)
- **agent-development**: Documented Web reading specialist agent type — dedicated WebFetch delegation agent for focused, source-grounded reports from untrusted pages (CC 2.1.232)
- **skill-development**: Documented plugin eval (`claude plugin eval`) and /skill-doctor early access features for plugin evaluation and skill diagnostics, enabled via `CLAUDE_CODE_WALNUT_SPIRE=1` (CC 2.1.233-2.1.235)
- **hook-development**: Documented Notification hooks Desktop/VS Code fix — `permission_prompt` matcher now works correctly in Desktop and VS Code environments (CC 2.1.233)
- **plugin-structure**: Updated headless mode subagent forking documentation — forking now enabled by default, `CLAUDE_CODE_FORK_SUBAGENT` may no longer be required (CC 2.1.232)

## [0.36.0] - 2026-08-13

### Added

- **marketplace-structure**: Documented command-backed plugin sources — new `command` source type that executes local commands to emit plugin directory paths, supporting dynamic plugin provisioning from internal package managers (CC 2.1.229)
- **agent-development**: Documented ListAgents session kind labels (`offline`, `cloud`) for Remote Control-connected account listings (CC 2.1.228-2.1.229)
- **agent-development**: Documented foreground agent restriction guidance — foreground agents should only be used when the very next action depends on their result and no other useful work can proceed (CC 2.1.227)
- **agent-development**: Documented SendUserFile expanded guidance — send complete drafts and meaningful updates as produced, exclude scratch files and incremental-save noise, re-send only materially changed files (CC 2.1.227)
- **skill-development**: Documented pre-commit skill checks pattern — skills designed for verification should display visible RAN/NOT RUN status before nontrivial commits (CC 2.1.225)

## [0.35.0] - 2026-08-07

### Added

- **hook-development**: Documented PreToolUse auto-allow hooks no longer bypass tool restrictions in background agent tasks — security fix ensuring tool restrictions remain enforced in unsupervised contexts (CC 2.1.222)
- **agent-development**: Documented 200-subagent spawn cap removed — sessions can now spawn unlimited subagents, though concurrency and depth limits remain (CC 2.1.224)
- **agent-development**: Documented worktree isolation now prevents destructive git commands against main checkout — forked/isolated sessions cannot run `git reset --hard`, `git clean`, etc. against the main working copy (CC 2.1.222)
- **agent-development**: Documented cross-session messaging — `SendMessage` and `ListAgents` now support cross-machine communication with new `crossSessionInbound` and `dialogExpiry` settings (CC 2.1.224)
- **plugin-structure**: Documented HTTPS archive plugin sources with optional SHA-256 pinning for installing plugins from zip archives without git/npm (CC 2.1.224)
- **marketplace-structure**: Documented owner wildcard entries (`"owner/*"`) for `strictKnownMarketplaces` and `blockedMarketplaces` managed settings (CC 2.1.223)

## [0.34.0] - 2026-08-04

### Added

- **plugin-structure**: Documented plugin validation warnings for marketplace/plugin names rejected by Claude Desktop sync (CC 2.1.221)
- **plugin-structure**: Documented root-level skill support — plugins can now use `"skills": "."` to load a root-level SKILL.md (CC 2.1.221)
- **plugin-structure**: Documented plugin immediate activation — plugins now auto-activate when safe, removing `/reload-plugins` requirement (CC 2.1.221)
- **marketplace-structure**: Documented `/plugin install` automatic catalog refresh before reporting not-found (CC 2.1.221)
- **agent-development**: Documented forked conversation worktree isolation — forked background conversations cannot enter the original session's worktree and must create separate worktrees (CC 2.1.221)

## [0.33.0] - 2026-07-28

### Changed

- **Breaking: Claude Opus 5 is now default model** — `opus` resolves to Opus 5 (native 1M-token context, $10/$50 per Mtok); adaptive thinking on by default; new `xhigh` effort value added (CC 2.1.219)
- **Breaking: `/fork` redesigned** — Now copies conversations to background sessions instead of foreground forks; work delivered asynchronously (CC 2.1.212)
- **Breaking: Skills require explicit invocation** — `/verify` and `/code-review` no longer auto-execute; users must invoke with `/skillname` (CC 2.1.215)
- **Breaking: Agent names cannot contain colons** — Colons reserved for scoped naming; existing agents with colons will fail validation (CC 2.1.216)
- **Breaking: Single-segment `dir/**` hook conditions** — Now match only `<cwd>/dir`; use `**/dir/**` for any-depth matching (CC 2.1.218)

### Added

- **hook-development**: Documented DirectoryAdded hook event (29th event) for mid-session directory registration via `/add-dir` or SDK requests (CC 2.1.219)
- **hook-development**: Documented SessionStart `source: "fork"` for distinguishing forked sessions from genuine resumption (CC 2.1.214/2.1.218)
- **plugin-structure**: Documented `sandbox.filesystem.disabled` setting for disabling filesystem sandboxing (CC 2.1.216)
- **plugin-structure**: Documented `sandbox.network.strictAllowlist` setting for enforcing network domain allowlists (CC 2.1.219)
- **agent-development**: Documented session resource limits — 200 WebSearch calls/session, 200 subagent spawns/session, 20 concurrent subagents, 3-level nesting depth (CC 2.1.212/2.1.217/2.1.219)
- **agent-development**: Documented MCP auto-background at 2-minute timeout (CC 2.1.212)
- **agent-development**: Documented subagent delegation restraint guidance — simple tasks should be done directly (CC 2.1.215)
- **skill-development**: Documented skills require explicit invocation change (CC 2.1.215)
- **skill-development**: Documented boolean frontmatter expansion — yes/no/on/off/1/0 now accepted (CC 2.1.216)

## [0.32.0] - 2026-07-16

### Added

- **mcp-integration**: Documented RefreshMcpTools tool for on-demand resynchronization of MCP server tool lists without reconnecting servers (CC 2.1.211)
- **mcp-integration**: Documented MCP connectors vs MCP servers distinction — connectors are claude.ai-hosted, servers are locally configured; tool naming and availability differences (CC 2.1.209)
- **agent-development**: Documented background vs foreground delegation patterns — self-contained prompts for background, status-only replies while pending, async agent metadata handling (CC 2.1.211)
- **plugin-structure**: Documented `--forward-subagent-text` flag for stream-json output mode to capture subagent output in CI pipelines (CC 2.1.211)

## [0.31.0] - 2026-07-14

### Changed

- **All six oversized topic overviews restructured to concept-map + routing tier** — hook-development (6,884 → 2,093 words), agent-development (6,765 → 2,096), skill-development (4,280 → 1,524), plugin-structure (4,103 → 1,756), mcp-integration (3,096 → 1,511), command-development (2,703 → 1,500). Each overview now holds core concepts, decision tables, and a routing table with when-to-read triggers covering every file in its references/, examples/, and scripts/; full-manual detail relocated into the references tier (deduped against existing coverage, zero content loss — all CC version annotations verified preserved)

### Added

- **skill-development**: `references/skill-loading-and-runtime.md` — skill discovery, precedence, nested/scoped skills, Invoke Skill tool, slash-skill stacking, `skillOverrides`/`disableBundledSkills`, dynamic content, hot-reload, `/skills` menu, compaction behavior
- **mcp-integration**: `references/operations.md` — server lifecycle, session env vars, resources, tool search, managed server controls, error handling, debugging, performance, output limits, `claude mcp` CLI
- **agent-development**: `references/orchestration-and-tools.md` — Agent tool usage notes, sub-agent nesting, SendUserFile, SendMessage "main", Workflow tool limits and effort, browser file upload
- **command-development**: `references/built-in-commands.md` — built-in state/session/config/plugin management commands (`claude project purge`, `/cd`, `/config`, `/plugin list`)

### Fixed

- **hook-development**: agent-type hooks documented as Stop/SubagentStop-only — corrected to all events per current upstream docs (most useful on decision-control events)
- **hook-development**: per-type timeout defaults corrected — command/http/mcp_tool default to 600s (not 60s/30s), prompt 30s, agent 60s; UserPromptSubmit and MessageDisplay lower the 600s types to 30s/10s
- **hook-development**: `advanced.md` output schemas aligned with `event-schemas.md` — PreToolUse `defer` (CC 2.1.89), PostToolUse `updatedToolOutput` (CC 2.1.121), Notification `agent_needs_input`/`agent_completed` matchers (CC 2.1.198)
- **hook-development**: `event-schemas.md` said WorktreeCreate was Command-only, contradicting the support matrix — corrected to Command + HTTP
- **plugin-structure**: `manifest-reference.md` self-contradiction on the `experimental` field — root-level layout marked as pre-CC 2.1.129, nested layout documented as current
- **plugin-structure**: overview carried a stale 10-event hook list — replaced with a route to the hook-development topic's 28-event table
- **agent-development**: superseded CC 2.1.117 background-job guidance merged into the CC 2.1.128 section; generic agent template restored into `complete-agent-examples.md`; two dangling cross-file pointers repointed

## [0.30.1] - 2026-07-14

### Fixed

- **hook-development**: `validate-hook-schema.sh` rejected the plugin `hooks/hooks.json` wrapper format — now detects and unwraps it (settings format still accepted)
- **hook-development**: `validate-hook-schema.sh` aborted on the first warning or error under `set -e` (`((count++))` returns 1 from 0); counters now use safe arithmetic
- **hook-development**: `validate-hook-schema.sh` stale tables — knows all 28 events (was 22), accepts `mcp_tool` type (requires `server`/`tool`), warns on commas in matchers (CC 2.1.191), per-event type support matrix updated (PostSession command-only, WorktreeCreate command+http), removed outdated prompt-hook support warning

## [0.30.0] - 2026-07-14

### Added

- **hooks**: PreToolUse guard — reads from `~/.claude/plugins` (Read/Glob/Grep/Bash) inject context directing Claude to invoke the plugin-dev skill and consult the claude-code-guide subagent; fires once per session via a `$TMPDIR` marker

## [0.29.0] - 2026-07-13

### Changed

- **Breaking: Plugin option values no longer read from project settings** — `pluginConfigs` are no longer read from project-level `.claude/settings.json`; only user settings (`~/.claude/settings.json`), `--settings` flag, and managed settings are honored. Plugin developers and users who stored plugin configuration in project settings must migrate to user settings. (CC 2.1.207)

### Fixed

- **hook-development**: Documented shell-injection prevention fix — `${user_config.*}` interpolation in shell-form hook commands is now rejected. Hooks must use exec form (`args` array) or read values via `$CLAUDE_PLUGIN_OPTION_<KEY>` environment variables. Also affects monitors and headersHelper. (CC 2.1.207)

## [0.28.0] - 2026-07-10

### Added

- **hook-development**: Documented BackgroundTasksChanged hook event (28th event) for tracking background task state changes with replace-set semantics, unspecified ordering, and id-only payloads (CC 2.1.203)
- **mcp-integration**: Documented MCP servers failed to connect system reminder — explains how Claude Code handles connection failures, treating tools as unavailable and displaying diagnostic information (CC 2.1.205)
- **plugin-settings**: Documented /doctor CLAUDE.md trimming check guidance — what content to keep (gotchas, rationale, non-standard conventions) vs remove (codebase-derivable layouts, copied schemas, generic advice) (CC 2.1.206)

## [0.27.0] - 2026-07-04

### Added

- **agent-development**: Documented subagents now run in background by default — Agent tool defaults to `run_in_background: true`, use `run_in_background: false` for foreground execution (CC 2.1.198)
- **agent-development**: Documented extended thinking inheritance — subagents inherit session's extended thinking configuration (CC 2.1.198)
- **agent-development**: Documented ListAgents tool for programmatic agent discovery — lists in-process subagents, local/cloud sessions, and remote bridge sessions (CC 2.1.200)
- **agent-development**: Documented isolated worktree shipping instructions — background agents in worktrees should commit, push branch, and open draft PR autonomously (CC 2.1.198)
- **agent-development**: Documented Manual default permission mode — default permission mode across all interfaces is now Manual (CC 2.1.200)
- **skill-development**: Documented slash-skill stacking — users can load up to 5 skills simultaneously via stacked invocations (CC 2.1.199)
- **skill-development**: Documented verify skill auto-persistence — working build/launch/drive recipes saved to `.claude/skills/verify/SKILL.md` (CC 2.1.200)
- **skill-development**: Documented project skill shadowing warning — creating new project skills can shadow built-ins; only edit existing skills except verify (CC 2.1.200)
- **hook-development**: Documented background agent notification matchers — `agent_needs_input` and `agent_completed` for Notification hook (CC 2.1.198)
- **hook-development**: Documented SessionStart/Setup/SubagentStart stderr fix — stderr now properly shows in transcript with exit code 2 (CC 2.1.199)
- **plugin-structure**: Documented plugin and skill discovery tools — SearchPlugins, SearchSkills, SearchMcpRegistry, SuggestConnectors, ListConnectors (CC 2.1.199)

## [0.26.0] - 2026-07-01

### Added

- **skill-development**: Documented Invoke skill tool for programmatic skill loading — scoped skill-name resolution, optional args, and no re-invocation of already-loaded skills (CC 2.1.196)
- **agent-development**: Documented Claude Sonnet 5 as default model with native 1M-token context window — `sonnet` now resolves to Sonnet 5, scheduled agents default to `claude-sonnet-5` (CC 2.1.197)
- **agent-development**: Documented SendUserFile `display` parameter for inline vs attachment rendering — use `"inline"` for charts/HTML/images, `"attachment"` for files to save (CC 2.1.196)

## [0.25.0] - 2026-06-28

### Added

- **hook-development**: Documented hyphenated matcher exact match requirement — matchers with hyphens now require exact matches instead of substring matching, use wildcard patterns for partial matches (CC 2.1.195)
- **hook-development**: Documented comma-separated matchers fix — hooks with comma-separated matchers silently never fired; use pipe-separated patterns instead (CC 2.1.191)
- **plugin-structure**: Documented external plugins via project settings no longer re-prompting for consent on subsequent sessions (CC 2.1.195)
- **plugin-structure**: Documented `autoMode.classifyAllShell` setting for stricter shell command classification (CC 2.1.193)
- **plugin-structure**: Documented `sandbox.credentials` setting for controlling credential access in sandboxed execution (CC 2.1.187)
- **plugin-structure**: Documented plugin auto-rename with marketplace `previousNames` mapping (CC 2.1.193)
- **mcp-integration**: Documented `claude mcp login/logout` CLI commands for OAuth authentication management (CC 2.1.186)
- **mcp-integration**: Documented MCP headersHelper automatic retry on 401 with fresh credentials (CC 2.1.193)
- **agent-development**: Documented Monitor tool WebSocket (`ws`) source type for real-time data streaming (CC 2.1.195)
- **agent-development**: Documented `Agent(type)` deny rules enforcement fix (CC 2.1.186)
- **skill-development**: Documented skill frontmatter case acceptance — kebab-case, snake_case, and camelCase all work for field names (CC 2.1.186)
- **mcp-integration**: Documented `ReadMcpResourceDirTool` for MCP directory resource listings with `server` and `uri` parameters (CC 2.1.186)

## [0.24.0] - 2026-06-19

### Added

- **command-development**: Documented `/config key=value` command syntax for setting configuration values directly from the prompt (CC 2.1.181)
- **mcp-integration**: Documented `tool_use_meta` wrapper-level field carrying per-block display metadata (`display_name`, `server_display_name`, `icon_url`) for MCP tool calls (CC 2.1.181)
- **agent-development**: Documented auto mode blocked commands — additional destructive git commands (`git stash drop/clear`, `git restore`, `git clean`, `git checkout -- .`) and infrastructure destruction commands (`terraform/pulumi/cdk/terragrunt destroy`) now require explicit user approval (CC 2.1.182-2.1.183)
- **agent-development**: Documented read-only authorization inheritance — once read-only access is authorized for a target, further read-only commands are cleared for the session without re-approval (CC 2.1.179)

## [0.23.0] - 2026-06-16

### Added

- **hook-development**: Documented tool parameter matching syntax (`Agent(model:opus)`) for granular permission control based on tool input parameters (CC 2.1.178)
- **skill-development**: Documented nested skill directories with collision handling — skills in nested `.claude/skills/` directories display as `<dir>:<name>` format when collisions occur (CC 2.1.178)
- **skill-development**: Documented directory-scoped skills with prefix naming (`apps/web:deploy`) — most specific directory wins based on files being worked on (CC 2.1.178)
- **agent-development**: Documented agent `isolation: "remote"` option for running agents in CCR (Claude Code Runner) sandbox as background tasks (CC 2.1.178)
- **agent-development**: Documented SendMessageTool `"main"` recipient for background subagents to message the main conversation (CC 2.1.178)
- **agent-development**: Documented Workflow tool `effort` option for agent() spawns — overrides reasoning effort level (`'low'` | `'medium'` | `'high'` | `'xhigh'` | `'max'`) (CC 2.1.178)
- **plugin-structure**: Documented nested `.claude/` directory precedence — closest directory to working location takes precedence for agents, workflows, output styles, and skills (CC 2.1.178)

### Removed

- **agent-development**: Noted removal of `TeamDelete` and `TeammateTool` — team coordination now uses different mechanisms (CC 2.1.178)

## [0.22.0] - 2026-06-13

### Added

- **agent-development**: Documented fork `subagent_type: "fork"` explicit requirement — omitting subagent_type now starts a fresh agent instead of inheriting context (CC 2.1.176)
- **agent-development**: Documented sub-agent 5-level nesting capability — sub-agents can now spawn their own sub-agents up to 5 levels deep (CC 2.1.172)
- **skill-development**: Documented skill hot-reload optimization — only changed skills are re-announced instead of the entire listing (CC 2.1.174)

## [0.21.0] - 2026-06-10

### Added

- **command-development**: Documented `/cd` command for relocating sessions without breaking prompt cache (CC 2.1.169)
- **command-development**: Documented `/plugin list` command with filtering capabilities (CC 2.1.163)
- **hook-development**: Documented PostSession hook (27th event) for self-hosted runner cleanup with configurable SIGTERM→SIGKILL window (CC 2.1.169)
- **hook-development**: Documented Stop/SubagentStop hooks `additionalContext` return capability (CC 2.1.163)
- **agent-development**: Documented autonomous operation guidelines — proceed on reversible work, stop only for destructive decisions (CC 2.1.169)
- **agent-development**: Documented worker fork guidance — forked workers should not spawn further subagents (CC 2.1.169)
- **agent-development**: Documented background worktree isolation guidance — enter worktree before code edits (CC 2.1.169)
- **agent-development**: Documented cross-session peer message security — peer messages cannot grant consent or relay denied actions (CC 2.1.166, 2.1.169)
- **agent-development**: Documented Workflow tool 4096 item limit for `parallel()` and `pipeline()` calls (CC 2.1.163)
- **agent-development**: Documented Browser file upload tool with 10 MB combined limit (CC 2.1.163)
- **plugin-structure**: Documented `requiredMinimumVersion` and `requiredMaximumVersion` managed settings (CC 2.1.163)
- **plugin-structure**: Documented `--safe-mode` CLI flag for disabling customizations during troubleshooting (CC 2.1.169)
- **plugin-structure**: Documented Cowork plugin component schemas and authoring guidance (CC 2.1.163)
- **skill-development**: Documented `\$` escape syntax for literal dollar signs before digits in command bodies (CC 2.1.163)
- **skill-development**: Documented `disableBundledSkills` managed setting (CC 2.1.169)
- **mcp-integration**: Documented `CLAUDE_CODE_SESSION_ID` environment variable on `--resume` for session correlation (CC 2.1.163)

### Fixed

- **mcp-integration**: Documented MCP policy enforcement fix on reconnect and cold starts (CC 2.1.169)

## [0.20.1] - 2026-06-04

### Added

- **lsp-integration**: Documented `workspaceSymbol` query parameter requirement — always provide a non-empty query since many language servers return no results for empty queries (CC 2.1.162)
- **hook-development**: Documented NotebookEdit `cell_id` parameter for cell targeting from prior Read output; notebooks must be read before editing; insert mode adds cells after target or at start (CC 2.1.162)

## [0.20.0] - 2026-05-31

### Added

- **plugin-structure**: Documented `claude plugin init <name>` command for scaffolding new plugins with recommended directory structure (CC 2.1.157)
- **plugin-structure**: Documented automatic local skill loading — skills in `.claude/skills/` directories now load without marketplace installation (CC 2.1.157)
- **skill-development**: Documented automatic local skill loading workflow for streamlined development (CC 2.1.157)
- **agent-development**: Documented EnterWorktree mid-session switching — agents can now switch between Claude-managed worktrees using `path` parameter (CC 2.1.157)
- **agent-development**: Documented settings.json `agent` field now honored for dispatched sessions (CC 2.1.157)

## [0.19.0] - 2026-05-28

### Added

- **plugin-structure**: Documented `defaultEnabled: false` manifest option for plugins requiring manual enablement (CC 2.1.154)
- **agent-development**: Documented background session temporary file path guidance (`$CLAUDE_JOB_DIR/tmp`) (CC 2.1.154)
- **agent-development**: Documented AskUserQuestion tightened usage guidance — ask only when blocked (CC 2.1.154)
- **hook-development**: Documented `$TMPDIR` sandbox clarification — same writable directory for sandboxed and unsandboxed commands (CC 2.1.154)
- **marketplace-structure**: Documented directory-aware plugin suggestions in Discover tab (CC 2.1.154)
- **mcp-integration**: Documented `CLAUDE_CODE_SESSION_ID` and `CLAUDECODE=1` environment variables for MCP servers (CC 2.1.154)

## [0.18.0] - 2026-05-29

### Changed

- **Maintainer tooling relocated out of the shipped plugin**: Moved the `update-from-upstream` orchestration and its three verification agents (`changelog-differ`, `update-manifest-verifier`, `update-reviewer`) from `plugins/plugin-dev/` to the repo's `.claude/` directory. These exist only to keep this plugin's docs synced with Claude Code releases; they no longer load into context or clutter the skill/agent menus for users who install the plugin. They remain fully available to local development and the `upstream-sync.yml` CI workflow, which discovers them via the Agent SDK's `project` setting source.

### Removed

- **Shipped plugin no longer bundles the upstream-sync skill and agents** — the plugin now ships 1 skill (`plugin-dev`) and 3 agents (`plugin-validator`, `skill-reviewer`, `agent-creator`).

## [0.17.0] - 2026-05-28

### Added

- **hook-development**: Documented MessageDisplay hook event (26th event) for transforming or hiding assistant message text as displayed (CC 2.1.152)
- **hook-development**: Documented SessionStart hook `reloadSkills` and `sessionTitle` output fields (CC 2.1.152)
- **skill-development**: Documented `disallowed-tools` frontmatter field for removing tools from model's available pool (CC 2.1.152)
- **skill-development**: Documented `/reload-skills` command for hot-reloading skills during development (CC 2.1.152)
- **command-development**: Documented `disallowed-tools` frontmatter field for commands (CC 2.1.152)
- **marketplace-structure**: Documented `skipLfs` option for GitHub/git URL sources to skip Git LFS downloads (CC 2.1.153)
- **agent-development**: Documented MCP policy enforcement fix for subagent frontmatter MCP servers (CC 2.1.153)
- **agent-development**: Documented `--strict-mcp-config` behavior change for explicitly-passed agent definitions (CC 2.1.153)
- **agent-development**: Documented Agent tool autocomplete for native slash commands and bundled skills (CC 2.1.153)
- **agent-development**: Documented multiple `Agent(...)` types fix in tools frontmatter (CC 2.1.147)

## [0.16.1] - 2026-05-19

### Changed

- **claude-code-compatibility**: Audited CC 2.1.144 — bug fixes only, no plugin-system changes requiring documentation updates

## [0.16.0] - 2026-05-16

### Added

- **agent-development**: Documented SendUserFile tool for surfacing generated deliverable files with captions (CC 2.1.142)
- **agent-development**: Documented Agent tool simplified usage notes covering delegation, fork behavior, resumption, worktree isolation, background execution, parallel launches, and context restrictions (CC 2.1.140)
- **agent-development**: Documented Self-Modification protected paths for security monitor (CC 2.1.140)
- **agent-development**: Documented `worktree.bgIsolation: "none"` setting for background sessions to edit working copy directly (CC 2.1.143)
- **hook-development**: Documented `args` field for exec-form command spawning without shell interpolation (CC 2.1.139)
- **hook-development**: Documented `continueOnBlock` option for PostToolUse hooks to feed rejection back to Claude (CC 2.1.139)
- **hook-development**: Documented `terminalSequence` output field for desktop notifications, window titles, and bells (CC 2.1.141)
- **hook-development**: Documented Stop hook `impossible` response shape for conditions that can never be satisfied (CC 2.1.143)
- **hook-development**: Documented Stop hook 8-block cap to prevent infinite loops with `CLAUDE_CODE_STOP_HOOK_BLOCK_CAP` override (CC 2.1.143)

## [0.15.0] - 2026-05-10

### Added

- **hook-development**: Documented `effort.level` hook input field and `$CLAUDE_EFFORT` environment variable for effort-aware hooks (CC 2.1.133)
- **hook-development**: Documented `worktree.baseRef` setting (`fresh` | `head`) for WorktreeCreate events (CC 2.1.133)
- **agent-development**: Documented `worktree.baseRef` setting for agent-isolation worktrees (CC 2.1.133)
- **agent-development**: Documented subagent skill discovery fix — subagents now correctly discover project, user, and plugin skills (CC 2.1.133)
- **agent-development**: Documented Bash tool guidance to prefer dedicated tools (Read, Grep, Glob) over Bash commands (CC 2.1.133)
- **skill-development**: Documented subagent skill discovery fix (CC 2.1.133)
- **skill-development**: Added "prefer dedicated tools" to best practices (CC 2.1.133)

## [0.14.0] - 2026-05-07

### Added

- **plugin-structure**: Documented `--plugin-url` flag for loading plugin archives from URLs (CC 2.1.129)
- **plugin-structure**: Documented `--plugin-dir` now accepts `.zip` archives in addition to directories (CC 2.1.128)
- **plugin-structure**: Documented `experimental` key requirement for `themes` and `monitors` in plugin.json (CC 2.1.129) — **breaking change** for plugins using these features
- **skill-development**: Documented `skillOverrides` setting with `off`, `user-invocable-only`, and `name-only` options (CC 2.1.129)
- **mcp-integration**: Documented `workspace` as reserved MCP server name (CC 2.1.128)
- **hook-development**: Documented `CLAUDE_CODE_SESSION_ID` environment variable for session tracking (CC 2.1.132)
- **agent-development**: Documented `CLAUDE_CODE_LOOP_PERSISTENT` environment variable guidance for autonomous work loops (CC 2.1.129)
- **agent-development**: Documented background job agent built-in instructions replacing previous background-job behavior system prompt (CC 2.1.128)

## [0.13.1] - 2026-05-01

### Added

- **command-development**: Documented `claude project purge [path]` command for deleting all Claude Code project state (CC 2.1.126)
- **command-development**: Documented Windows PowerShell primary shell consideration for cross-platform commands (CC 2.1.126)
- **hook-development**: Documented file modification budget-exceeded system reminder for FileChanged context (CC 2.1.124)
- **hook-development**: Documented Windows PowerShell primary shell consideration for cross-platform hooks (CC 2.1.126)
- **skill-development**: Documented deferred tools (WebSearch, WebFetch) fix for `context: fork` skills now available on first turn (CC 2.1.126)
- **Loader-binding caveat for `${CLAUDE_PLUGIN_ROOT}` in frontmatter hooks.** Documented the observed runtime behavior: `${CLAUDE_PLUGIN_ROOT}` resolves only when an agent or skill file is loaded through plugin discovery; agents loaded via the `--agent` CLI flag from `.claude/agents/` see the variable unbound and the hook fails with "Hook command references CLAUDE_PLUGIN_ROOT but the hook is not associated with a plugin." Workaround is to use `${CLAUDE_PROJECT_DIR}` with a project-relative path. Surface became newly reachable in CC 2.1.116 (main-thread frontmatter hooks via `--agent`).
  - Caveat added to `references/hook-development/overview.md` (Scoped Hooks section + Environment Variables + Critical Gotchas), `references/hook-development/references/advanced.md`, `references/agent-development/overview.md` (hooks field), and `references/agent-development/references/advanced-agent-fields.md`
  - Cross-references upstream issues [#24529](https://github.com/anthropics/claude-code/issues/24529), [#27145](https://github.com/anthropics/claude-code/issues/27145), [#50357](https://github.com/anthropics/claude-code/issues/50357)

## [0.13.0] - 2026-04-28

### Added

- **mcp-integration**: Documented `alwaysLoad` configuration option to bypass lazy loading and tool-search deferral (CC 2.1.121)
- **mcp-integration**: Documented MCP server auto-retry (up to 3 times) for transient startup errors (CC 2.1.121)
- **plugin-structure**: Documented `claude plugin prune` command for removing orphaned auto-installed dependencies (CC 2.1.121)
- **hook-development**: Documented PostToolUse `updatedToolOutput` field for replacing output from ANY tool, not just MCP tools (CC 2.1.121)
- **plugin-structure**: Documented `CLAUDE_CODE_FORK_SUBAGENT=1` environment variable for enabling subagent forking in headless/CI sessions (CC 2.1.121)

## [0.12.0] - 2026-04-25

### Added

- **hook-development**: Documented `type: "mcp_tool"` hook type for direct MCP tool invocation without spawning an agent (CC 2.1.118)
- **hook-development**: Documented `duration_ms` field in PostToolUse and PostToolUseFailure hook inputs for performance monitoring (CC 2.1.119)
- **agent-development**: Documented print mode (`-p`/`--print`) frontmatter enforcement for `tools:` and `disallowedTools:` (CC 2.1.119)
- **agent-development**: Documented `--agent <name>` CLI flag now honors agent's frontmatter `permissionMode` (CC 2.1.119)
- **skill-development**: Documented "Previously invoked skills" compaction reminder that replaces old "Invoked skills" reminder with explicit context-only framing (CC 2.1.119)
- **plugin-structure**: Documented version constraint auto-update - dependent plugins now auto-update to highest satisfying git tag (CC 2.1.119)

### Changed

- **agent-development**: Removed Config tool from common tool sets (removed in CC 2.1.118) - use `/config` command instead

## [0.11.2] - 2026-04-22

### Added

- **agent-development**: Documented agent frontmatter `mcpServers` loading for main-thread sessions with `--agent` (CC 2.1.117)
- **agent-development**: Documented agent frontmatter `hooks` firing when running as main session agent via `--agent` (CC 2.1.116)
- **agent-development**: Documented background job behavior guidance - narrate progress, restate results in text, signal completion status (CC 2.1.117)
- **agent-development**: Documented SendMessageTool expanded `attachments` format - file path strings or attachment objects (CC 2.1.116)
- **plugin-structure**: Documented `plugin install` dependency handling and marketplace blocking enforcement (CC 2.1.117)
- **plugin-structure**: Documented `/reload-plugins` and auto-update now install missing plugin dependencies (CC 2.1.116)
- **marketplace-structure**: Documented marketplace blocking enforcement at install time (CC 2.1.117)

## [0.11.1] - 2026-04-19

### Added

- **skill-development**: Documented `/skills` menu token count sorting feature (CC 2.1.111)
- **command-development**: Documented Skill tool strict invocation rules - Claude only invokes skills from available-skills list (CC 2.1.111)
- **command-development**: Documented Bash cd+git guidance to avoid permission prompts (CC 2.1.113)
- **agent-development**: Documented memory synthesis retrieval-only directive for memory-enabled agents (CC 2.1.111)

## [0.11.0] - 2026-04-16

### Changed

- **BREAKING: Consolidated 9 teaching skills + plugin-dev-guide into single `plugin-dev` skill** with routing index and progressive disclosure. Eval showed 57.9% vs 47.4% trigger rate (strict superset, zero false positives). The consolidated skill uses a topic index table that routes to `references/<topic>/overview.md` files preserving the same content.
- **Removed `plugin-dev-guide` agent** — replaced by the routing index in the consolidated skill
- **Removed `start`, `create-plugin`, `create-marketplace` commands** — interactive scaffolding replaced by direct prompting with the consolidated skill and agents
- **Updated agent frontmatter**: `plugin-validator`, `agent-creator`, `skill-reviewer` now reference `skills: plugin-dev` instead of individual skill names
- `update-from-upstream` remains a separate skill (workflow, not reference)

### Migration

- If you referenced individual skills by name (e.g., `hook-development`, `skill-development`), use `plugin-dev` instead. The content is identical, reorganized under `references/<topic>/`.

## [0.10.3] - 2026-04-16

### Changed

- **BREAKING: Allowed-tools syntax change** - Updated all documentation to use space-separated format (`Bash(git *)`) instead of colon-separated format (`Bash(git:*)`) per Claude Code 2.1.108
- **command-development**: Updated allowed-tools examples across SKILL.md, references, and examples
- **plugin-structure**: Updated allowed-tools examples in github-actions.md and headless-ci-mode.md
- **/create-plugin, /create-marketplace**: Updated allowed-tools frontmatter
- **docs**: Updated allowed-tools examples in workflow-security.md and CONTRIBUTING.md

### Note

- CI workflow files (`.github/workflows/claude.yml`, `.github/workflows/component-validation.yml`) still use old colon-separated syntax. Update these manually if the repository has `workflows` write permission configured.

### Added

- **hook-development**: Documented PreCompact hook blocking capability with exit code 2 or `{"decision":"block"}` (CC 2.1.105)
- **plugin-structure**: Documented `monitors` manifest key for background monitoring scripts with "silence is not success" guidance (CC 2.1.105)

## [0.10.2] - 2026-04-10

### Added

- **agent-development**: Documented Monitor tool for streaming background events as chat notifications (CC 2.1.98)
- **agent-development**: Documented that agent threads always require absolute file paths unconditionally (CC 2.1.97)
- **skill-development**: Documented that plugin skills use frontmatter `name` for invocation instead of directory basename (CC 2.1.94)

### Changed

- **claude-code-compatibility**: Updated to CC 2.1.98 with notes on plugin skill hooks and CLAUDE_PLUGIN_ROOT fixes (CC 2.1.94)

## [0.10.1] - 2026-04-07

### Fixed

- **plugin-dev-guide agent**: Fixed YAML frontmatter parse error — added missing block scalar indicator (`|`) on description field

## [0.10.0] - 2026-04-04

### Added

- **hook-development**: Documented PreToolUse `defer` permission decision for pausing tool execution in headless sessions (CC 2.1.89)
- **mcp-integration**: Documented `_meta["anthropic/maxResultSizeChars"]` annotation for large MCP tool results up to 500K characters (CC 2.1.91)
- **skill-development**: Documented `disableSkillShellExecution` setting that organizations can use to disable inline shell execution (CC 2.1.91)
- **command-development**: Documented `disableSkillShellExecution` setting for command shell execution (CC 2.1.91)
- **plugin-structure**: Documented plugin `bin/` directory for shipping executables that can be invoked as bare commands (CC 2.1.91)

## [0.9.0] - 2026-03-31

### Added

- **hook-development**: Documented PermissionDenied hook event (25th event) for handling auto mode classifier denials with retry capability (CC 2.1.88)
- **hook-development**: Documented `file_path` absolute path behavior for Write/Edit/Read tools in PreToolUse/PostToolUse hooks (CC 2.1.88)
- **hook-development**: Documented `if` field fix for compound commands and env var prefixes (CC 2.1.88)
- **hook-development**: Documented partial compaction capability with structured summary format (CC 2.1.88)
- **agent-development**: Documented Config tool for getting/setting Claude Code settings (CC 2.1.88)

### Changed

- **hook-development**: Updated event count from 24 to 25 across skill and reference documentation

## [0.8.0] - 2026-03-29

### Added

- **hook-development**: Documented conditional `if` field for hooks using permission rule syntax (CC 2.1.85)
- **hook-development**: Documented `AskUserQuestion` satisfaction via PreToolUse `updatedInput` (CC 2.1.85)
- **skill-development**: Documented 250-character description cap in `/skills` menu (CC 2.1.86)
- **skill-development**: Documented alphabetical sorting in `/skills` menu (CC 2.1.86)
- **plugin-structure**: Documented organization plugin blocking via managed settings (CC 2.1.85)
- **plugin-structure**: Documented resolved "Permission denied" bug for marketplace scripts (CC 2.1.86)
- **mcp-integration**: Documented `CLAUDE_CODE_MCP_SERVER_NAME` and `CLAUDE_CODE_MCP_SERVER_URL` env vars for headersHelper (CC 2.1.85)
- **agent-development**: Documented upstream prompt change from "nothing more, nothing less" to "Complete the task fully" (CC 2.1.86)
- **agent-development**: Documented `name` field guidance for spawned agents/forks (CC 2.1.85)
- **agent-development**: Documented "Production Reads" blocked category in permission modes (CC 2.1.85)
- **marketplace-structure**: Documented organization plugin blocking (CC 2.1.85)

### Fixed

- **skill-development**: Noted resolved `paths:` frontmatter bug where tools failed on files outside project root (CC 2.1.86)
- **event-schemas**: Updated event count from 22 to 24

## [0.7.0] - 2026-03-29

### Added

- **update-from-upstream skill**: Four-stage pipeline for syncing plugin-dev documentation with Claude Code upstream releases, using source triangulation and independent verification agents
- **changelog-differ agent**: Stage 1 agent that fetches CC changelog, reads system-prompts repo, and dispatches claude-code-guide for three-source triangulation
- **update-manifest-verifier agent**: Stage 2 agent that independently re-fetches sources and validates the change manifest before edits are applied
- **update-reviewer agent**: Stage 4 agent that verifies completeness, accuracy, lint, version sync, regressions, and style of applied updates
- **claude-code-compatibility.md**: Version tracking file with audit log table recording which CC version plugin-dev is built against

## [0.6.1] - 2026-03-28

### Fixed

- **agent-development**: `skills` field documented as YAML array; corrected to comma-separated string matching actual Claude Code runtime behavior
- **skill-development**: Same YAML array fix for `skills` field in `context: fork` example

## [0.6.0] - 2026-03-27

### Added

- **plugin-dev-guide agent**: Haiku-powered triage agent that matches plugin development questions to the right specialized skill, keeping the main context window clean

### Changed

- **plugin-dev-guide skill**: Converted from in-context routing table to thin dispatch shim that spawns the triage agent and follows its recommendation

## [0.5.0] - 2026-03-27

### Added

- **agent-development**: `initialPrompt` frontmatter field for auto-submitting a first turn when agent runs as main session agent
- **hook-development**: `CwdChanged` event for reactive environment management on directory changes (supports `CLAUDE_ENV_FILE` and `watchPaths`)
- **hook-development**: `FileChanged` event for watching file changes with basename matcher support
- **plugin-structure**: `userConfig` manifest field for plugin-configurable values prompted at enable time, with keychain storage for sensitive values
- **skill-development**: `paths` frontmatter field accepting YAML list of globs for file-scoped skill activation
- **mcp-integration**: MCP description limits section documenting the 2KB cap on tool descriptions and server instructions

### Changed

- **hook-development**: Updated event count from 22 to 24 across skill, quick reference table, and hook type support matrix
- **hook-development**: `WorktreeCreate` now documents HTTP hook support with `hookSpecificOutput.worktreePath` response format

## [0.4.1] - 2026-03-24

### Documentation

- **Audit skills against official Claude Code docs** - Incorporated upstream documentation audit covering all 10 skills with new sections for agent teams, execution modes, MCP scope system, CLI commands, plugin validation, enterprise features, visibility budgets, and context management
- **Add 10 new reference files** - Advanced agent fields, permission modes/rules, hook input schemas, memory/rules system, headless CI mode, GitHub Actions integration, output styles, advanced topics, advanced frontmatter, commands-vs-skills
- **Expand existing references** - Hook advanced patterns, marketplace distribution/schema, MCP authentication/tool-usage, manifest reference, command skill-tool
- **Fix prompt hook support claim** - Corrected false claim that prompt hooks only support 4 events (actually supports 19)
- **Fix SessionEnd Quick Reference** - Added missing "resume" matcher
- **Update project docs** - Lint command updates (markdownlint-cli2), component-patterns agent fields, SECURITY supported versions

## [0.4.0] - 2026-03-20

### Added

- **Plugin-dev-guide meta-skill** - Navigation skill that routes users to the correct specialized skill
- **All 22 hook event documentation** - Comprehensive schemas, examples, and gotchas for every Claude Code hook event
- **Hook example scripts** - Working examples for StopFailure, TaskCompleted, TeammateIdle, WorktreeCreate/Remove, ConfigChange, Elicitation, and observability logging

### Changed

- **Fork ownership** - Updated plugin and marketplace ownership to kylesnowschwartz
- **Synced plugin structure** - Aligned with official Claude Code plugin conventions

## [0.3.2] - 2026-01-24

### Fixed

- **Restore MCP tool naming patterns** - Fixed `mcp__plugin_*__*` patterns in mcp-integration docs that prettier corrupted to `mcp**plugin_*__*`; added .prettierignore to prevent recurrence

### Documentation

- **Expand LSP integration skill** - Aligned with official Claude Code docs for comprehensive LSP server guidance
- **Optimize agent-development skill** - Trimmed SKILL.md to target word count for faster loading
- **Align tools/allowed-tools format** - Updated documentation to match official Claude Code docs terminology
- **Update CI/CD workflow documentation** - Fixed workflow list in docs/ci-cd.md (added yaml-lint.yml, removed non-existent weekly-maintenance.yml)

## [0.3.1] - 2026-01-24

### Fixed

- **Replace `!` with `[BANG]` in skill-development** - Fixed regression from #192 where dynamic context injection examples used literal `!` backtick patterns, causing shell execution errors during skill loading

### Documentation

- **Update skill counts for LSP integration** - Updated CONTRIBUTING.md and README.md to reflect 9 skills (was 8)
- **Add LSP Integration to README skills table** - Added missing entry for LSP skill triggers
- **Add 0.3.x to SECURITY.md** - Added current version to supported versions table

## [0.3.0] - 2026-01-24

### Changed

- **Sync documentation with official Claude Code docs** - Updated all skill documentation to align with latest Claude Code features and terminology (#192)
- **Replace deprecated TodoWrite with Task tools** - Updated documentation to use current TaskCreate, TaskUpdate, TaskGet, TaskList tools (#190)
- **Update documentation for Skill tool consolidation** - Reflect Claude Code's unified Skill tool approach (#186)
- **Optimize CLAUDE.md with progressive disclosure** - Restructured for faster onboarding

### Fixed

- **Use dynamic GitHub release badge** - Badge now updates automatically from GitHub releases (#054a89b)

### Security

- **Remove untrusted checkout in ci-failure-analysis** - Hardened workflow against potential code injection (#0d5a428)

### CI/CD

- **Improve workflow consistency and add YAML linting** - Enhanced CI reliability with yamllint integration
- **Improve links and markdownlint workflows** - Better error reporting and performance
- **Improve greet workflow** - Enhanced new contributor welcome experience
- **Improve CI workflows with Node.js setup** - Consistent tooling across workflows
- **Eliminate workflow dependencies and optimize CI** - Faster parallel execution
- **Clean up validate-workflows configuration** - Simplified workflow validation
- **Remove dependabot auto-merge workflow** - Simplified dependency management
- **Improve label system and dependabot config** - Better issue/PR organization
- **Improve GitHub templates** - Enhanced issue and PR template UX

### Dependencies

- Bump anthropics/claude-code-action to v1.0.34
- Bump actions/checkout to v6.0.2 (#183)
- Bump actions/cache to v5.0.2 (#189)
- Bump yamllint to 1.38.0

### Maintenance

- Ignore .mcp.json (user-specific MCP config)
- Update release procedure for dynamic version badge

## [0.2.1] - 2025-12-13

### Security

- **Harden validation scripts against bypass attacks** - Improved input validation and escaping in hook validation scripts (#164)
- **Prevent command injection in test-hook.sh** - Fixed potential command injection vulnerability (#148)
- **Use jq for safe JSON output** - Replaced echo with jq for proper JSON escaping in example hooks (#149)
- **Document security scope and trust model** - Added comprehensive security documentation for workflow commands (#165)

### Fixed

- **Workflow reliability improvements** - Enhanced workflow security, reliability, and documentation
- **Remove deprecated mode parameter** - Fixed claude-pr-review workflow by removing deprecated mode parameter (#171)
- **Shellcheck SC1087 errors** - Resolved array expansion errors in validate-hook-schema.sh (#168)
- **Replace unofficial `cc` alias** - Updated to use official `claude` CLI command
- **Issue and PR template improvements** - Fixed UX issues, restored spacing, removed unsupported fields
- **Labels configuration** - Corrected labels.yml and LABELS.md issues
- **Dependabot configuration** - Improved grouping and accountability settings
- **Suppress grep stderr** - Fixed noisy output in test-agent-trigger.sh (#150)

### Changed

- **Use ERE instead of BRE** - Refactored grep patterns to use Extended Regular Expressions for clarity (#159)

### Documentation

- **Comprehensive documentation improvements** - Major updates across README, CLAUDE.md, and skill documentation
- **Discussion templates** - Improved UX with plugin-specific fields
- **Prerequisites section** - Added utility script dependency documentation (#157)
- **Shellcheck guidance** - Added linting instructions to CONTRIBUTING.md (#160)
- **Secure mktemp pattern** - Documented secure temporary file handling (#158)
- **[BANG] workaround** - Documented security workaround for Claude Code #12781 (#156)

### Dependencies

- Bump anthropics/claude-code-action (#170)
- Bump EndBug/label-sync (#169)
- Update GitHub Actions to latest versions
- Remove deprecated sync-labels.sh script

## [0.2.0] - 2025-12-12

### Added

- **`/plugin-dev:start` command** - New primary entry point that guides users to choose between creating a plugin or marketplace (#145)
  - Uses `disable-model-invocation: true` to route cleanly to specialized workflows
  - Recommends plugin creation for most users

### Fixed

- Enable router invocation of workflow commands - workflow commands can now be invoked by other commands (#145)
- Replace `!` with `[BANG]` placeholder in skill documentation to prevent shell interpretation issues (#142)

### Documentation

- Fix component counts and update documentation accuracy across README, CONTRIBUTING, CLAUDE.md, and marketplace.json

## [0.1.0] - 2025-12-11

### Added

- **Initial release** of Plugin Development Toolkit for Claude Code

#### Core Plugin Features

- **8 specialized skills** with progressive disclosure architecture:
  - `hook-development` - Event-driven automation with prompt-based hooks
  - `mcp-integration` - Model Context Protocol server configuration
  - `plugin-structure` - Directory layout and manifest configuration
  - `plugin-settings` - Configuration via .claude/plugin-name.local.md files
  - `command-development` - Slash commands with frontmatter
  - `agent-development` - Autonomous agents with AI-assisted generation
  - `skill-development` - Creating skills with progressive disclosure
  - `marketplace-structure` - Plugin marketplace creation and distribution

- **3 validation agents** for automated quality assurance:
  - `plugin-validator` - Validates entire plugin structure and marketplace.json
  - `skill-reviewer` - Reviews skill quality, triggering reliability, and best practices
  - `agent-creator` - Generates new agents from natural language descriptions

- **2 guided workflow commands**:
  - `/plugin-dev:create-plugin` - 8-phase guided workflow for plugin creation
  - `/plugin-dev:create-marketplace` - 8-phase guided workflow for marketplace creation

#### Utility Scripts

- **Agent development scripts**:
  - `create-agent-skeleton.sh` - Create new agent skeleton files
  - `validate-agent.sh` - Validate agent frontmatter and structure
  - `test-agent-trigger.sh` - Test agent trigger phrase matching

- **Command development scripts**:
  - `validate-command.sh` - Validate command structure
  - `check-frontmatter.sh` - Check frontmatter field validity

- **Hook development scripts**:
  - `validate-hook-schema.sh` - Validate hooks.json schema
  - `test-hook.sh` - Test hooks with sample input
  - `hook-linter.sh` - Lint hook shell scripts

- **Plugin settings scripts**:
  - `validate-settings.sh` - Validate settings file structure
  - `parse-frontmatter.sh` - Parse YAML frontmatter from settings

#### CI/CD Workflows

- **PR validation workflows** (6 workflows):
  - `markdownlint.yml` - Markdown style enforcement
  - `links.yml` - Link validation with lychee
  - `component-validation.yml` - Plugin component validation
  - `version-check.yml` - Version consistency across manifests
  - `validate-workflows.yml` - GitHub Actions workflow validation
  - `claude-pr-review.yml` - AI-powered code review

- **Automation workflows** (8 workflows):
  - `claude.yml` - Main Claude Code workflow
  - `stale.yml` - Stale issue/PR management
  - `semantic-labeler.yml` - Automatic PR/issue labeling
  - `ci-failure-analysis.yml` - CI failure analysis
  - `weekly-maintenance.yml` - Scheduled maintenance tasks
  - `dependabot-auto-merge.yml` - Dependabot PR auto-merge
  - `sync-labels.yml` - Repository label synchronization
  - `greet.yml` - New contributor welcome messages

#### Documentation

- **User documentation**:
  - `README.md` - Comprehensive user guide with installation, usage examples, and best practices
  - `CONTRIBUTING.md` - Contributor guidelines and development setup
  - `SECURITY.md` - Security policy and vulnerability reporting
  - `CODE_OF_CONDUCT.md` - Community standards and expectations

- **Developer documentation**:
  - `CLAUDE.md` - Architecture, patterns, and development guide
  - Skill-specific references and examples in each skill directory

#### Repository Infrastructure

- **Issue templates** (4 types):
  - Bug report with reproduction steps
  - Feature request with use cases
  - Documentation improvements
  - Questions and discussions

- **Pull request template** with component-specific checklists

- **Label system** with categories:
  - Component labels (agent, command, skill, hook, docs)
  - Priority labels (critical, high, medium, low)
  - Status labels (blocked, in-progress, needs-review)
  - Effort labels (small, medium, large)

- **Dependabot** configured for GitHub Actions updates

#### Attribution

- Based on original plugin by Daisy Hollman at Anthropic
- Expanded with enhanced skills, additional utilities, and CI/CD infrastructure

[Unreleased]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.52.0...HEAD
[0.52.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.51.1...v0.52.0
[0.51.1]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.51.0...v0.51.1
[0.51.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.50.1...v0.51.0
[0.50.1]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.50.0...v0.50.1
[0.50.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.49.0...v0.50.0
[0.49.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.48.0...v0.49.0
[0.48.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.47.0...v0.48.0
[0.47.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.46.0...v0.47.0
[0.46.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.45.0...v0.46.0
[0.45.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.44.1...v0.45.0
[0.44.1]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.44.0...v0.44.1
[0.44.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.43.1...v0.44.0
[0.43.1]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.43.0...v0.43.1
[0.43.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.42.0...v0.43.0
[0.42.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.41.0...v0.42.0
[0.41.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.40.0...v0.41.0
[0.40.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.39.0...v0.40.0
[0.39.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.38.0...v0.39.0
[0.38.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.37.0...v0.38.0
[0.37.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.36.0...v0.37.0
[0.36.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.35.0...v0.36.0
[0.35.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.34.0...v0.35.0
[0.34.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.33.0...v0.34.0
[0.33.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.32.0...v0.33.0
[0.32.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.31.0...v0.32.0
[0.31.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.30.1...v0.31.0
[0.30.1]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.30.0...v0.30.1
[0.30.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.29.0...v0.30.0
[0.29.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.28.0...v0.29.0
[0.28.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.27.0...v0.28.0
[0.27.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.26.0...v0.27.0
[0.26.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.25.0...v0.26.0
[0.25.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.24.0...v0.25.0
[0.24.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.23.0...v0.24.0
[0.23.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.22.0...v0.23.0
[0.22.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.21.0...v0.22.0
[0.21.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.20.1...v0.21.0
[0.20.1]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.20.0...v0.20.1
[0.20.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.19.0...v0.20.0
[0.19.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.18.0...v0.19.0
[0.18.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.17.0...v0.18.0
[0.17.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.16.1...v0.17.0
[0.16.1]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.16.0...v0.16.1
[0.16.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.15.0...v0.16.0
[0.15.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.14.0...v0.15.0
[0.14.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.13.1...v0.14.0
[0.13.1]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.13.0...v0.13.1
[0.13.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.12.0...v0.13.0
[0.12.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.11.2...v0.12.0
[0.11.2]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.11.1...v0.11.2
[0.11.1]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.11.0...v0.11.1
[0.11.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.10.3...v0.11.0
[0.10.3]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.10.2...v0.10.3
[0.10.2]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.10.1...v0.10.2
[0.10.1]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.10.0...v0.10.1
[0.10.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.9.0...v0.10.0
[0.9.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.8.0...v0.9.0
[0.8.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.7.0...v0.8.0
[0.7.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.6.1...v0.7.0
[0.6.1]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.6.0...v0.6.1
[0.6.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.5.0...v0.6.0
[0.5.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.4.1...v0.5.0
[0.4.1]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.4.0...v0.4.1
[0.4.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.3.2...v0.4.0
[0.3.2]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.3.1...v0.3.2
[0.3.1]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.3.0...v0.3.1
[0.3.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.2.1...v0.3.0
[0.2.1]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.2.0...v0.2.1
[0.2.0]: https://github.com/kylesnowschwartz/plugin-dev/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/kylesnowschwartz/plugin-dev/releases/tag/v0.1.0
