# Advanced Skill Frontmatter Fields

This reference covers frontmatter fields that go beyond the core `name` and `description` requirements. These fields enable tool restriction, forked execution, model selection, scoped hooks, file scoping, and context budget optimization.

## Skill Invocation Name (CC 2.1.94)

Plugin skills declared via `"skills": ["./"]` use the skill's frontmatter `name` for invocation instead of the directory basename. Ensure the `name` field in frontmatter matches how users should invoke the skill.

## Frontmatter Field Case Acceptance (CC 2.1.186)

Skill frontmatter fields accept multiple case conventions: `kebab-case`, `snake_case`, and `camelCase`. The following are all equivalent:

```yaml
# All valid:
allowed-tools: Read, Grep    # kebab-case (recommended)
allowed_tools: Read, Grep    # snake_case
allowedTools: Read, Grep     # camelCase

user-invocable: false        # kebab-case (recommended)
user_invocable: false        # snake_case
userInvocable: false         # camelCase
```

**Recommendation:** Use kebab-case for consistency with official documentation, but all variants work.

## Boolean Value Expansion (CC 2.1.216)

Frontmatter boolean fields now accept expanded value formats beyond just `true`/`false`:

```yaml
# All equivalent to true:
user-invocable: true
user-invocable: yes
user-invocable: on
user-invocable: 1

# All equivalent to false:
user-invocable: false
user-invocable: no
user-invocable: off
user-invocable: 0
```

**Recommendation:** Use `true`/`false` for clarity and consistency, but the expanded values are accepted for compatibility with YAML conventions.

## allowed-tools

Optionally pre-approve tools so Claude can use them without a permission prompt while the skill is active. This does not restrict which tools are available; use `disallowed-tools` to remove tools.

```yaml
---
name: code-reviewer
description: Review code for best practices...
allowed-tools: Read, Grep, Glob
---
```

Use `allowed-tools` for:

- Skills that repeatedly need the same tools (avoid prompts)
- Unattended or headless skills that must not stall on prompts
- Documenting the tools a skill relies on

For read-only or security-sensitive skills, remove tools with `disallowed-tools`; `allowed-tools` is not a boundary.

When specified, the listed tools run without a permission prompt. Unlisted tools remain callable and follow the standard permission model. If omitted, every tool follows the standard permission model.

**Scoped to the invoking turn (CC 2.1.292):** the `allowed-tools` grant from a skill or slash command lasts for the turn that invoked it. Before CC 2.1.292, leaving auto mode or plan mode partway through that turn made the rule come back in a later turn. A skill that needs the same tools again should be invoked again rather than relying on a carried-over grant.

**Scheduled tasks and `/loop` ask first (CC 2.1.325):** a scheduled task or `/loop` now asks before running a skill that declares `allowed-tools` or hooks. To let it run unattended, add `Skill(name)` to `permissions.allow`. The same release fixed a slash command's `allowed-tools` grants reaching background agents woken during or after its turn; the grant now stays with the invoking turn.

**Dropped in `-p` runs before CC 2.1.295:** when the Skill tool finished before the response stream ended, the skill's `allowed-tools` and `effort` were dropped, which denied the skill's Bash commands in `-p` runs. A headless pipeline on an older version that sees a skill's pre-approved Bash calls denied is likely hitting this.

**Managed `allowManagedPermissionRulesOnly` (CC 2.1.282):** when an organization enables this managed setting, repository, user, and `--add-dir` skills and commands, and skills-directory plugin manifests, no longer pre-approve their own tools through `allowed-tools`. Their tool calls follow the managed permission rules instead. Since CC 2.1.284 the same applies to plugins from marketplaces, claude.ai, and npm: only plugins from an official Anthropic source, or a source that managed settings vouch for, keep `allowed-tools` pre-approval. Deny and ask rules still apply to all of them. Since CC 2.1.305, plugins that Claude Desktop mounts by path (host-delivered `--plugin-dir` plugins) also lose `allowed-tools` when the organization's managed settings set `allowManagedPermissionRulesOnly`. Do not rely on `allowed-tools` alone for a skill that must run unattended in such an organization. See `../../plugin-structure/references/advanced-topics.md` (Enterprise Hook and Permission Control).

**Plugins-only hooks policy (CC 2.1.304):** under a policy that allows hooks from plugins only, a skill used in the main conversation whose hooks are kept out no longer gets its `allowed-tools` either. This is a second way, besides `allowManagedPermissionRulesOnly`, for the pre-approval to stop working. See `../../plugin-structure/references/advanced-topics.md` (Enterprise Hook and Permission Control).

## context

Control how the skill's context is loaded:

```yaml
---
name: analysis-skill
description: Perform deep code analysis...
context: fork
---
```

**Values:**

- `fork` - Run skill in a subagent (separate context), preserving main agent's context
- Not specified - Run in main agent's context (default)

Use `context: fork` for:

- Skills that load large reference files
- Skills that might pollute the main context
- Expensive operations you want isolated

**Deferred tools (CC 2.1.126):** Skills with `context: fork` now correctly receive access to deferred tools (WebSearch, WebFetch, etc.) on their first turn. Previously, these tools were unavailable until the second turn in forked contexts.

**Results return to the invoking agent (CC 2.1.295):** a forked skill invoked from a Workflow subagent delivers its result to that subagent. Before CC 2.1.295 the result went to the main conversation instead, so the invoking agent never received it.

## agent

Specify which agent type handles the forked skill. The agent provides the **execution environment** (system prompt, tools, behavioral rules). The skill body provides the **task** (what to do). The forked agent does not inherit your conversation history.

```yaml
---
name: exploration-skill
description: Explore codebase patterns...
context: fork
agent: Explore
---
Find all React components that accept a `userId` prop and trace how they fetch user data.
```

In this example, the `Explore` agent's system prompt controls behavior and available tools. The skill body ("Find all React components...") becomes the task prompt the agent receives.

**Values:**

- `Explore` - Fast, read-only agent for codebase exploration
- `Plan` - Architect agent for implementation planning
- `general-purpose` - Full-capability agent (default when `context: fork` is set)
- Custom agent name - Any agent defined in `.claude/agents/` or by a plugin

When using a custom agent, you control both sides: the agent definition sets the system prompt, tools, MCP servers, and hooks. The skill sets the task and triggering conditions. This lets one agent serve many skills, and the same skill shape could target different agents.

**Design guidance:** Put *what to do* in the skill. Put *how to behave* in the agent definition.

Requires `context: fork` to be set.

### Skill + Agent vs. Direct Agent Tool Call

Both approaches delegate work to a sub-agent, but they serve different design needs:

| Dimension | Skill `context: fork` | Direct Agent tool call |
|---|---|---|
| **Interface** | Declarative YAML + markdown body | Imperative prompt string |
| **Triggering** | Automatic (description matching) | Manual (caller decides when) |
| **Context** | Separate context — does not inherit conversation history, but shares the prompt cache | Separate context — does not inherit conversation history, no cache sharing |
| **Task prompt** | SKILL.md body (static) | Whatever you pass at runtime (dynamic) |
| **System prompt** | From agent type or agent definition | From `subagent_type` |

**Use skill `context: fork`** when the task instructions are stable, the trigger is predictable, and you want automatic invocation with cache sharing.

**Use direct Agent calls** when you need dynamic prompts computed at runtime, parallel orchestration (spawning N agents from a loop), or worktree isolation for parallel git branches.

## skills

Load other skills into the forked agent's context:

```yaml
---
name: comprehensive-review
description: Full code review with testing...
context: fork
agent: general-purpose
skills: testing-patterns, security-audit
---
```

Requires `context: fork` to be set. Only skills from the same plugin can be loaded.

**32-skill preload cap (CC 2.1.295):** a subagent preloads at most 32 skills from a `skills` list, and each skill loads once even when it is listed twice. A subagent that has the Skill tool can still invoke the skills beyond the cap. Keep the list to the skills the fork needs on every run.

## background

Controls whether a forked skill may run in the background:

```yaml
---
name: release-check
description: Runs the release checklist...
context: fork
background: false
---
```

The official skills page documents `background` with a default of `true`. It applies only with `context: fork` and has no effect on an inline skill. With `background: false`, the invoking turn waits for the fork's result, and the skill stays in the conversation.

**Run in background (CC 2.1.337).** Desktop, cloud, and Remote Control sessions offer "Run in background" for a running skill. Third-party providers do not offer it. `background: false` keeps that skill in the conversation. Changelog (2.1.337): "Added \"Run in background\" for a running skill in Desktop, cloud and Remote Control sessions, except on third-party providers; `background: false` in its frontmatter keeps it in the conversation". Set `background: false` on a forked skill whose result the next step needs right away, such as a check that gates the rest of the turn. MCP skills ignore the field (`skill-loading-and-runtime.md`, Skills from MCP Servers).

## user-invocable

Control whether the skill appears in the slash command menu:

```yaml
---
name: internal-review-standards
description: Apply internal code review standards...
user-invocable: false
---
```

**Default:** `true` (skills are visible in the `/` menu)

**Important:** This field only controls slash menu visibility. It does NOT affect:

- **Skill tool access** - Claude can still invoke the skill programmatically
- **Auto-discovery** - Claude still discovers and uses the skill based on context

Use `user-invocable: false` for skills that Claude should use automatically but users shouldn't invoke directly.

## disable-model-invocation

Prevent Claude from programmatically invoking the skill via the Skill tool:

```yaml
---
name: dangerous-operation
description: Perform dangerous operation...
disable-model-invocation: true
---
```

**Default:** `false` (programmatic invocation allowed)

Use for skills that should only be manually invoked by users, such as:

- Destructive operations requiring human judgment
- Interactive workflows needing user input
- Approval processes

**Visibility comparison:**

| Setting                          | Slash Menu | Skill Tool | Auto-Discovery |
| -------------------------------- | ---------- | ---------- | -------------- |
| `user-invocable: true` (default) | Visible    | Allowed    | Yes            |
| `user-invocable: false`          | Hidden     | Allowed    | Yes            |
| `disable-model-invocation: true` | Visible    | Blocked    | No             |

## paths

Scope the skill to specific files using glob patterns:

```yaml
paths:
  - "src/**/*.{ts,tsx}"
  - "lib/**/*.ts"
  - "tests/**/*.test.ts"
```

When set, the skill only loads into context when Claude is working with files matching these patterns. Reduces token usage by making skills contextual rather than always-loaded. Accepts a YAML list of glob patterns with brace expansion support.

**Nested braces (CC 2.1.334):** a pattern with braces inside braces, such as `src/{a,b/{c,d}}/*.ts`, expands correctly since CC 2.1.334. Before that it expanded wrongly and some of the files it names never matched, in skills and in rules alike. For older versions, write such a pattern as several flat entries (`src/a/*.ts`, `src/b/{c,d}/*.ts`).

**Windows line endings (CC 2.1.333):** before CC 2.1.333, a skill file saved with CRLF line endings ignored its frontmatter (`paths`, `name`, and the rest) when a value held an unquoted colon or glob. Quote `paths` entries, as in the example above, or save the file with LF endings.

> **Resolved (CC 2.1.86):** Write, Edit, and Read tools previously failed on files outside the project root when conditional (path-scoped) skills were configured. This is now fixed.

## argument-hint

```yaml
argument-hint: "<file-path> [--verbose]"
```

Provides autocomplete hint text in the `/` menu. Cosmetic only; doesn't affect argument parsing.

## model

Override the model used when a skill is active.

### Values

| Value         | Behavior                                              |
| ------------- | ----------------------------------------------------- |
| `inherit`     | Use the conversation's current model (default)        |
| `sonnet`      | Claude Sonnet — balanced performance and cost         |
| `opus`        | Claude Opus — maximum capability, highest cost        |
| `haiku`       | Claude Haiku — fastest, lowest cost                   |
| Full model ID | Specific version (e.g., `claude-sonnet-4-5-20250929`) |

### When to Use Each

- **`inherit` (default):** Most skills. Lets the user's model choice apply.
- **`haiku`:** Fast, cost-sensitive operations — linting, formatting checks, simple lookups. Good for skills that run frequently.
- **`sonnet`:** Standard workflows — code review, generation, analysis. The balanced default.
- **`opus`:** Complex reasoning — architectural decisions, security audits, detailed analysis requiring maximum capability.
- **Full model ID:** Pin to a specific version when skill behavior depends on exact model capabilities.

### Example

```yaml
---
name: quick-lint
description: This skill should be used for fast code quality checks...
model: haiku
---
```

### Notes

- Shorthand names (`sonnet`, `opus`, `haiku`) resolve to the current default version of each family. Since CC 2.1.354, `opus` is Claude Opus 5.6 (`claude-opus-5-6`) and `sonnet` is Claude Sonnet 5.6 (`claude-sonnet-5-6`) on most plans and providers; exceptions are in `../../agent-development/overview.md` (field notes, **model**)
- On Amazon Bedrock, Google Cloud's Agent Platform, and Microsoft Foundry, a skill's shorthand name uses the session's version of that family (CC 2.1.354). When `availableModels` or the organization allows only an older version of the family, `opus` and `sonnet` resolve to the newest permitted version; before CC 2.1.354 the skill used the session's model instead
- The override lasts for the turn that runs the skill. Before CC 2.1.354, a session could stay on the skill's model after it was moved to the background or continued with `--continue` or `--resume`
- Since CC 2.1.293, `haiku` resolves to Claude Haiku 5.5 (`claude-haiku-5-5`) on the Anthropic API. Pin `claude-haiku-4-5` if a skill depends on Haiku 4.5 behavior
- The `model` field is shared with commands (same syntax and behavior)
- When `context: fork` is set, the model applies to the forked subagent
- **The model stays with the skill (CC 2.1.330).** When Claude runs a skill that sets `model`, other than a `context: fork` skill, subagents, forks, compaction, and `/recap` stay on the session's model. Before CC 2.1.330 they could pick up the skill's model. Per the official skills docs, the session keeps its model when Claude runs the skill

## hooks (Scoped Hooks)

Define hooks that activate only when the skill is in use, rather than globally for all tool calls.

### Concept

Unlike `hooks.json` (which applies globally whenever the plugin is active), scoped hooks in frontmatter are lifecycle-bound to the skill. They activate when the skill loads and deactivate when it completes. This enables skill-specific validation without affecting other workflows.

### Format

The `hooks` field uses the same event/matcher/hook structure as `hooks.json`:

```yaml
---
name: validated-writer
description: Write files with safety validation...
hooks:
  PreToolUse:
    - matcher: Write
      hooks:
        - type: command
          command: "${CLAUDE_PLUGIN_ROOT}/scripts/validate-write.sh"
          timeout: 10
  PostToolUse:
    - matcher: Write
      hooks:
        - type: command
          command: "${CLAUDE_PLUGIN_ROOT}/scripts/post-write-check.sh"
---
```

### Supported Events

All 35 hook events register in frontmatter scope; the loader applies no allowlist. What limits a skill's frontmatter hooks is **lifetime**, not the event list — a hook exists only while the skill is loaded. In practice three events do the work:

| Event         | Purpose                                          |
| ------------- | ------------------------------------------------ |
| `PreToolUse`  | Validate or block tool calls before execution    |
| `PostToolUse` | Run checks after successful tool execution       |
| `Stop`        | Verify completion criteria before skill finishes |

Session-lifecycle events (`SessionStart`, `Notification`) register without error but usually have no chance to fire, because the session event happens before the skill is dispatched or after it unloads. Declare those in `hooks/hooks.json` instead.

**Per-source cap (CC 2.1.304):** the skills of one source (a repository, the user's own skills folder, or one plugin) can register at most 1,024 hooks and 16,384 matcher characters per session. A matcher with several hooks counts once per hook. A plugin with many skills that each declare frontmatter hooks shares one budget across all of them, so keep each skill's frontmatter hooks and matchers lean.

**Approvals ignored under auto mode (CC 2.1.345):** auto mode ignores approvals from hooks declared in skills, commands, and agents, so a frontmatter `PreToolUse` or `PermissionRequest` hook that returns `allow` has no effect there. Hooks in settings and plugins (`hooks/hooks.json`) can still approve. Auto mode is the default starting mode for interactive sessions, so a hook that must approve calls belongs in `hooks/hooks.json`.

**`once` hooks are per skill (CC 2.1.304):** before CC 2.1.304, a skill's `once` hook also removed another skill's identical hook after it ran, so the second skill's hook never fired.

`UserPromptSubmit` in a skill's own frontmatter has defined timing since CC 2.1.299: it first runs on the prompt after the one that invokes the skill, and never sees the invoking prompt. It fires on later prompts only while the skill stays active. To gate or annotate the prompt that invokes the skill, declare the hook in `hooks/hooks.json`; UserPromptSubmit runs there before the skill expands (CC 2.1.299), so a block also stops the skill's inline shell commands. PreToolUse never sees those inline commands; to log or refuse them one at a time, use a `PreSkillShellCommand` hook (CC 2.1.332) in `hooks/hooks.json` or settings. See `../../hook-development/references/event-schemas.md` (PreSkillShellCommand).

### Comparison with hooks.json

| Aspect   | `hooks.json`                               | Frontmatter `hooks`                              |
| -------- | ------------------------------------------ | ------------------------------------------------ |
| Scope    | Global (always active when plugin enabled) | Skill-specific (active only during skill use)    |
| Events   | All 35 hook events                         | All 35; only ones firing while loaded are useful |
| Location | `hooks/hooks.json` file                    | YAML frontmatter in SKILL.md                     |
| Use case | Plugin-wide validation, logging            | Skill-specific safety checks                     |

### Use Cases

- **Skill-specific validation:** A "database writer" skill that validates SQL before execution
- **Restricted workflows:** A "deploy" skill that checks branch and test status before allowing Bash commands
- **Quality gates:** A "code generator" skill that runs linting after every Write operation

### Hook Types in Frontmatter

Both `command` and `prompt` hook types work in frontmatter:

**Command hook** (executes a script):

```yaml
hooks:
  PreToolUse:
    - matcher: Bash
      hooks:
        - type: command
          command: "${CLAUDE_PLUGIN_ROOT}/scripts/check-safety.sh"
```

**Prompt hook** (LLM evaluation of the hook input):

```yaml
hooks:
  PreToolUse:
    - matcher: Bash
      hooks:
        - type: prompt
          prompt: 'Answer not ok, with the risk as the reason, if the command in the tool input deletes files or changes a production system; otherwise answer ok.'
```

A prompt hook has no tools and sees only the hook input JSON. To check files or test results, such as whether generated code has tests, use an `agent` hook.

A prompt hook's reply is validated against `{"ok": boolean, "reason"?: string}`, not the standard hook output, so do not ask for `decision` values in the prompt. See `../../hook-development/references/advanced.md` (Context-Aware Prompt Hooks).

## Skill Visibility Budget

Claude Code allocates a character budget for skill descriptions to manage context window usage efficiently.

### How It Works

1. All installed skills contribute their `description` text to a shared budget
2. Default budget: scales at 1% of the active model's context window, so it differs by model. Users can change it with the `skillListingBudgetFraction` setting (for example `0.02`) or fix it with `SLASH_COMMAND_TOOL_CHAR_BUDGET` (a character count)
3. The listing always contains every skill name. When descriptions exceed the budget, Claude Code drops descriptions starting with the skills the user invokes least
4. A skill whose description was dropped is still available via explicit `/skill-name` invocation, but Claude no longer sees its trigger phrases, so it is unlikely to auto-trigger

### What Counts Against the Budget

- The `description` frontmatter field text
- Skill name and metadata overhead
- This applies across ALL installed plugins, not just yours

### Optimization Strategies

1. **Keep descriptions concise:** Target 100-300 characters for the description field
2. **Use trigger phrases, not explanations:** "create a hook", "add PreToolUse" is better than "This skill provides comprehensive guidance for creating event-driven automation..."
3. **Move detail to SKILL.md body:** The body only loads when the skill triggers, not at discovery time
4. **Progressive disclosure:** Description (always loaded) → SKILL.md body (on trigger) → references (on demand)

### Checking Budget Usage

- `/context` command shows context usage including excluded skills if over budget
- Setting `skillListingBudgetFraction` (for example `0.02`) scales the budget; the environment variable `SLASH_COMMAND_TOOL_CHAR_BUDGET=20000` sets a fixed 20,000-character budget instead, which can be smaller than the default on a large-window model
- Setting a low-priority personal, project, or bundled skill to `"name-only"` in `skillOverrides` lists it without a description, freeing budget for others; `skillOverrides` cannot be set on plugin skills (manage those through `/plugin`)
- Monitor with: `claude --debug` shows skill loading details

### Practical Impact

For most plugins with 5-15 skills, the default budget is sufficient. Budget becomes a concern when:

- Multiple plugins are installed simultaneously (each adding descriptions)
- Individual skill descriptions exceed 500 characters
- A plugin has 20+ skills with verbose descriptions

## Skill Permission Syntax

Skills can be referenced in settings.json allow rules using the `Skill()` syntax:

### Exact Match

Allow a specific skill to be invoked:

```json
{
  "permissions": {
    "allow": ["Skill(my-skill-name)"]
  }
}
```

### Prefix Match with Arguments

Allow a skill with any arguments:

```json
{
  "permissions": {
    "allow": ["Skill(my-skill-name *)"]
  }
}
```

This enables fine-grained control over which skills can be auto-invoked by Claude vs requiring explicit user invocation. Combine with `disable-model-invocation` frontmatter for maximum control.

## disallowed-tools

Remove specific tools from Claude's available pool while the skill is active. This is the denylist counterpart to `allowed-tools`.

### Format

Accepts space/comma-separated string or YAML list:

```yaml
---
name: autonomous-processor
description: Process files autonomously without user interruption...
disallowed-tools: AskUserQuestion, WebSearch
---
```

Or as a list:

```yaml
---
name: autonomous-processor
description: Process files autonomously without user interruption...
disallowed-tools:
  - AskUserQuestion
  - WebSearch
---
```

### Use Cases

- **Autonomous skills:** Remove `AskUserQuestion` for background loops that should never prompt for input
- **Offline workflows:** Remove `WebSearch` and `WebFetch` for air-gapped operations
- **Safety constraints:** Remove `Bash` or `Write` for read-only analysis skills

### Comparison with allowed-tools

| Field              | Approach     | Use When                                                                      |
| ------------------ | ------------ | ----------------------------------------------------------------------------- |
| `allowed-tools`    | Pre-approval | Listed tools should run without a prompt (unlisted tools stay callable)       |
| `disallowed-tools` | Denylist     | Specific tools must be removed from the pool (the only way to restrict tools) |

The two fields do different jobs and can be combined: `allowed-tools` pre-approves tools, `disallowed-tools` removes them. Do not list the same tool in both.

### Lifecycle

The restriction clears when the user sends their next message. This ensures the tool pool resets between user turns, preventing accidental tool lockout across conversation turns.

> **CC 2.1.152:** Added `disallowed-tools` frontmatter field for skills and commands to remove tools from the model's available pool.

## Visual Output Generators

Skills can bundle scripts that generate visual output (HTML files, charts, interactive visualizations) for rich user experiences.

### Pattern

1. Bundle a script (Python, Node.js, etc.) in the skill's `scripts/` directory
2. The script generates an HTML file or other visual output
3. Claude orchestrates: reads data, runs the script, presents the result

### Example Structure

```
visualization-skill/
├── SKILL.md
├── scripts/
│   └── generate-chart.py    # Produces HTML output
└── references/
    └── chart-options.md     # Configuration reference
```

### SKILL.md Usage

```markdown
To generate the visualization:

1. Gather the data from the user's project
2. Run the script: `python ${CLAUDE_PLUGIN_ROOT}/skills/visualization-skill/scripts/generate-chart.py`
3. The script outputs an HTML file — inform the user of its location
```

Visual output generators combine the power of deterministic scripts with Claude's ability to gather context and present results. The script handles rendering while Claude handles data gathering and user interaction.
