# Skill Loading, Precedence, and Runtime Behavior

This reference covers how Claude Code discovers, loads, prioritizes, and runs skills — plus settings that control skill availability, dynamic-content injection, and behavior across compaction. It complements the authoring guidance in `skill-creation-workflow.md` and the frontmatter fields in `advanced-frontmatter.md`.

## Invoke Skill Tool (CC 2.1.196)

Claude Code includes a built-in "Invoke skill" tool that loads packaged skills by exact name or explicit user request. Key behaviors:

- **Scoped skill-name resolution** — When both scoped (`apps/web:deploy`) and unscoped (`deploy`) variants exist, the tool resolves based on files being worked on
- **Optional args** — Skills can receive arguments passed through the tool invocation
- **No re-invocation of loaded skills** — The tool does not re-invoke a skill already loaded in the current turn

This tool is how Claude programmatically loads skills — plugin developers don't need to call it directly, but understanding its behavior helps when designing skills that may be invoked automatically vs. manually.

## Model Invocation vs. Explicit Invocation

Model invocation is the **default**. Claude Code builds a model-facing skill listing from the `name` and `description` of every discovered skill that allows model invocation, and Claude calls the Skill tool when a task matches one. Users can also invoke a skill explicitly by typing `/skillname`. Both paths are live at once.

- **Auto-discovery is the default path** — A skill with a well-written `description` is invoked by Claude without the user typing anything
- **Explicit invocation always works** — `/skillname` loads the skill regardless of what Claude infers
- **Opt out per skill** — Set `disable-model-invocation: true` in frontmatter to make a skill user-invocable only. The skill is left out of the model-facing listing and the Skill tool refuses it, so it runs only when the user types `/skillname`. The opt-out exists precisely because model invocation is the default
- **CC 2.1.215 narrowed auto-execution, not auto-invocation** — Some built-in skills stopped firing on weak signals. That tightened the matching bar; it did not remove the Skill tool or the model-facing listing

**Implications for plugin developers:**

- Write trigger phrases into the description — that text is what auto-discovery matches against
- Document explicit invocation in your README as a fallback, not as the only path
- Reach for `disable-model-invocation: true` only when autonomous invocation would be harmful (destructive operations, actions needing deliberate user intent)

## Invoke Skill Background Guidance (CC 2.1.218)

When skills are invoked for background execution, Claude Code provides specific guidance for handling asynchronous skill results:

- **Initial return is agent name only** — Background skill invocation initially returns just the agent name, not results
- **Results delivered later** — Full results arrive through task notifications when background execution completes
- **Don't wait or re-invoke** — Do not block waiting for background skill results or invoke the same skill again while pending
- **Acknowledge and continue** — Briefly acknowledge the skill launch and continue with other work

**Implications for plugin developers:**

- Skills that may run in background should be designed for asynchronous result delivery
- Document expected latency for skills that perform long-running operations
- Consider providing progress notifications via SendMessageTool "main" for long-running background skills
- Since CC 2.1.337, Desktop, cloud, and Remote Control sessions (not third-party providers) let the user move a running skill to the background with "Run in background". A forked skill that must stay in the conversation sets `background: false` (`advanced-frontmatter.md`, background)

## Slash-Skill Stacking (CC 2.1.199)

Users can load multiple skills simultaneously using stacked slash-skill invocations:

```text
/skill-a /skill-b /skill-c do the task
```

**Behavior:**

- Up to **5 skills** can be loaded in a single invocation
- All leading skills are loaded (not just the first one)
- Skills load in order and their contexts are combined
- The remaining text after the skill names becomes the task prompt

**Implications for plugin developers:**

- Design skills to compose well with others — avoid conflicting instructions
- Skills may be loaded alongside built-in or other plugin skills
- Keep skill contexts focused to avoid context pollution when stacked
- Test skills in combination with common complementary skills

## Skill Precedence (Name Shadowing)

Skills follow precedence: Enterprise > Personal (`~/.claude/skills/`) > Project (`.claude/skills/`) > Plugin skills. Higher-priority skills with the same name shadow lower-priority ones. Use distinctive, namespaced names for plugin skills to avoid collisions.

**`--add-dir` skills are prefixed on a clash (CC 2.1.309).** A skill in a directory added with `--add-dir` whose name is already held by an enterprise, personal, or project skill, or by a skill in a directory added earlier, is offered as `/<folder>:<name>`, where `<folder>` is the added directory's folder name. Before CC 2.1.309 such a skill was unreachable.

**Two skill folders with the same name in one plugin (CC 2.1.333).** When two of a plugin's skill folders resolve to the same skill name, the same one now wins in every session, and `/plugin` shows a warning that names both folders. Before CC 2.1.333 the plugin skill name could run a different skill from one session to the next. Give every skill folder in a plugin a distinct name rather than relying on which one wins.

This ordering governs **name collisions only**. It is not the same as the rule that decides which descriptions are dropped when the skill listing overflows its visibility budget (1% of the model's context window): there, descriptions of the skills invoked least are dropped first. See the Visibility Budget section in `../overview.md`.

**Qualified names in errors (CC 2.1.269):** When a bare skill name matches exactly one plugin skill, the Skill tool's "Unknown skill" error names the skill in its full `plugin-name:skill-name` form. A user who typed the bare name gets told what to type instead, which makes a shadowed plugin skill much easier to diagnose.

**Reserved namespace: `anthropic-skills` (CC 2.1.269, reserved 2.1.282).** Skills synced from claude.ai into cloud sessions are named `anthropic-skills:<name>`, matching Claude Desktop. The bare name still resolves when nothing else claims it. Since CC 2.1.282 the namespace is reserved for those synced skills:

- Skill folders, command files, and workflow commands in the `anthropic-skills` namespace no longer load.
- A plugin named `anthropic-skills` still loads, but its skills tie by name with the synced skills. Do not use that plugin name.
- MCP servers configured under the name `anthropic-skills` list no skills or prompts, though their tools still work.
- `Skill(anthropic-skills:*)` allow rules cover only skills synced from claude.ai, not plugins or other skills that merely use the name. Since CC 2.1.283, a `Skill(anthropic-skills:<name>)` deny rule also blocks that skill when Claude Desktop delivers it as a plugin.

CC 2.1.282 reserved `claude-ai` the same way; CC 2.1.283 reverted that. Skills, commands, workflows, and MCP servers named `claude-ai` load normally again, and `Skill(claude-ai:*)` rules are ordinary prefix rules.

**Other reserved names.** Besides the `anthropic-skills` namespace, three further mechanisms keep a skill or command of a given name from loading:

- **`synced`** is reserved as a skill folder name, in any capitalization, in the enterprise, personal, and project skill locations. Claude Code keeps downloaded claude.ai skills in `~/.claude/skills/synced/` (official skills docs). This is separate from the marketplace `synced` source-name rule in `../../marketplace-structure/overview.md`.
- **`ship`, `ship-local`, and `steward`**: where `/ship` is available, a user skill or command with one of these names does not load, because the bundled `/ship` or `/steward` takes precedence. Claude Code shows the notice "A custom `/<name>` isn't loaded, because Claude Code has a built-in command of that name. To use the custom one, rename it, then restart Claude Code." (official skills docs; system prompts 2.1.331).
- **`computer-use` (CC 2.1.332)**: on Macs with computer use turned on, a skill or command named `computer-use` stops loading, and a start-up notice says to rename it. This comes from the changelog; the official skills page does not list it yet.

Give plugin skills and commands distinctive names so none of these rules applies.

**`Skill(skill:<name>)` deny rules match aliases (CC 2.1.283).** A deny rule of the form `Skill(skill:<name>)` now also matches the skill's alias and display name, not only its canonical name. A deny written against any of those names blocks the skill.

**Synced skills can be withdrawn by org policy (CC 2.1.273).** A claude.ai-synced skill used to stay available after an organization turned Skills off. It now moves to `~/.claude/skills/.trash` — recoverable, but gone from the session. The same destination applies when a user sets `syncClaudeAiSkills: false`. A skill that resolved yesterday may therefore be absent today for reasons outside the plugin: do not write a plugin skill or agent that hard-depends on a synced skill being present. Plugin-bundled skills are unaffected, since they install with the plugin rather than syncing. See the `syncClaudeAiSkills` section in `../../plugin-settings/overview.md`.

**Synced-skill fixes (CC 2.1.293, 2.1.296):** an edited description on a claude.ai-synced skill sometimes did not reach the model until a new conversation or `/clear` (fixed in CC 2.1.293). When several sessions shared a config directory, synced skills never finished installing and were downloaded again at every sync (fixed in CC 2.1.296).

## Nested Skill Directories (CC 2.1.178)

Skills can be organized in nested directories within `.claude/skills/`. When working on files in a nested directory, skills from that directory's `.claude/skills/` are loaded automatically.

**With the Bash sandbox on (CC 2.1.319):** skills in `.claude/skills` folders below the starting folder load only if Claude Code starts in that folder or the user runs `/cd` there. Working on files there is not enough. A plugin or project that relies on nested skills should say so for users who run with the sandbox on.

**Not inside `~/.claude/plugins` (CC 2.1.321):** `.claude/skills` folders inside `~/.claude/plugins` no longer load when Claude works on files there. So when Claude reads or edits an installed plugin's files, a `.claude/skills` folder the plugin carries (for example, maintainer tooling committed beside the plugin) is not picked up as nested skills. Ship user-facing skills under the plugin's `skills/` directory, which loads through the plugin, not through nested discovery.

**Not from above a `--plugin-dir` plugin (CC 2.1.325):** `.claude/skills` folders inside a plugin loaded with `--plugin-dir` no longer load from a session started in a folder above the plugin. To test such skills, start Claude Code in the plugin folder itself. Skills under the plugin's `skills/` directory are unaffected.

**Collision handling:** When the same skill name exists in multiple nested directories, the skill displays as `<dir>:<name>` format (e.g., `apps/web:deploy`). This prevents name collisions while maintaining clarity about which skill is which. Skills from `--add-dir` directories get the same `<folder>:<name>` form when their name clashes (CC 2.1.309; see Skill Precedence above).

**Discovery after `cd` (CC 2.1.312):** Per-directory skills and `paths:` skills are found after a Bash `cd` deeper into a git repository. Before CC 2.1.312 they could be missed in that case, so on older versions conditional activation was unreliable once Claude had changed into a subdirectory.

**Example structure:**

```text
project/
├── .claude/skills/         # Project-level skills
│   └── shared-skill/
├── apps/
│   └── web/
│       └── .claude/skills/ # Nested skills for apps/web
│           └── deploy/     # Appears as "apps/web:deploy" if collision
└── packages/
    └── api/
        └── .claude/skills/ # Nested skills for packages/api
            └── deploy/     # Appears as "packages/api:deploy" if collision
```

## Directory-Scoped Skills (CC 2.1.178)

Skills whose names are prefixed with their directory path (e.g., `apps/web:deploy`) enable targeted skill activation. When both a scoped and unscoped variant exist:

1. **Files being worked on determine precedence** — the most specific directory wins
2. **Otherwise, unscoped skill is used** — when no files provide context

**Use cases:**

- Monorepos with different deployment procedures per app
- Package-specific build or test skills
- Directory-specific conventions that shouldn't apply globally

## Automatic Local Skill Loading (CC 2.1.157)

Skills in `.claude/skills/` directories now load automatically without marketplace installation or explicit configuration. Simply place a skill directory with a `SKILL.md` file in your project's `.claude/skills/` or personal `~/.claude/skills/`, and it becomes available immediately.

**Development workflow:**

1. Create skill directory: `mkdir -p .claude/skills/my-skill`
2. Add `SKILL.md` with frontmatter and content
3. Skill is immediately available — no install step required

This streamlines local plugin development and testing. Skills loaded this way follow the standard precedence rules.

## Skills from MCP Servers (CC 2.1.332, Generally Available CC 2.1.353)

MCP servers can provide skills. The changelog announces this as a beta in CC 2.1.332, and the official skills page says it requires Claude Code v2.1.331 or later. Since CC 2.1.353 skills from MCP servers are generally available, no longer beta; the official skills page does not yet say so. An MCP skill shows as `server:skill` in the `/` menu, while other skills keep their names.

**Third-party clouds (CC 2.1.347).** On Bedrock, Vertex, Foundry, and other clouds, MCP skills load only when an admin sets `disableDirectMcpSkills` to `false` in managed settings, and never in `claude -p`. A plugin whose MCP server ships skills should not count on them there; keep load-bearing skills in the plugin's `skills/` directory.

Per the official skills page, MCP skills ignore these frontmatter fields: `allowed-tools`, `disallowed-tools`, `hooks`, `model`, `effort`, `context`, `agent`, `background`, `shell`, `paths`, and `metadata`. Inline `[BANG]` commands do not run in them. A skill that depends on any of those fields, or on load-time shell context, belongs in a plugin's `skills/` directory rather than behind an MCP server.

## Verify Skill Auto-Persistence (CC 2.1.200)

The built-in verify skill now automatically creates and persists project skills. After a cold-start verification succeeds, the working build/launch/drive recipe is saved to `.claude/skills/verify/SKILL.md` at the appropriate scope:

- **Repository root** for single-package projects
- **Touched package/app directory** in monorepos

If a verify skill already exists, new learnings are folded into it rather than duplicated.

**Implications for plugin developers:**

- Be aware that the `verify` skill may be auto-created in user projects
- Plugin-provided verify-related skills should avoid naming conflicts with the built-in `verify` skill
- The auto-persistence pattern demonstrates how skills can evolve based on project learnings

**Run before commits (CC 2.1.286).** When the project or user skills include one named `verify`, Claude's commit guidance tells it to run that skill right before committing, except for docs-only and tests-only commits. A skill named `verify` therefore gets commit-time meaning. A plugin skill meant for this slot should be fast and safe to run on every commit. A plugin that ships an unrelated skill should not name it `verify`.

## Project Skill Shadowing Warning (CC 2.1.200)

**Important:** Creating new project skills can shadow built-in skills with the same name. Claude Code now includes explicit guidance:

- **Only edit existing project skills** — don't create new ones that could shadow built-ins
- **Exception: `verify` skill** — the only skill that should be auto-created (for build/test recipes)
- **Closest-scoped placement** — verify corrections go in the closest-scoped `.claude/skills/verify/SKILL.md`, never duplicated at broader scopes

**Implications for plugin developers:**

- Use distinctive, namespaced names for plugin skills (e.g., `my-plugin-deploy` not just `deploy`)
- Document clearly when skills might interact with built-in skill names
- Design skills to complement rather than conflict with built-in capabilities

## skillOverrides Setting (CC 2.1.129)

Users can override the visibility of individual skills via the `skillOverrides` setting in their settings.json. Each key is a skill name and each value sets that skill's visibility:

```json
{
  "skillOverrides": {
    "legacy-context": "name-only",
    "deploy": "off"
  }
}
```

**Values:**

- `"on"` - Claude sees the skill's name and description (normal listing)
- `"name-only"` - Claude sees the skill's name only, without its description (frees listing budget)
- `"user-invocable-only"` - Hidden from Claude, but still available in the `/` menu for the user to invoke
- `"off"` - Hidden everywhere

A skill with no entry counts as `"on"`.

**Plugin skills are not affected by `skillOverrides`.** Users manage plugin skills through `/plugin` instead.

**Implications for plugin developers:**

- `skillOverrides` applies to personal, project, and bundled skills, not to a plugin's own skills, so it cannot be used to trim or hide a plugin skill
- Users who set other skills to `"name-only"` or `"off"` free listing budget, which can leave more room for plugin skill descriptions
- Point users to `/plugin` (not `skillOverrides`) when they want to enable or disable a plugin's skills

## disableBundledSkills Setting (CC 2.1.169)

The `disableBundledSkills` managed setting hides bundled skills, workflows, and slash commands from the model:

```json
{
  "disableBundledSkills": true
}
```

**When enabled:**

- Built-in Claude Code skills are hidden from the model
- Plugin-provided skills remain available
- User-defined skills remain available

**Implications for plugin developers:**

- This setting gives plugins more control over the skill landscape
- Useful for enterprise environments with custom skill sets
- Plugin skills should be self-contained and not rely on bundled skills

## Dynamic Content in Skills

Skills support dynamic content injection and variable substitution for context-aware behavior.

### String Substitutions

Use variables in skill content that get replaced at runtime:

```markdown
The session ID is: ${CLAUDE_SESSION_ID}
Arguments passed: $ARGUMENTS
```

**Available substitutions:**

- `$ARGUMENTS` - Arguments passed when skill is invoked (e.g., `/skill-name arg1 arg2`)
- `$ARGUMENTS[0]`, `$ARGUMENTS[1]` - Individual positional arguments (0-indexed)
- `$0`, `$1`, `$2` - Shorthand for `$ARGUMENTS[N]`, also 0-indexed: `$0` is the first argument and `$1` the second. Since CC 2.1.347 `$N` is one digit, so `$10` is `$1` followed by `0`; `$0` through `$9` cover ten arguments, and the eleventh is `$ARGUMENTS[10]`. An indexed placeholder with no matching argument stays as literal text. A `$N` written after one or two capital letters, such as `ID$1`, stays as written; use `$ARGUMENTS[1]` there. The change keeps prices such as `$20` from being overwritten by arguments
- `${CLAUDE_SESSION_ID}` - Current session identifier
- `${CLAUDE_PLUGIN_ROOT}` - Plugin directory path

**Literal dollar sign escape (CC 2.1.163):** Use `\$` to output a literal dollar sign before digits without argument substitution:

```markdown
The regex pattern is \$1 for the first capture group.
```

This outputs `$1` literally instead of substituting the second argument.

**Argument-name cap (CC 2.1.301):** Only the first 64 argument names, each up to 64 characters, are filled in. Placeholders for extra or longer names are left unsubstituted. Before CC 2.1.301, a skill or command with very many or very long argument names could stall for seconds when invoked.

### Dynamic Context Injection

Execute commands to inject their output into skill context using backtick syntax:

```markdown
## Current Project Status

The git status is:
[BANG]`git status --short`

Recent commits:
[BANG]`git log --oneline -5`
```

**Syntax:** `` [BANG]`command` ``

**Use cases:**

- Load current project state (git status, package.json)
- Include dynamic configuration
- Fetch environment-specific information

**Security note:** Commands execute in the user's environment. Only use trusted commands.

**Permission handling in auto mode (CC 2.1.271):** A skill's or slash command's inline `[BANG]` commands are no longer routed through the auto-mode safety classifier. They follow **default-mode permission rules**: an allow rule runs them, a deny rule blocks them, and a command no rule decides runs as a reviewed tool call. The `autoMode.classifyAllShell` setting does not change this. Gate inline commands with ordinary `permissions.allow` entries — for example `Bash(git status:*)` — rather than relying on the classifier to judge them.

**Hooks on inline commands (CC 2.1.332):** PreToolUse hooks do not fire for the inline commands a skill runs as it loads. To log or refuse the ones that pass the permission check, use a `PreSkillShellCommand` hook. A refused command does not run, but the skill still loads, so write the skill to read sensibly when an inline command's output is missing. See `../../hook-development/references/event-schemas.md` (PreSkillShellCommand).

**Disable shell execution (CC 2.1.91):** Organizations can disable inline shell execution in skills, custom slash commands, and plugin commands via the `disableSkillShellExecution` setting. When enabled, `[BANG]`command`` blocks are not executed. Design skills to work gracefully when shell execution is unavailable. Since CC 2.1.353 the setting in user settings wins over a project's `.claude/settings.json`, so a committed project file cannot turn shell execution back on; `.claude/settings.local.json` still can.

**Headless runs (CC 2.1.346, CC 2.1.348):** In `claude -p` and piped runs, `[BANG]` shell lines that use piped arguments beyond one plain word are left for Claude to run instead of running as the skill loads (CC 2.1.348); pass arguments you trust in the prompt instead. With text or JSON output, `claude -p` exits with status 1, not 0, when a skill or custom command cannot build its prompt, such as when its shell command fails (CC 2.1.346). CI that invokes a skill should check the exit code.

**Control characters are refused (CC 2.1.290):** a `[BANG]` shell command that contains raw control characters other than tab and newline is refused, with a message that shows where they are. The same release fixed multi-line `[BANG]` shell blocks failing on Windows when the skill file is saved with CRLF line endings.

**Inline git commands in bare-repository worktrees (CC 2.1.323):** a skill's inline `[BANG]` git commands stop in worktrees of a bare repository, and in similar folders, until the user allows them. Auto mode and bypass mode are not affected. A skill that gathers context with `` [BANG]`git status` `` or `` [BANG]`git diff` `` should still read sensibly when that output is missing, and its README can name the allow rule users of bare-repository worktrees need.

## Auto-Discovery

Claude Code automatically discovers skills:

- Scans `skills/` directory
- Finds subdirectories containing `SKILL.md`
- Loads skill metadata (name + description) always
- Loads SKILL.md body when skill triggers
- Loads references/examples when needed

**Folder name and `name` (CC 2.1.290):** when a skill's folder name differs from the `name` in its SKILL.md (for example a non-English folder name), the skill is found when asked for by its `name`, and the skill listing shows both names. Matching the folder name to `name` is still the recommended convention. A `name` longer than 256 characters is ignored (CC 2.1.292).

## No Packaging Needed

Plugin skills are distributed as part of the plugin, not as separate ZIP files. Users get skills when they install the plugin.

## Testing in Plugins

Test skills by installing plugin locally:

```bash
# Test with --plugin-dir
claude --plugin-dir /path/to/plugin

# Ask questions that should trigger the skill
# Verify skill loads correctly
```

## Hot-Reloading Skills During Development (CC 2.1.152, 2.1.174)

Use the `/reload-skills` command to re-scan skill directories without restarting your session. This is useful during skill development when you're iterating on skill content:

1. Edit your SKILL.md or references
2. Run `/reload-skills` in Claude Code
3. Test the updated skill immediately

Changes to skill content, frontmatter, and references are picked up. No need to restart Claude Code.

**Performance optimization (CC 2.1.174):** Skill hot-reload now only re-sends changed skills instead of the entire skill listing. When you modify a single skill, only that skill is re-announced to Claude, reducing token overhead during rapid iteration. This makes the edit-reload-test cycle faster for developers working on individual skills.

**Skill listing after compaction (CC 2.1.299-2.1.304):** Since CC 2.1.304, compaction sends Claude the skill list again by itself, and `/reload-skills` sends only skills that are new or changed. Running `/reload-skills` after compaction is no longer needed. On CC 2.1.299-2.1.303, `/reload-skills` re-sent the full skill list and was the way to get skills listed to Claude again after compaction. Since CC 2.1.301, skills are also listed to the model again after `/rewind`. CC 2.1.304 also stopped resumed and cloud sessions from sending the whole skill list again each time plugins reloaded at startup. When Claude adds an `anthropic-skills:` prefix to a skill name, the Skill tool's "Unknown skill" error now suggests the listed name (CC 2.1.299).

## /skills Menu Display (CC 2.1.86)

Two separate caps apply to a skill description, and they are easy to conflate:

- **Model-facing skill listing** — Each description is truncated at **1,536 characters** (`skillListingMaxDescChars`) in the listing Claude sees. Text past that point is not available for auto-discovery matching
- **`/skills` menu display** — The interactive menu truncates long descriptions for display only

Place the most important trigger phrases early in the description so they survive both cuts.

Skills are listed **alphabetically** and in the `/skills` menu. Name skills with discoverability in mind — a skill named `api-testing` appears near the top, while `zsh-config` appears at the bottom.

**Token Count Sorting (CC 2.1.111):** Press `t` in the `/skills` menu to sort by token count. This helps identify large skills that consume significant context budget. Optimize large skills by moving content to references/ or using progressive disclosure.

## Context Management for Plugins

After auto-compaction, skill descriptions survive (they're re-injected), but skill body content may be lost. Users can re-invoke the skill to reload it. The `PreCompact` hook can preserve critical state before compaction occurs.

When multiple plugins are installed, their skill descriptions share the same budget. Design descriptions to be distinctive and concise.

## Git Behavior Constrained While a Skill Runs (CC 2.1.273)

Two system-prompt changes restrict what the model will do for the duration of a skill:

- **Skill-scoped git push refusal.** While a skill is running, Claude rejects force, delete, mirror, prune, hook-bypassing, push-option, and receive-pack push forms, and will not substitute an evasive rewrite to achieve the same effect.
- **Inline commit and PR messages.** Commit messages and PR bodies must be supplied inline, because file and template flags (`-F`, `--file`, `--template`) are refused while these skills run.

A skill that ships a git workflow inherits these refusals. Write such skills to use plain `git push` and inline `-m` messages rather than the refused forms, or the skill will stall partway through.

> Source: the Claude Code system-prompts repository. These changes do not appear in the upstream `CHANGELOG.md`, so treat them as lower-confidence than changelog-sourced facts.

## Subagent Skill Discovery (CC 2.1.133)

**Resolved:** Subagents now correctly discover project, user, and plugin skills via the Skill tool. Prior to CC 2.1.133, subagents could not invoke skills, which limited their ability to leverage plugin-provided knowledge. Skills used by agents should work correctly on CC 2.1.133 or later.

## Previously Invoked Skills (CC 2.1.119, updated 2.1.239)

After conversation compaction, skills invoked before compaction are restored as context only via a "Previously invoked skills" reminder. This reminder warns not to re-execute setup actions or treat prior inputs as current instructions. The old "Invoked skills" reminder was replaced by this more explicit context-only framing.

**Context broadening (CC 2.1.239):** The post-compaction warning now applies more broadly — request or argument text appearing anywhere in restored skill bodies, including "User Request" sections, is treated as historical context rather than a new live instruction. This prevents Claude from re-executing tasks described in restored skill bodies.

**Implications for skill design:**

- Skills should be idempotent where possible
- Setup actions (file creation, initialization) should check if already done
- Skills should not assume prior context survives compaction unchanged
- Do not embed executable instructions in skill body sections labeled as "User Request" or similar — these are treated as historical after compaction
- Design skills to clearly separate instructional content from contextual examples

## Skill Doctor (`/skill-doctor`) — Generally Available (CC 2.1.261)

The `/skill-doctor` command diagnoses skill issues and identifies unused skills consuming context budget:

**Capabilities:**

- Identifies unused skills and calculates their context cost in tokens
- Diagnoses triggering problems (why a skill wasn't being invoked)
- Analyzes description effectiveness
- Suggests trigger phrase improvements
- Validates frontmatter configuration

**Use cases:**

- Optimizing skill descriptions for better trigger matching
- Reducing context window consumption by identifying bloated or unused skills
- Debugging why a skill isn't triggering as expected
- Auditing plugin skills for efficiency

**History:** `/skill-doctor` was in early access (CC 2.1.233-2.1.235), briefly removed from bundled prompts (CC 2.1.251), and restored as generally available in CC 2.1.261.

## Prompt Audit (`/doctor prompt-audit`) (CC 2.1.283)

`/doctor prompt-audit` (also `/checkup prompt-audit`) audits the CLAUDE.md files, skills, agents, and commands loaded in the current project for prompting patterns written for older models. Since CC 2.1.354 it also checks saved memories and finds writing-style rules, such as "sacrifice grammar", that make Claude's writing worse. Where `/skill-doctor` focuses on triggering and context cost, prompt-audit reviews the instructions themselves.

- **Scope:** only the Claude Code configuration loaded in the project and, since CC 2.1.354, saved memories. It skips settings files and secrets, and treats the audited files as data, not as instructions to follow.
- **Report order:** stale paths, stale commands, and contradicting instruction files lead the report. Thinking keywords that Claude Code documents are kept, not flagged.

Run it over a plugin's skills, agents, and commands before publishing, alongside `claude plugin validate` (structure) and `claude plugin eval` (behavior).

## Plugin Eval (`claude plugin eval`) — Generally Available (CC 2.1.269)

`claude plugin eval` runs a plugin's eval suite against Claude Code and reports scored, reproducible results. It became generally available in CC 2.1.269; no enablement environment variable is needed (the former `CLAUDE_CODE_WALNUT_SPIRE=1` gate is gone).

```bash
claude plugin eval                  # run every case in the eval dir
claude plugin eval init             # scaffold a new case
claude plugin eval --json report.json
```

**Where cases live.** The eval directory defaults to `evals/` at the plugin root. Override it per-run with `--eval-dir <dir>`, or per-plugin with the `experimental.evals` key in `plugin.json`:

```json
{
  "name": "my-plugin",
  "version": "1.0.0",
  "experimental": {
    "evals": "evals"
  }
}
```

`experimental.evals` is a path relative to the plugin root. A list is accepted; its first entry is the case directory. Because it sits under `experimental`, its shape may change without a deprecation cycle.

**Case layout:**

```text
evals/
├── my-case/
│   ├── prompt.md            # the prompt, plus case frontmatter
│   ├── case.yaml            # optional: alternative/extended case definition
│   └── graders/
│       ├── triggered.md     # one grader per file
│       └── output.md
└── mocks/
    └── <server>/<tool>.md   # optional MCP mocks
```

A case needs a prompt — either the `prompt.md` body or `execution.prompt` in `case.yaml`. Useful `prompt.md` frontmatter keys include `runs`, `max_turns`, `timeout_seconds`, `allowed_tools`, `model`, and `append_system_prompt`. `case.yaml` carries a required `schema_version` plus keys such as `scaffold_script`, `history_file`, and `add_dirs`.

**Grader types.** Each file in `graders/` must declare `type:` in its frontmatter, one of:

| Type          | Checks                                         |
| ------------- | ---------------------------------------------- |
| `regex`       | Output matches a pattern                       |
| `tool_used`   | A specific tool was called                     |
| `tool_order`  | Tools were called in a given order             |
| `file_exists` | A file was created at a path                   |
| `llm`         | A model judges the transcript against criteria |
| `baseline`    | Compared against a recorded baseline run       |

Graders also accept `weight` (relative contribution to the score) and `arm` (which run arm the grader applies to).

**MCP mocks.** `--mocks record` (the default) reads stand-ins from `<eval dir>/mocks/`. A plugin MCP server with no mock is **not** started, and its tools are unavailable for that run — add `mocks/<server>/` to cover it. `--mocks off` disables mocking.

**Reports.** Results land in `<eval dir>/results/`. `--json [path]` prints the full machine-readable result; a self-contained HTML report (scores, prompts, grader verdicts) can be written to a path of your choosing.

**Git 2.31 or later (CC 2.1.283).** When git is installed, `claude plugin eval` requires git 2.31 or later. Older git ignores `GIT_CONFIG_COUNT`, so before CC 2.1.283 an eval could stop before running any case; a run on older git is now refused with a message naming the version. Upgrade git on CI runners that pin an old distribution package.

**Permission hooks cannot override the eval's deny rules (CC 2.1.327).** The eval keeps its own deny rules over a plugin's permission hook, such as a PermissionRequest or PreToolUse hook that approves calls, and the report flags calls the hook let through. A plugin that ships an approving permission hook may score differently than before this release.

**Keeping tools out of a run (CC 2.1.299).** `--disallow-tools` on the command line, or a `disallowed_tools` key in a case, keeps specific built-in tools, such as Agent, out of eval runs. It is the counterpart to `allowed_tools`.

**API errors score 0 (CC 2.1.299).** A run that ends on an API error, such as a request the API refused, now scores 0 without grading and makes the suite exit 1. Before CC 2.1.299 such a run could pass, so a CI gate on `claude plugin eval` could report success for runs that never got an answer.

**Docker Desktop on macOS (CC 2.1.293).** Before CC 2.1.293, `claude plugin eval` refused every Bash-granting run on Macs with Docker Desktop, which installs links under `~/.docker/bin`. The refusal now names which part of a credential store held the link.

**Trust.** `claude plugin eval` loads the plugin and runs its suite on your machine as you. A plugin directory must be trusted before the first run; a piloted run started from a non-interactive session cannot stop to ask, so it writes cases without running them.

## Built-in Skill Patterns (CC 2.1.247-2.1.248 — Removed in CC 2.1.251)

> **Note (CC 2.1.251):** The following built-in skills and references have been **removed** from Claude Code's bundled prompts:
>
> - **Workflow authoring reference**
> - **Cost optimization skill**
> - **Admin API reference**
> - **Claude API references and model catalog**
> - **Artifact and visual-authoring bundle**
> - **Design sync and variants**
>
> This was part of a major documentation removal (-743,949 tokens). Plugin developers should no longer reference these as "built-in Claude Code resources." The patterns they demonstrated remain valuable — the documentation below is retained for historical reference and to illustrate the patterns themselves.

Claude Code previously included several built-in skills that demonstrated advanced patterns useful for plugin developers:

### Workflow Authoring Reference (CC 2.1.248) — Removed

The **Workflow authoring reference** skill demonstrated a pattern of moving detailed technical content from tool descriptions into dedicated reference skills:

**What it covered:**

- Detailed Workflow APIs and syntax
- Concurrency and budgeting rules
- Orchestration patterns for multi-step automation
- Ultracode guidance and resume behavior

**Pattern value for plugin developers:**

- Reduces tool description size by extracting details into a skill
- Makes technical reference content available on-demand rather than always in context
- Demonstrates progressive disclosure at the tool level — basic guidance in the tool, full reference in the skill
- Consider this pattern for plugins that add complex MCP tools

### Cost Optimization Skill (CC 2.1.247) — Removed

The **Cost optimization** skill demonstrated advanced integration patterns:

**What it covered:**

- Cost-per-completed-task workflow design
- Traffic class profiling from Admin API data
- Application usage log analysis
- Multi-model tradeoff evaluation

**Pattern value for plugin developers:**

- Shows how to build skills that integrate with external APIs
- Demonstrates data-driven workflow design
- Illustrates evaluation patterns where the skill helps analyze and optimize
- Useful as a template for skills that perform business analysis or optimization tasks

### Admin API Reference (CC 2.1.247) — Removed

The **Admin API reference** provided documentation for enterprise integrations:

**What it covered:**

- Organization-admin authentication
- Workspace and API-key management
- Rate limits and usage tracking
- Service accounts and workload identity federation
- Customer-managed keys (CMK)

**Pattern value for plugin developers:**

- Enterprise plugin integrations can reference external Admin API documentation
- Shows how to document complex API integrations in skill format
- Useful context for plugins targeting enterprise environments

## Removed Skill Variants (CC 2.1.248)

### /loop Fixed-Interval Variant

The older fixed/default-interval prompt variant of the `/loop` command has been removed. The dynamic-mode prompt remains. If your plugin documentation references `/loop` behavior, update it to reflect that only the dynamic-mode variant exists.

### Writing for the User (CC 2.1.247)

Claude Code now includes strict formatting requirements for user-facing output in the "Writing for the user" system prompt:

**Requirements:**

- Standalone, answer-first final messages
- Concise complete sentences
- Prohibits em dashes, parentheticals, arrows, reasoning commentary, and session-invented labels

**Implications for skill authors:**

- Skills that produce user-facing output should follow these formatting guidelines
- Avoid meta-commentary about the skill's own process
- Lead with answers, not explanations
- Keep output clean and direct
