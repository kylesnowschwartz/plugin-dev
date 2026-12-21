# CLAUDE.md

Guidance for Claude Code working in this repository.

## What This Is

Plugin marketplace containing the **plugin-dev** plugin - a toolkit for developing Claude Code plugins. The shipped plugin provides 1 consolidated skill, 3 agents, and 1 hook (a PreToolUse guard that reminds Claude to load the plugin-dev skill when reading from `~/.claude/plugins`). Maintainer-only upstream-sync tooling (1 skill + 5 agents) lives in this repo's `.claude/`, not the plugin.

**Version**: v0.61.0 | [CHANGELOG.md](CHANGELOG.md)

## MCP Tool Requirements (CRITICAL)

**Cost tiers**: FREE (Serena, rg) → PAID (Morph ~$0.8-1.2/1M tokens) → AVOID (built-in Grep/Edit)

### Search (prefer in order)

| Tool                              | Cost | Use When                               |
| --------------------------------- | ---- | -------------------------------------- |
| Serena `find_symbol`              | FREE | Know the symbol name                   |
| Serena `find_referencing_symbols` | FREE | Find all usages of a symbol            |
| Serena `get_symbols_overview`     | FREE | Understand file structure              |
| `rg "pattern"`                    | FREE | Regex/text patterns (not symbol-based) |
| Morph `warpgrep_codebase_search`  | PAID | Semantic/fuzzy queries (last resort)   |

### Edit (prefer in order)

| Tool                         | Cost  | Use When                           |
| ---------------------------- | ----- | ---------------------------------- |
| Serena `replace_symbol_body` | FREE  | Replacing entire methods/functions |
| Serena `insert_after_symbol` | FREE  | Adding new code after a symbol     |
| Morph `edit_file`            | PAID  | Partial edits, non-LSP files       |
| Built-in `Edit`              | AVOID | Fallback only                      |

> **FREE tools first. Morph costs real money. Built-in Edit only as last resort.**

## Critical: Two-Level Architecture

This repo has TWO `.claude-plugin/` directories:

| Level  | Path                                             | Purpose              |
| ------ | ------------------------------------------------ | -------------------- |
| Root   | `/.claude-plugin/marketplace.json`               | Marketplace manifest |
| Plugin | `/plugins/plugin-dev/.claude-plugin/plugin.json` | Plugin manifest      |

**Testing**: `claude --plugin-dir plugins/plugin-dev` (NOT root)

## Essential Commands

```bash
# Test plugin locally
claude --plugin-dir plugins/plugin-dev

# Lint shell scripts
shellcheck plugins/plugin-dev/skills/*/scripts/*.sh

# Lint YAML files
uvx yamllint .github/workflows/

# Refresh ground truth from the installed Claude Code CLI
scripts/extract-cc-facts.sh --out docs/claude-code-facts.json

# Check the shipped docs against that ground truth
scripts/check-doc-drift.sh

# Measure how often the skill loads (suite: evals/skill-trigger/, not shipped; about $0.09 per run)
scripts/eval-skill-trigger.sh plugins/plugin-dev --runs 2 --case 'trigger-*' -- --concurrency 6 --max-cost-usd 8
scripts/eval-skill-trigger.sh plugins/plugin-dev --runs 1 --case 'quiet-*' -- --concurrency 6 --max-cost-usd 2
```

## Key Conventions

- **Paths**: Use `${CLAUDE_PLUGIN_ROOT}` for portable paths
- **Skills**: Progressive disclosure (SKILL.md + references/ + examples/)
- **Descriptions**: Third-person ("This skill should be used when...")
- **Versions**: Sync across plugin.json, marketplace.json, CLAUDE.md

## `[BANG]` Placeholder Rule

Inline bash execution (`!` + backtick) inside fenced code blocks can execute during skill load ([Claude Code #12781](https://github.com/anthropics/claude-code/issues/12781)). Documentation that shows those patterns uses `[BANG]` instead of `!`. Do NOT "fix" `[BANG]` back to `!`. Audit with:

```bash
rg '!`' plugins/plugin-dev/skills/ --glob '*.md' | rg -v '\[BANG\]'
```

## On-Demand Documentation

| Topic                   | File                                                                 |
| ----------------------- | -------------------------------------------------------------------- |
| Version releases        | [docs/release-procedure.md](docs/release-procedure.md)               |
| CI/CD workflows         | [docs/ci-cd.md](docs/ci-cd.md)                                       |
| Upstream compatibility  | [docs/claude-code-compatibility.md](docs/claude-code-compatibility.md) |

## Quick Fixes

| Problem              | Solution                           |
| -------------------- | ---------------------------------- |
| Plugin not loading   | Use `plugins/plugin-dev`, not root |
| Skill not triggering | Add trigger phrases to description |

## Validation Agents

- **plugin-validator**: Validates plugin structure and manifests
- **skill-reviewer**: Reviews skill quality and triggering
- **agent-creator**: Generates agents from descriptions

## Upstream Sync (maintainer-only, repo `.claude/`)

These components are **not** part of the shipped plugin. They live in this repo's
`.claude/` so they are discovered when running Claude Code in the repo (local dev
and the `upstream-sync.yml` CI workflow, via the Agent SDK's `project` setting
source) but never installed for plugin users. The CI workflow reads the
orchestration file directly rather than invoking it as a plugin skill.

- **`.claude/skills/update-from-upstream/SKILL.md`**: Orchestration that syncs plugin-dev docs with Claude Code releases
- **`.claude/agents/changelog-differ.md`**: Discovers upstream changes (Stage 1)
- **`.claude/agents/doc-drift-auditor.md`**: Sweeps the shipped docs for contradictions and stale claims (Stage 1b)
- **`.claude/agents/update-manifest-verifier.md`**: Validates change manifest (Stage 2)
- **`.claude/agents/update-applier.md`**: Applies the verified manifest to the shipped docs and metadata (Stage 3)
- **`.claude/agents/update-reviewer.md`**: Verifies applied updates (Stage 4)

The drift guard scripts live at the repo root and are maintainer tooling too:

- **`scripts/extract-cc-facts.sh`**: Reads hook, permission, and plugin environment facts from the Claude Code binary's strings and the matching Agent SDK type file into `docs/claude-code-facts.json` (Stage 0)
- **`scripts/sync-mod-api.sh`**: Refreshes the vendored mod reference (`references/mod-development/vendor/`) by loading the built-in `plugin-authoring` skill in a one-turn headless session (Stage 0)
- **`scripts/check-doc-drift.sh`**: Compares the shipped docs against that facts file, one `DRIFT` line per finding (Stage 0, Stage 4, and `doc-drift.yml` on pull requests)
