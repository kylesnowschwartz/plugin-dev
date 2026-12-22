
# Command Development for Claude Code

> **Note:** The `.claude/commands/` directory is a legacy format. For new plugins, prefer the `skills/<name>/SKILL.md` directory format. Both are loaded identically by Claude Code -- the only difference is file layout. The skills format supports progressive disclosure via `references/` and `examples/` subdirectories. See the Skill Development reference for the preferred format.

## Overview

Slash commands are frequently-used prompts defined as Markdown files that Claude executes during interactive sessions. Understanding command structure, frontmatter options, and dynamic features enables creating powerful, reusable workflows.

**Key concepts:**

- Markdown file format for commands
- YAML frontmatter for configuration
- Dynamic arguments and file references
- Bash execution for context
- Command organization and namespacing

## Commands Are Instructions FOR Claude

A slash command is a Markdown file containing a prompt that Claude executes when invoked. Commands provide reusability (define once, use repeatedly), consistency (standardize common workflows), sharing (across team or projects), and efficiency (quick access to complex prompts).

**Commands are written for agent consumption, not human consumption.** When a user invokes `/command-name`, the command content becomes Claude's instructions. Write commands as directives TO Claude about what to do, not as messages TO the user describing what will happen.

**Correct approach (instructions for Claude):**

```markdown
Review this code for security vulnerabilities including:

- SQL injection
- XSS attacks
- Authentication issues

Provide specific line numbers and severity ratings.
```

Avoid the inverse -- text like "This command will review your code and you'll receive a report." That tells the user what happens but never instructs Claude. Always write the directive form.

## Command Locations

**Project commands** (shared with team):

- Location: `.claude/commands/`
- Label: "(project)" in `/help`
- Use for: Team workflows, project-specific tasks

**Personal commands** (available everywhere):

- Location: `~/.claude/commands/`
- Label: "(user)" in `/help`
- Use for: Personal workflows, cross-project utilities

**Plugin commands** (bundled with plugins):

- Location: `plugin-name/commands/`
- Label: "(plugin-name)" in `/help`
- Use for: Plugin-specific functionality

Claude Code also ships built-in commands for managing state, sessions, configuration, and plugins (`claude project purge`, `/cd`, `/config`, `/plugin list`). See `references/built-in-commands.md`.

## File Format

Commands are Markdown files with a `.md` extension -- one file per command:

```
.claude/commands/
├── review.md           # /review command
├── test.md             # /test command
└── deploy.md           # /deploy command
```

A basic command needs no frontmatter -- the file body is the prompt:

```markdown
Review this code for security vulnerabilities including SQL injection,
XSS attacks, authentication bypass, and insecure data handling.
```

Add configuration with optional YAML frontmatter:

```markdown
---
description: Review code for security issues
allowed-tools: Read, Grep, Bash(git *)
model: sonnet
---

Review this code for security vulnerabilities...
```

## Frontmatter Fields (Quick Reference)

All fields are optional. Commands work without any frontmatter.

| Field                      | Type         | Purpose                                                                                                   |
| -------------------------- | ------------ | --------------------------------------------------------------------------------------------------------- |
| `description`              | String       | Shown in `/help`; required for Skill-tool visibility. Keep under ~60 chars. Defaults to first prompt line. |
| `allowed-tools`            | String/Array | Pre-approves tools; not a boundary (use `disallowed-tools` to remove). E.g. `Read, Bash(git *)`.          |
| `disallowed-tools`         | String/Array | Tools to remove from the pool while the command runs (e.g. `AskUserQuestion, WebSearch`). (CC 2.1.152)    |
| `model`                    | String       | `haiku`/`sonnet`/`opus` shorthand or full model ID (e.g. `claude-sonnet-4-5-20250929`). Defaults to conversation model. |
| `argument-hint`            | String       | Documents expected args for autocomplete (e.g. `[pr-number] [priority]`).                                 |
| `disable-model-invocation` | Boolean      | When `true`, only the user can invoke the command (not the Skill tool). Default `false`.                  |

For full field specifications, valid values, comparison tables, and a validation checklist, see `references/frontmatter-reference.md`.

## Dynamic Arguments

**`$ARGUMENTS`** captures all arguments as a single string:

```markdown
Fix issue #$ARGUMENTS following our coding standards and best practices.
```

`> /fix-issue 123` expands to `Fix issue #123 following...`.

**Positional arguments** (`$0`, `$1`, `$2`, ...) capture individual arguments. `$N` is shorthand for `$ARGUMENTS[N]`, and both count from 0, so `$0` is the first argument:

```markdown
Review pull request #$0 with priority level $1.
After review, assign to $2 for follow-up.
```

`> /review-pr 123 high alice` substitutes each position in order: `$0` is `123`, `$1` is `high`, and `$2` is `alice`. An indexed placeholder with no matching argument stays as literal text. Positional and trailing arguments combine freely, e.g. `Deploy $0 to $1 environment with options: $2`.

**`$N` is one digit (CC 2.1.347):** `$0` through `$9` cover the first ten arguments; for the eleventh and later, write `$ARGUMENTS[10]` and so on. A `$N` written after one or two capital letters, such as `ID$1`, stays as written; use `$ARGUMENTS[1]` there. The change stops prices such as `$20` in a command from being overwritten by arguments.

**Argument-name cap (CC 2.1.301):** only the first 64 argument names, each up to 64 characters, are filled in; placeholders for extra or longer names are not substituted. Before CC 2.1.301, commands and skills with very many or very long argument names could stall for seconds when invoked.

**File names (CC 2.1.299):** a command whose file or folder name contains hidden, direction-changing, or blank-like characters, `<`, or `>` is not offered until it is renamed, and a `name:` value with those characters is ignored. Since CC 2.1.321, names holding a Bamum letter (a script some fonts draw as blank) are refused too. Use plain kebab-case file names.

**UserPromptSubmit runs first (CC 2.1.299):** a UserPromptSubmit hook sees the command line as typed, before the command expands, so a hook that blocks the prompt also stops the command's `[BANG]` shell lines from running.

## File References

The `@` syntax injects file contents into the command before Claude processes it:

```markdown
Review @$0 for code quality, best practices, and potential bugs.
```

`> /review-file src/api/users.ts` reads that file first. Reference multiple or static files the same way: `Compare @src/old-version.js with @src/new-version.js`, or `Review @package.json and @tsconfig.json for consistency`.

## Bash Execution in Commands

Commands can execute bash inline to gather context (repository state, environment info) before Claude processes the prompt.

### The `[BANG]` Prefix

In actual command files, put `[BANG]` (an exclamation mark) before the backticks:

```markdown
Current branch: [BANG]`git branch --show-current`
Files changed: [BANG]`git diff --name-only`
Environment: [BANG]`echo $NODE_ENV`
```

Before Claude sees the command, Claude Code executes each `[BANG]`command`` block and replaces the whole expression with its output. Claude then receives the expanded prompt with actual values -- for example, `Review the 3 changed files on branch feature/add-auth.`

Use bash execution to include dynamic context (git status, environment variables), gather project/repository state, and build context-aware workflows.

**Why examples show `[BANG]`:** when skill content loads into Claude's context, an exclamation mark followed by a backtick-quoted command would actually execute. Skill and reference examples therefore write the placeholder `[BANG]` where the exclamation mark goes. When writing real command files, replace each `[BANG]` with an actual exclamation mark.

### Load-Time Injection vs Runtime Execution

The `[BANG]` syntax performs **load-time context injection**: commands execute when the command loads, and their output becomes static text in the prompt Claude receives. This differs from Claude choosing to run commands at runtime via the Bash tool. Use `[BANG]` for gathering starting context (git status, environment variables, config files), not for actions Claude should perform during the task.

**Permission handling in auto mode (CC 2.1.271):** Inline `[BANG]` commands in a slash command or skill bypass the auto-mode safety classifier and follow **default-mode permission rules** instead — allow rules run them, deny rules block them, and anything no rule decides runs as a reviewed tool call. `autoMode.classifyAllShell` does not override this. Ship the `permissions.allow` entries your inline commands need rather than assuming the classifier will wave them through.

**Hooks on inline commands (CC 2.1.332):** PreToolUse hooks do not fire for inline `[BANG]` commands. A `PreSkillShellCommand` hook can log or refuse each one as the command loads; a refused command does not run, but the command still loads without its output. See `../hook-development/references/event-schemas.md` (PreSkillShellCommand).

**Background agents (CC 2.1.325):** a slash command's `allowed-tools` grants no longer apply to background agents woken during or after its turn. Scheduled tasks and `/loop` also ask before running a skill that declares `allowed-tools` or hooks, unless `Skill(name)` is in `permissions.allow`.

**Disable shell execution (CC 2.1.91):** Organizations can disable inline shell execution in skills, custom slash commands, and plugin commands via the `disableSkillShellExecution` setting. When enabled, `[BANG]`command`` blocks are not executed. Design commands to work gracefully when shell execution is unavailable. Since CC 2.1.353 the setting in user settings wins over a project's `.claude/settings.json`, but not over `.claude/settings.local.json`.

**Headless runs (CC 2.1.346, CC 2.1.348):** in `claude -p` and piped runs, `[BANG]` shell lines that use piped arguments beyond one plain word are left for Claude to run rather than run at load (CC 2.1.348); pass arguments you trust in the prompt instead. With text or JSON output, `claude -p` exits with status 1, not 0, when a command or skill cannot build its prompt, such as when its shell command fails (CC 2.1.346).

**Control characters are refused (CC 2.1.290):** skills and custom commands refuse a `[BANG]` shell command that contains raw control characters other than tab and newline, with a message that shows where they are. Keep inline commands to printable text; generate any escape sequences inside a script instead. The same release fixed multi-line `[BANG]` shell blocks failing on Windows when the file is saved with CRLF line endings.

**Inline git commands in bare-repository worktrees (CC 2.1.323):** skills' inline `[BANG]` git commands stop in worktrees of a bare repository, and similar folders, until the user allows them, outside auto mode and bypass. The changelog names skills; write a command's `` [BANG]`git ...` `` context so the command still works when that output is missing.

For advanced bash patterns, environment-specific configs, and `${CLAUDE_PLUGIN_ROOT}` script execution, see `references/plugin-features-reference.md`.

## Commands vs Skills: When to Use Which

Commands and skills are both invoked via the same **Skill tool**. The difference is organizational complexity:

| Aspect    | Commands                        | Skills                            |
| --------- | ------------------------------- | --------------------------------- |
| Location  | `commands/`                     | `skills/name/`                    |
| Format    | Single `.md` file               | `SKILL.md` + optional resources   |
| Resources | None                            | scripts/, references/, examples/  |
| Best for  | Quick prompts, simple workflows | Complex knowledge, bundled assets |

**Invocation control** (works for both): `disable-model-invocation: true` makes an item user-only (for side effects like deploy or commit); the default lets both Claude and the user invoke it.

**When to graduate a command to a skill:** if you need scripts, reference files, or progressive disclosure, convert the command to a skill. For how the Skill tool discovers and invokes commands (visibility, character budget, permission rules, `user-invocable`), see `references/skill-tool.md`.

## Command Organization

Use a flat structure for small sets (5-15 commands, no clear categories). For 15+ commands with clear categories, project commands can be grouped in subdirectories -- the subdirectory name becomes a namespace shown in `/help` (e.g. `.claude/commands/git/commit.md` → `/commit (project:git)`). **Plugin commands differ:** a plugin's default `commands/` directory is not searched recursively, so `commands/git/commit.md` does not load unless `plugin.json` lists `./commands/git` in `commands`, and it then loads as `commit` with no subdirectory namespace. See `references/plugin-features-reference.md`.

**Reserved namespace (CC 2.1.282):** command files and workflow commands in the `anthropic-skills` namespace no longer load, because it is reserved for skills synced from claude.ai. A plugin so named still loads but its commands tie by name with the synced skills. The `claude-ai` namespace, briefly reserved in CC 2.1.282, loads normally again since CC 2.1.283. Commands named `ship`, `ship-local`, or `steward` do not load where the bundled `/ship` is available, and a command named `computer-use` stops loading on Macs with computer use on (CC 2.1.332). Details: `../skill-development/references/skill-loading-and-runtime.md` (Skill Precedence).

Commands also integrate with other plugin components -- launch agents, trigger skills, coordinate with hooks -- and should validate inputs and resources before processing. See `references/plugin-integration.md` for integration and validation patterns.

## Reference Map

| Reference                                | When to read                                                                                                                                          |
| ---------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------- |
| `references/frontmatter-reference.md`    | Need full specs for a frontmatter field, valid values, allowlist vs denylist comparison, or a pre-commit validation checklist                         |
| `references/skill-tool.md`               | Understanding how Claude auto-invokes commands/skills: visibility rules, character budget, permission rules, `user-invocable`                          |
| `references/plugin-features-reference.md`| Writing plugin commands: `${CLAUDE_PLUGIN_ROOT}`, auto-discovery, namespacing, and plugin-specific bash/config/template patterns                       |
| `references/plugin-integration.md`       | Wiring a command to plugin agents, skills, or hooks, or adding argument/file/resource validation                                                      |
| `references/interactive-commands.md`     | The command needs interactive user input via AskUserQuestion (multi-choice, multi-select, conditional flows)                                          |
| `references/advanced-workflows.md`       | Building multi-step/stateful workflows, chaining commands, advanced argument handling (defaults, validation), or command authoring best practices |
| `references/documentation-patterns.md`   | Adding self-documenting comments, help subcommands, changelogs, or a companion README                                                                 |
| `references/testing-strategies.md`       | Validating and testing commands, or troubleshooting a command that will not appear, substitute arguments, run bash, or read file references           |
| `references/marketplace-considerations.md`| Distributing commands: cross-platform compatibility (incl. Windows PowerShell), graceful degradation, discovery, and quality standards               |
| `references/built-in-commands.md`        | Looking up a built-in Claude Code command (`claude project purge`, `/cd`, `/config`, `/plugin list`)                                                   |
| `examples/simple-commands.md`            | Want copy-paste examples of standalone commands (review, test, deploy, compare) plus quick pattern templates                                          |
| `examples/plugin-commands.md`            | Want copy-paste examples of plugin commands using `${CLAUDE_PLUGIN_ROOT}`, scripts, templates, agents, and skills                                     |

## Validation Scripts

Utility scripts for validating commands (execute without loading into context):

```bash
# Validate command file structure
./scripts/validate-command.sh .claude/commands/my-command.md

# Validate YAML frontmatter fields
./scripts/check-frontmatter.sh .claude/commands/my-command.md

# Validate multiple files
./scripts/validate-command.sh commands/*.md
./scripts/check-frontmatter.sh commands/*.md
```

For prompt quality rather than structure, run `/doctor prompt-audit` (CC 2.1.283, also `/checkup prompt-audit`) in a session where the commands are loaded. It flags prompting patterns written for older models, stale paths, and stale commands.
