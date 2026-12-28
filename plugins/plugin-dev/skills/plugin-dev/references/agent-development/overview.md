
# Agent Development for Claude Code Plugins

## Overview

Agents are autonomous subprocesses that handle complex, multi-step tasks independently. This overview covers core concepts, frontmatter fields, and decision rules; the reference and example files (see the routing table at the end) carry the full detail.

**Key concepts:**

- Agents are FOR autonomous work, commands are FOR user-initiated actions, skills are FOR knowledge and guidance
- Markdown file format with YAML frontmatter
- Triggering via the `description` field with `<example>` blocks
- The markdown body becomes the agent's system prompt
- Model and color customization

> **Important - Field Name Difference:** Agents use `tools` to restrict tool access. Skills use `allowed-tools`, which does something different: it pre-approves the listed tools so they run without a permission prompt, but it does not restrict which tools are available (unlisted tools stay callable under the normal permission settings). To remove tools from a skill, use `disallowed-tools`. Don't confuse these when switching between component types.
>
> **Note on Official Documentation:** The `color` field documented in this topic is supported by Claude Code (the former `/agents` creation wizard generated it; that wizard has been removed, and since CC 2.1.281 typing `/agents` only explains where it went), but it is not yet reflected in the [official sub-agents documentation](https://code.claude.com/docs/en/sub-agents). See [anthropics/claude-code#8501](https://github.com/anthropics/claude-code/issues/8501) for tracking. The [plugins-reference.md](https://code.claude.com/docs/en/plugins-reference) may show an older agent format using a `capabilities` field; for Claude Code plugins, prefer the structure documented in this topic which uses `tools` for tool restrictions.

## Quick Start

Minimal working agent (copy-paste ready):

```markdown
---
name: my-reviewer
description: |
  Use this agent when the user asks to review code. Examples:

  <example>
  Context: User wrote new code
  user: "Review my changes"
  assistant: "I'll use the my-reviewer agent to analyze the code."
  <commentary>
  Code review request triggers the agent.
  </commentary>
  </example>
model: inherit
color: blue
---

You are a code reviewer. Analyze code for issues and provide feedback.

**Process:**

1. Read the code
2. Identify issues
3. Provide recommendations

**Output:** Summary with file:line references for each finding.
```

A starting template (the required fields, `tools`, and a system-prompt scaffold) is shown in `examples/complete-agent-examples.md`. The other optional fields are listed under [Frontmatter Fields](#frontmatter-fields).

## When to Use Agents vs Commands vs Skills

| Component    | Best For                    | Triggering                       | Example Use Case                    |
| ------------ | --------------------------- | -------------------------------- | ----------------------------------- |
| **Agents**   | Autonomous multi-step tasks | Proactive or description-matched | Code review after implementation    |
| **Commands** | User-initiated actions      | Explicit `/command` invocation   | `/deploy production`                |
| **Skills**   | Knowledge and guidance      | Model-invoked based on context   | Domain expertise for PDF processing |

- **Choose agents** when the task needs autonomous, multi-step execution, proactive triggering after events, a focused-tool subprocess, or background/subagent work.
- **Choose commands** when the user should explicitly trigger the action, the task has clear start/end inputs, or the workflow needs user confirmation at each step.
- **Choose skills** when providing knowledge or procedural guidance on-demand with no autonomous execution needed.

> **See also:** the Command Development and Skill Development references for those component types.

## Frontmatter Fields

| Field             | Required | Format                                        | Example                  |
| ----------------- | -------- | --------------------------------------------- | ------------------------ |
| name              | Yes      | lowercase-hyphens                             | code-reviewer            |
| description       | Yes      | Text + examples                               | Use when... <example>... |
| model             | Yes      | inherit/sonnet/opus/haiku/fable or a model ID | inherit                  |
| color             | Yes      | Color name                                    | blue                     |
| tools             | No       | Comma-separated tool names                    | Read, Grep               |
| disallowedTools   | No       | Comma-separated tool names                    | Bash, Write              |
| skills            | No       | Comma-separated skill names                   | testing, security        |
| permissionMode    | No       | Permission mode string                        | acceptEdits              |
| maxTurns          | No       | Integer                                       | 50                       |
| memory            | No       | Scope string                                  | user                     |
| mcpServers        | No       | Server name map                               | slack:                   |
| hooks             | No       | Hook event map                                | PreToolUse: [...]        |
| initialPrompt     | No       | String                                        | "Run health check..."    |
| omitClaudeMd      | No       | Boolean                                       | true                     |
| autoCompactWindow | No       | Integer (tokens)                              | 150000                   |
| effort            | No       | Effort level, `low` to `max`                  | high                     |
| isolation         | No       | Isolation mode string                         | worktree                 |
| background        | No       | Boolean                                       | true                     |
| experimental      | No       | Map of experimental settings                  | cacheTtl: 1h             |

**Field notes:**

- **name** — lowercase letters, numbers, hyphens only; 3-50 chars (plugin-dev convention, enforced by `validate-agent.sh`); must start and end with alphanumeric. Claude Code's own hard limit is 256 characters (CC 2.1.292): a longer agent name is rejected. **CC 2.1.216 (breaking):** Agent names cannot contain colons (`:`) — this is now a validation error. Colons are reserved for scoped naming conventions (e.g., `apps/web:reviewer`). See Validation Rules below.
- **description** — the most critical field. Must state triggering conditions ("Use this agent when...") plus 2-4 `<example>` blocks (Context, user, assistant, `<commentary>`). Anatomy, example types, templates, and debugging live in `references/triggering-examples.md`.
- **model** — `inherit` (recommended default), `sonnet`, `opus`, `haiku`, or `fable`, or a full model ID such as `claude-opus-5-6`. Use `haiku` for fast/cost-sensitive work, `opus` for complex reasoning. **Since CC 2.1.354, `opus` resolves to Claude Opus 5.6 (`claude-opus-5-6`, 1M-token context, $4/$20 per Mtok) and `sonnet` to Claude Sonnet 5.6 (`claude-sonnet-5-6`, 1M-token context, $2/$10 per Mtok) on most plans and providers.** The exceptions: on Enterprise plans both models are off until an admin turns them on, and the default stays on Opus 5.5 for now; on Bedrock, the EU, Japan, and Australia regions and some Mantle setups differ; an organization or `availableModels` limit can leave an older version; and the Claude apps gateway sets its own. Both models start at `medium` effort, and a level saved for Opus 5.5 or Sonnet 5.5 does not carry over. Thinking cannot be turned off on either. On Opus 5, omitting `thinking` in API calls runs adaptive thinking; the API rejects an explicit request to disable thinking unless the effort is `high` (a `thinking: {type: "disabled"}` request at `xhigh` or `max` effort returns a 400 error). Separately, CC 2.1.219 adds `xhigh` as an effort value in the Claude Code UI/settings. Pin a full model ID when an agent must stay on one model across releases. **Since CC 2.1.293, `haiku` resolves to Claude Haiku 5.5 (`claude-haiku-5-5`, 1M-token context) on the Anthropic API**, where it is the default Haiku model. A `model: haiku` agent there loses the task-tracking tools that Haiku 4.5 had (see `references/advanced-agent-fields.md`, Designing Team Lead Agents).
- **color** — `blue`, `cyan`, `green`, `yellow`, `magenta`, `red`. Choose distinct colors per plugin; color→purpose conventions are in `examples/complete-agent-examples.md`.
- **tools** — allowlist of comma-separated tool names; omit for full access. Follow least privilege. Common sets: read-only analysis `Read, Grep, Glob`; code generation `Read, Write, Grep`; testing `Read, Bash, Grep`; background monitoring `Monitor`. An MCP entry grants only the server it names exactly (CC 2.1.299), so list a server whose name contains `__` as `mcp__<whole name>__*`. Version-specific behaviors (multiple `Agent(...)` types, `Monitor`, MCP server entries, `Agent(type)` deny rules and the `Task(...)` alias, Config-tool removal, Bash guidance) are in `references/advanced-agent-fields.md`.
- **disallowedTools** — denylist complement to `tools`; block specific tools while allowing the rest. Prefer `tools` (allowlist) for tighter security; use one or the other (specifying both is undefined).
- **skills** — load specific plugin skills into the agent's context; the skill's SKILL.md content loads in. Skills must be from the same plugin. Since CC 2.1.295 a subagent preloads at most 32 skills from this list, each one once. A subagent that has the Skill tool can still invoke the rest, so keep the preload list to the skills the agent needs on every run.
- **permissionMode** — `default`, `acceptEdits`, `dontAsk`, `bypassPermissions`, `plan`, `auto`. When unset, the agent inherits the session's permission mode, which is usually `auto` since CC 2.1.284. `permissionMode: auto` falls back instead of entering auto mode when auto mode is unavailable (CC 2.1.292). Use restrictive modes for untrusted agents; `bypassPermissions` only for fully trusted ones. Full mode details and permission rule syntax are in `references/permission-modes-rules.md`.
- **omitClaudeMd** (CC 2.1.271) — `true` runs the agent without the user, project, and local CLAUDE.md instruction files; managed policy files still load. Takes effect **only when the agent is spawned as a subagent** — it has no effect on a main session started with `--agent`. Use it for agents that take everything they need from the delegation prompt. Settable in the `--agents` JSON payload too. Full semantics and the silent-invalid-value footgun are in `references/advanced-agent-fields.md`.
- **autoCompactWindow** (CC 2.1.296) — the token count at which the agent compacts its own conversation when it runs as a subagent. It can only lower the window the subagent would otherwise inherit, including one set by `CLAUDE_CODE_AUTO_COMPACT_WINDOW` since CC 2.1.312, and it has no effect on a main session started with `--agent`. Settable in the `--agents` JSON payload too. Details in `references/advanced-agent-fields.md`.
- **effort** — the agent's usual effort level. The Agent tool's `effort` parameter can ask for a different one for a single run. Details in `references/orchestration-and-tools.md`.
- **isolation** — `worktree` runs the agent in its own git worktree. Details in `references/advanced-agent-fields.md` (Isolation, Worktrees, and Organization).
- **background** — `true` keeps the agent in the background even when Claude asks to wait for it. Custom subagents already start in the background by default. Background and foreground behavior is in `references/advanced-agent-fields.md` (Execution Modes).
- **experimental** — experimental settings such as `cacheTtl`; they may change between releases. Details in `references/advanced-agent-fields.md`.
- **maxTurns, memory, mcpServers, hooks, initialPrompt** — turn limits, persistent cross-session memory, agent-scoped MCP servers, lifecycle hooks, and auto-submitted first prompts. All documented in `references/advanced-agent-fields.md`.

### Fields NOT Available for Agents

Some frontmatter fields are specific to skills and do not apply to agents:

| Skill-Only Field           | Purpose                                            | Why Not for Agents                            |
| -------------------------- | -------------------------------------------------- | --------------------------------------------- |
| `context: fork`            | Run skill in separate subagent context             | Agents already run as subprocesses by design  |
| `agent`                    | Specify agent type for forked context              | Only applies when `context: fork` is set      |
| `user-invocable`           | Control slash menu visibility                      | Agents aren't invoked via slash commands      |
| `disable-model-invocation` | Block programmatic Skill tool usage                | Agents use Task tool, not Skill tool          |
| `allowed-tools`            | Pre-approve tools without prompting (skill syntax) | Agents use `tools` to restrict access instead |

Skills provide knowledge that loads into context; agents are autonomous subprocesses that execute independently — which is why context-forking options don't apply to agents.

### How Agents Compose with Skills

A skill with `context: fork` and `agent: your-agent-name` creates a clean separation:

- **Agent definition** (the `.md` file in `agents/`) → becomes the **system prompt** (behavior, tools, MCP servers, hooks).
- **Skill body** (the SKILL.md content) → becomes the **task prompt** (the work the agent receives).

The forked agent does not inherit conversation history. One agent can serve many skills, each providing a different task. This is the declarative alternative to spawning agents via the Agent tool — use it when task instructions are stable and you want automatic trigger matching with prompt cache sharing. For dynamic prompts or parallel orchestration, use direct Agent tool calls instead. See the Skill + Agent vs. Direct Agent Tool Call comparison table in `../skill-development/references/advanced-frontmatter.md`.

## System Prompt Design

The markdown body becomes the agent's system prompt. Write in second person, addressing the agent directly.

**Key elements:** role definition ("You are [role] specializing in [domain]"), core responsibilities (numbered), concrete process steps, measurable quality standards, specific output format, and edge-case handling. Be specific, not vague; keep under 10,000 characters.

For detailed templates and patterns (Analysis, Generation, Validation, Orchestration agents), writing-style guidance, common pitfalls, and upstream prompt evolution, see `references/system-prompt-design.md`.

## Creating Agents

**Method 1 — AI-assisted generation:** Feed a description of the agent to Claude using the agent-generation prompt, get back JSON (`identifier`, `whenToUse`, `systemPrompt`), then convert it to an agent file with frontmatter. The exact prompt Claude Code uses is in `references/agent-creation-system-prompt.md`; a step-by-step template with worked examples is in `examples/agent-creation-prompt.md`.

**Method 2 — Manual creation:**

1. Choose an agent identifier (3-50 chars, lowercase, hyphens)
2. Write the description with `<example>` blocks
3. Select model (usually `inherit`)
4. Choose a color
5. Define tools if restricting access
6. Write the system prompt with the structure above
7. Save as `agents/agent-name.md`

## Validation Rules

**Identifier:** 3-50 characters; lowercase letters, numbers, hyphens only; must start and end with alphanumeric; no underscores, spaces, or special characters.

These identifier rules are plugin-dev conventions, checked by `scripts/validate-agent.sh`; upstream's agent-creation prompt asks only for 2-4 hyphenated words. Claude Code itself enforces a 256-character maximum (CC 2.1.292): an agent name longer than that is rejected, and a skill's or plugin file's `name` longer than that is silently ignored.

```text
✅ Valid: code-reviewer, test-gen, api-analyzer-v2
❌ Invalid: ag (too short), -start (starts with hyphen), my_agent (underscore)
```

**Frontmatter over 64 KB (CC 2.1.340):** An agent, skill, or command from a project or plugin does not load when the frontmatter at the top of its file is over 64 KB; `/status` names the file. Keep long instructions in the body.

**Windows line endings (CC 2.1.333):** An agent file saved with CRLF line endings whose frontmatter holds an unquoted colon or glob had its frontmatter ignored, `name` included, before CC 2.1.333. Save agent files with LF endings, or quote such values, for users on older versions.

**Description:** 10-5,000 characters; must include triggering conditions and examples. Best: 200-1,000 characters with 2-4 examples.

**System prompt:** 20-10,000 characters. Best: 500-3,000 characters with clear responsibilities, process, and output format.

## Agent Organization

All `.md` files in a plugin's `agents/` directory are auto-discovered:

```text
plugin-name/
└── agents/
    ├── analyzer.md
    ├── reviewer.md
    └── generator.md
```

**Precedence:** `--agents` CLI flag > `.claude/agents/` (project) > `~/.claude/agents/` (personal) > plugin `agents/` directory. Higher-priority agents with the same name shadow lower-priority ones. Use distinctive, namespaced names to avoid collisions.

**Namespacing:** single plugin → `agent-name`; with subdirectories → `plugin:subdir:agent-name`.

**Portable paths:** reference files inside your plugin with `${CLAUDE_PLUGIN_ROOT}` (resolves to the plugin's install directory at runtime):

```markdown
Run the validation script at `${CLAUDE_PLUGIN_ROOT}/scripts/validate.sh`
```

Agent threads require **absolute** file paths, config-path edits trigger Self-Modification security scrutiny, and worktree/isolation settings all have version-specific behavior — see `references/advanced-agent-fields.md`.

## Testing Agents

**Test triggering:** write specific triggering examples, use similar phrasing in a test prompt, check that Claude loads the agent, and verify it provides the expected functionality.

**Run a session as one agent** with the `--agent` CLI flag (useful for testing without triggering, or debugging system prompts):

```bash
claude --agent code-reviewer
```

`--agents` does something else: it defines agents for the session. It accepts agent definitions as inline JSON and, with `-p`, the path to a JSON file holding them (CC 2.1.281). An empty `prompt` is allowed in those definitions since CC 2.1.281.

**Catch frontmatter typos with `--debug` (CC 2.1.296):** Claude Code ignores frontmatter fields it does not recognize. `claude --debug` now names each unrecognized field in a custom agent file and hints at the likely intended field, so a misspelled `permissionMode` or `disallowedTools` shows up in the debug log instead of silently doing nothing.

**Audit the prompt (CC 2.1.283):** `/doctor prompt-audit` (also `/checkup prompt-audit`) reviews loaded agents, skills, commands, and CLAUDE.md files for prompting patterns written for older models. See `../skill-development/references/skill-loading-and-runtime.md` (Prompt Audit).

**Test the system prompt:** give the agent a typical task, confirm it follows the process steps, verify the output format, test edge cases, and confirm quality standards are met.

CLI/testing behaviors with version notes (print-mode tool enforcement, `permissionMode` via `--agent`, the `settings.json` `agent` field, agent autocomplete, the ListAgents tool) are documented in `references/advanced-agent-fields.md`.

## Execution Modes

Agents run in **background** (default as of CC 2.1.198 for the main conversation's subagents, concurrent, permission prompts appear in the main session) or **foreground** (blocking; set `run_in_background: false`). Since CC 2.1.302, a subagent's own Agent calls in `claude -p`, the Agent SDK, the desktop app, and VS Code run in the foreground by default, and fork subagents are on by default on those surfaces too. In `claude -p`, a call that needs approval is denied unless something approves it, so pre-approve an agent's tools for unattended runs. See `references/advanced-agent-fields.md` for background job behavior, extended-thinking inheritance, resuming, spawnable-type restrictions, built-in agent types, and isolation modes; `references/orchestration-and-tools.md` for orchestration tools.

## Agent Teams (Experimental)

Agent teams enable multi-agent coordination where a team lead spawns and manages multiple independent Claude Code sessions as teammates. Requires `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1`. Teams provide shared task lists, inter-agent messaging, and parallel execution; restrict a lead to coordination-only tools via its `tools` allowlist. Full guidance (team lead/teammate design, display modes, team hooks, plan-approval mode, removed team tools) is in `references/advanced-agent-fields.md`. This is an advanced feature — see the [official agent teams documentation](https://code.claude.com/docs/en/agent-teams).

## Best Practices

**DO:**

- ✅ Include 2-4 concrete examples in the description
- ✅ Write specific triggering conditions
- ✅ Use `inherit` for model unless a specific need applies
- ✅ Choose appropriate tools (least privilege)
- ✅ Write clear, structured system prompts
- ✅ Test agent triggering thoroughly

**DON'T:**

- ❌ Use generic descriptions without examples
- ❌ Omit triggering conditions
- ❌ Give all agents the same color
- ❌ Grant unnecessary tool access
- ❌ Write vague system prompts
- ❌ Skip testing

## Reference Files

| Reference | When to read |
| --------- | ------------ |
| `references/system-prompt-design.md` | Writing an agent's system prompt: the four patterns (Analysis, Generation, Validation, Orchestration), templates, writing style, common pitfalls, length guidelines, upstream prompt evolution |
| `references/triggering-examples.md` | Writing or debugging `description` `<example>` blocks: anatomy, four example types, multiple-examples strategy, template library, triggering-issue diagnosis |
| `references/agent-creation-system-prompt.md` | Using AI-assisted generation: the exact system prompt Claude Code uses, plus customization tips |
| `references/advanced-agent-fields.md` | Configuring maxTurns, memory, mcpServers, hooks, initialPrompt, omitClaudeMd, or autoCompactWindow; tools/model/mcpServers version behaviors; autonomous, background, or isolated execution; CLI/testing behaviors; agent teams |
| `references/permission-modes-rules.md` | Choosing a `permissionMode` or writing permission rules: all modes, specifier syntax, evaluation order, blocked categories, plugin-developer guidance |
| `references/orchestration-and-tools.md` | Designing agents that spawn or coordinate others: Agent tool notes, sub-agent nesting, SendUserFile, SendMessage "main", Workflow tool limits/effort/model override, browser file upload |
| `examples/agent-creation-prompt.md` | Step-by-step AI-assisted generation walkthrough with worked request→JSON→file examples |
| `examples/complete-agent-examples.md` | Copy a full, production-ready agent (code review, test generator, docs, security) or the complete frontmatter template; color/tool-set conventions |

## Utility Scripts

- **`scripts/create-agent-skeleton.sh`** — generate a new agent file with valid frontmatter, a placeholder example block, and a basic system-prompt structure
- **`scripts/validate-agent.sh`** — validate an agent file's frontmatter, required fields, formats, system-prompt length, and example blocks
- **`scripts/test-agent-trigger.sh`** — extract `<example>` blocks, parse triggering phrases, validate example formatting, and give manual testing guidance
