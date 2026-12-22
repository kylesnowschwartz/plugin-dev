
# Skill Development for Claude Code Plugins

This skill provides guidance for creating effective skills for Claude Code plugins.

## About Skills

Skills are modular, self-contained packages that extend Claude's capabilities by providing
specialized knowledge, workflows, and tools. Think of them as "onboarding guides" for specific
domains or tasks—they transform Claude from a general-purpose agent into a specialized agent
equipped with procedural knowledge that no model can fully possess.

### What Skills Provide

1. Specialized workflows - Multi-step procedures for specific domains
2. Tool integrations - Instructions for working with specific file formats or APIs
3. Domain expertise - Company-specific knowledge, schemas, business logic
4. Bundled resources - Scripts, references, and assets for complex and repetitive tasks
5. Visual output generation — Scripts that produce HTML/interactive visualizations

### Anatomy of a Skill

Every skill consists of a required SKILL.md file and optional bundled resources:

```
skill-name/
├── SKILL.md (required)
│   ├── YAML frontmatter metadata (required)
│   │   ├── name: (required)
│   │   └── description: (required)
│   └── Markdown instructions (required)
└── Bundled Resources (optional)
    ├── scripts/          - Executable code (Python/Bash/etc.)
    ├── references/       - Documentation intended to be loaded into context as needed
    └── assets/           - Files used in output (templates, icons, fonts, etc.)
```

- **scripts/** — Executable code for tasks needing deterministic reliability or repeatedly rewritten (e.g. `scripts/rotate_pdf.py`). Token efficient; may run without loading into context.
- **references/** — Documentation loaded as needed (e.g. `references/schema.md`, `references/api_docs.md`). If files are large (>10k words), include grep search patterns in SKILL.md. Avoid duplication: information lives in either SKILL.md or references, not both.
- **assets/** — Files used in the output Claude produces, not loaded into context (e.g. `assets/logo.png`, `assets/slides.pptx`).

Both skills and commands are invoked via the Skill tool and share the same underlying mechanism. Commands are essentially simple skills stored as single `.md` files without bundled resources. See `references/commands-vs-skills.md` for a comparison.

### Progressive Disclosure Design Principle

Skills use a three-level loading system to manage context efficiently:

1. **Metadata (name + description)** - Always in context (~100 words)
2. **SKILL.md body** - When skill triggers (<3k words)
3. **Bundled resources** - As needed by Claude (Unlimited\*)

\*Unlimited because scripts can be executed without reading into context window.

### What Goes Where

Apply these decision rules when splitting content across the skill (fuller guidance in `references/skill-creation-workflow.md`):

- **SKILL.md body** — Core concepts, essential procedures, quick-reference tables, pointers to bundled resources, and the most common use cases. Keep under 3,000 words, ideally 1,500-2,000.
- **references/** — Detailed patterns, comprehensive API docs, migration guides, edge cases, and extensive walkthroughs. Each file may be large (2,000-5,000+ words).
- **examples/** — Complete, runnable scripts, configuration files, and templates users can copy and adapt directly.
- **scripts/** — Executable validation, testing, parsing, and automation utilities. Should be executable and documented.

Reach for a **command** (single `.md` file) when a simple reusable prompt or dynamic-argument prompt is all that's needed; reach for a **skill** once validation scripts, reference documentation, working examples, or progressive disclosure are involved. Migrate a command to a skill when it grows complex — see `references/commands-vs-skills.md`.

## SKILL.md Frontmatter

The `name` and `description` in YAML frontmatter determine when Claude will use the skill. Be specific about what the skill does and when to use it. Use the third-person (e.g. "This skill should be used when..." instead of "Use this skill when...").

A strong description names concrete, quoted trigger phrases users would actually say:

```yaml
# Good — third person, specific quoted triggers
description: This skill should be used when the user asks to "create a hook", "add a PreToolUse hook", "validate tool use", or mentions hook events (PreToolUse, PostToolUse, Stop).

# Bad — vague, wrong person, no triggers
description: Provides hook guidance.
```

### Field Reference

Only `name` and `description` are required. Every optional field below is documented in full — with values, examples, comparison tables, and version notes — in `references/advanced-frontmatter.md`.

| Field | Required | Purpose |
| --- | --- | --- |
| `name` | Yes | Skill identifier (kebab-case, max 64 chars per the Agent Skills spec; Claude Code silently ignores a `name` over 256 chars, CC 2.1.292; a skill whose folder or file name has hidden, direction-changing, or blank-like characters, `<`, or `>` is not offered, and such a `name` is ignored, CC 2.1.299; names holding a Bamum letter are refused, CC 2.1.321) |
| `description` | Yes | When to use, third-person, with trigger phrases (< 1024 chars) |
| `allowed-tools` | No | Pre-approve tools to run without a permission prompt while active (not a restriction; see `disallowed-tools`) |
| `disallowed-tools` | No | Denylist tools to remove from the pool (CC 2.1.152) |
| `context` | No | `fork` runs the skill in a subagent, preserving main context |
| `agent` | No | Agent type handling the fork (`Explore`, `Plan`, `general-purpose`, custom); requires `context: fork` |
| `skills` | No | Load other same-plugin skills into the fork; requires `context: fork`. Subagents preload at most 32 listed skills (CC 2.1.295) |
| `background` | No | Default `true`; `false` keeps a forked skill in the conversation and makes the turn wait for its result. Requires `context: fork`. "Run in background" is offered in Desktop, cloud, and Remote Control sessions (CC 2.1.337) |
| `user-invocable` | No | `false` hides from the `/` menu (still auto-discoverable + Skill-tool callable) |
| `disable-model-invocation` | No | `true` blocks programmatic Skill-tool invocation (user-only) |
| `model` | No | Override model: `sonnet`, `opus`, `haiku`, `inherit` (default), or full ID |
| `hooks` | No | Scoped hooks, active only while loaded — all 35 events register, but a skill's lifetime means `PreToolUse`, `PostToolUse`, and `Stop` are the ones that fire, plus the skill's own `UserPromptSubmit` on prompts after the invoking one (CC 2.1.299) |
| `paths` | No | Glob patterns; skill loads only when working on matching files |
| `argument-hint` | No | Autocomplete hint text in the `/` menu (cosmetic) |

Frontmatter fields accept `kebab-case`, `snake_case`, and `camelCase` (CC 2.1.186); kebab-case is recommended. Plugin skills declared via `"skills": ["./"]` use the frontmatter `name` for invocation, not the directory basename (CC 2.1.94). Skills can be referenced in settings.json allow rules via `Skill(name)` syntax. A skill from a project or plugin does not load if its frontmatter is over 64 KB; `/status` names the file (CC 2.1.340). See `references/advanced-frontmatter.md` for all of the above plus visual-output-generator patterns.

## Skill Creation Process

To create a skill, follow these six steps. For detailed instructions on each step, plus the validation checklist, structure patterns, and best-practices summary, see `references/skill-creation-workflow.md`.

1. **Understand the Skill**: Gather concrete examples of how the skill will be used through user questions and feedback
2. **Plan Reusable Contents**: Analyze examples to identify what scripts, references, and assets would be helpful
3. **Create Structure**: Set up the skill directory with `mkdir -p skills/skill-name/{references,examples,scripts}`
4. **Edit the Skill**: Write SKILL.md with proper frontmatter and imperative-form body; create bundled resources
5. **Validate and Test**: Check structure, trigger phrases, writing style, and progressive disclosure (use the `skill-reviewer` agent)
6. **Iterate**: Improve based on real-world usage and feedback

### Key Writing Guidelines

- **Description**: Use third-person ("This skill should be used when...") with specific trigger phrases users would actually say, quoted. Avoid vague, second-person, or unquoted triggers.
- **Body**: Use imperative/infinitive form ("To create X, do Y"), not second person ("You should...")
- **Size**: Target 1,500-2,000 words (< 3k max); move detailed content to references/

For the generic (non-plugin) skill-creator methodology, including `init_skill.py` and `package_skill.py` scripts for standalone skills, see `references/skill-creator-original.md`.

### Visibility Budget

Skill descriptions share a character budget that scales at 1% of the active model's context window, so it differs by model; do not assume a fixed figure. The listing always contains every skill name, but when the descriptions overflow the budget Claude Code drops descriptions, **starting with the skills the user invokes least**, so a rarely used plugin skill can lose its description (and the trigger phrases in it) while staying invocable via `/skill-name`. Users can raise the budget with the `skillListingBudgetFraction` setting (for example `0.02` for 2%) or set a fixed character count with `SLASH_COMMAND_TOOL_CHAR_BUDGET`, and can free budget by setting other, non-plugin skills to `"name-only"` in `skillOverrides` so they list without a description (`skillOverrides` cannot be set on plugin skills; those are managed through `/plugin`). Each entry's combined `description` and `when_to_use` text is also capped at 1,536 characters (`skillListingMaxDescChars`). Keep descriptions concise, with the key trigger phrases first. See `references/advanced-frontmatter.md` for optimization strategies.

> **Two different orderings, do not conflate them.** Overflow drops (above) decide *which descriptions stay listed* when the budget runs out, by how often each skill is invoked. Name-shadowing precedence (below) decides *which skill wins* when two skills share a name.

## Dynamic Content

Skills support `$ARGUMENTS`/`$0` variable substitution (`$0` is the first argument, `$1` the second), `${CLAUDE_PLUGIN_ROOT}` and `${CLAUDE_SESSION_ID}` paths, and inline command injection via `` [BANG]`command` `` blocks. Organizations can disable inline shell execution. `$N` is one digit since CC 2.1.347 (use `$ARGUMENTS[10]` for the eleventh argument). For the full substitution list, the literal-`$` escape (CC 2.1.163), `disableSkillShellExecution` (CC 2.1.91; user settings win over the project's `.claude/settings.json` since CC 2.1.353), and headless `claude -p` behavior (CC 2.1.346, CC 2.1.348), see `references/skill-loading-and-runtime.md`.

## Loading, Precedence, and Runtime Behavior

Skill discovery, name-shadowing precedence (Enterprise > Personal > Project > Plugin — distinct from the overflow drop order above), nested and directory-scoped skills, the Invoke Skill tool, slash-skill stacking, the `skillOverrides` and `disableBundledSkills` settings, hot-reloading, `/skills` menu display, and behavior across compaction all live in `references/skill-loading-and-runtime.md`. Consult it when a skill won't trigger, when designing for shadowing/collisions, or when a user reports skills disabled by settings.

### Skill Location in Plugins

Plugin skills live in the plugin's `skills/` directory and are auto-discovered — no packaging or ZIP required; users get them when they install the plugin:

```
my-plugin/
├── .claude-plugin/
│   └── plugin.json
├── commands/
├── agents/
└── skills/
    └── my-skill/
        ├── SKILL.md
        ├── references/
        ├── examples/
        └── scripts/
```

Test locally with `claude --plugin-dir /path/to/plugin` and ask questions that should trigger the skill. Study plugin-dev's own skill (`skills/plugin-dev/SKILL.md`) as a best-practice example of structure: a lean topic index over reference files. Its `description` is a deliberate exception, not a template: it covers every Claude Code question, so it is written in the imperative and runs past the 1,024-character Agent Skills limit to keep its trigger rate up. Claude Code still loads it, cutting the listing at 1,536 characters (`skillListingMaxDescChars`). For an ordinary skill, follow the description rules above. Plugin-dev's topic reference directories (`../hook-development/`, `../agent-development/`, `../mcp-integration/`, `../plugin-settings/`, `../command-development/`, `../plugin-structure/`) are not separate skills (they have no SKILL.md) but show how to organize a skill's references and examples; details in `references/skill-creation-workflow.md`.

## Reference and Example Files

| Reference | When to read |
| --- | --- |
| `references/skill-creation-workflow.md` | Creating or iterating a plugin skill: full six-step workflow, writing-style guide, common mistakes, validation checklist, structure patterns (minimal/standard/complete), best-practices DO/DON'T, and study-these-skills list |
| `references/advanced-frontmatter.md` | Configuring any optional frontmatter field: `allowed-tools`, `disallowed-tools`, `context`/`agent`/`skills`, `user-invocable`, `disable-model-invocation`, `model`, `hooks`, `paths`, `argument-hint`, case acceptance, `Skill()` permission syntax, visibility budget, visual-output generators |
| `references/skill-loading-and-runtime.md` | Understanding how skills load, resolve, and behave at runtime: precedence, nested/scoped skills, Invoke Skill tool, slash-skill stacking, `skillOverrides`/`disableBundledSkills`, dynamic content, hot-reload, `/skills` menu, compaction |
| `references/commands-vs-skills.md` | Deciding between a command and a skill, or migrating a command that has grown complex into a skill |
| `references/skill-creator-original.md` | Building a standalone (non-plugin) skill with Anthropic's original skill-creator methodology, including `init_skill.py` and `package_skill.py` |
| `examples/minimal-skill.md` | Copying a bare-bones single-file SKILL.md (git-conventions example) |
| `examples/complete-skill.md` | Copying a full skill with references/, examples/, and scripts/ (API-testing example) |
| `examples/frontmatter-templates.md` | Copy-paste frontmatter for common patterns: strong triggers, read-only, multi-domain, security-focused, plugin-specific |
