# Command Frontmatter Reference

Complete reference for YAML frontmatter fields in slash commands.

## Frontmatter Overview

YAML frontmatter is optional metadata at the start of command files:

```markdown
---
description: Brief description
allowed-tools: Read, Write
model: sonnet
argument-hint: [arg1] [arg2]
---

Command prompt content here...
```

All fields are optional. Commands work without any frontmatter.

**Size limit (CC 2.1.340):** a command, skill, or agent from a project or plugin does not load when the frontmatter at the top of its file is over 64 KB; `/status` names the file.

## Field Specifications

### description

**Type:** String
**Required:** No
**Default:** First line of command prompt
**Max Length:** ~60 characters recommended for `/help` display

**Purpose:** Describes what the command does, shown in `/help` output

**Examples:**

```yaml
description: Review code for security issues
```

```yaml
description: Deploy to staging environment
```

```yaml
description: Generate API documentation
```

**Best practices:**

- Keep under 60 characters for clean display
- Start with verb (Review, Deploy, Generate)
- Be specific about what command does
- Avoid redundant "command" or "slash command"

**Good:**

- ✅ "Review PR for code quality and security"
- ✅ "Deploy application to specified environment"
- ✅ "Generate comprehensive API documentation"

**Bad:**

- ❌ "This command reviews PRs" (unnecessary "This command")
- ❌ "Review" (too vague)
- ❌ "A command that reviews pull requests for code quality, security issues, and best practices" (too long)

### allowed-tools

**Type:** Comma-separated string
**Required:** No
**Default:** Inherits from conversation permissions

**Purpose:** Pre-approve tools so the command can use them without a permission prompt (does not restrict other tools; use `disallowed-tools` for that).

**Formats:**

**Single tool:**

```yaml
allowed-tools: Read
```

**Multiple tools (comma-separated):**

```yaml
allowed-tools: Read, Write, Edit
```

```yaml
allowed-tools: Read, Write, Bash(git *)
```

**Tool Patterns:**

**Specific tools:**

```yaml
allowed-tools: Read, Grep, Edit
```

**Bash with command filter:**

```yaml
allowed-tools: Bash(git *)           # Pre-approve git commands
allowed-tools: Bash(npm *)           # Pre-approve npm commands
allowed-tools: Bash(docker *)        # Pre-approve docker commands
```

These patterns pre-approve matching commands; they do not block other commands, which still go through the normal permission settings. Use `disallowed-tools` to remove tools.

**All tools (not recommended):**

```yaml
allowed-tools: "*"
```

**Managed `allowManagedPermissionRulesOnly` (CC 2.1.282):** under this managed setting, repository, user, and `--add-dir` commands (and skills, and skills-directory plugin manifests) no longer pre-approve their own tools through `allowed-tools`; their calls follow the managed permission rules. Since CC 2.1.284, plugins from marketplaces, claude.ai, and npm lose that pre-approval too; only plugins from an official Anthropic source, or a source that managed settings vouch for, keep it. Since CC 2.1.305, plugins that Claude Desktop mounts by path (host-delivered `--plugin-dir` plugins) lose it as well when the organization's managed settings set this. Deny and ask rules still apply to all of them.

**Plugins-only hooks policy (CC 2.1.304):** under a policy that allows hooks from plugins only, a skill used in the main conversation whose hooks are kept out also loses its `allowed-tools` pre-approval.

**Scoped to the invoking turn (CC 2.1.292):** a command's `allowed-tools` grant lasts for the turn that ran the command. Before CC 2.1.292, leaving auto mode or plan mode partway through that turn made the rule come back in a later turn.

**When to use:**

1. **Fewer prompts:** Pre-approve the safe operations the command needs

   ```yaml
   allowed-tools: Read, Grep # Run without prompting; other tools still follow permission settings
   ```

   This is not a security boundary: tools that are not listed remain callable. To make a command read-only, remove tools with `disallowed-tools`.

2. **Clarity:** Document required tools

   ```yaml
   allowed-tools: Bash(git *), Read
   ```

3. **Bash execution:** Enable bash command output
   ```yaml
   allowed-tools: Bash(git status *), Bash(git diff *)
   ```

**Best practices:**

- Pre-approve as narrowly as possible
- Use command filters for Bash (e.g., `git *` not `*`)
- Only specify when different from conversation permissions
- Document why specific tools are needed

**Bash cd+git Guidance (CC 2.1.113):** Never prepend `cd <current-directory>` to a `git` command. Git already operates on the current working tree, and the compound form (`cd /path && git status`) triggers an unnecessary permission prompt. Use git commands directly:

```bash
# Good - direct git command
git status

# Bad - compound form triggers permission prompt
cd /current/path && git status
```

### model

**Type:** String
**Required:** No
**Default:** Inherits from conversation
**Values:**

- Shorthand: `sonnet`, `opus`, `haiku`
- Full model ID: Format is `claude-<family>-<version>-<date>` (e.g., `claude-sonnet-4-5-20250929`)

Both formats are accepted. Shorthand names use the current default version of each model family. Since CC 2.1.354, `opus` is Claude Opus 5.6 and `sonnet` is Claude Sonnet 5.6 on most plans and providers.

**Shorthand names on third-party providers (CC 2.1.354):** on Amazon Bedrock, Google Cloud's Agent Platform, and Microsoft Foundry, a command's `opus`, `sonnet`, or `haiku` uses the session's version of that family. When `availableModels` or the organization allows only an older version, `opus` and `sonnet` resolve to the newest permitted version; before CC 2.1.354 the command used the session's model instead.

**One turn only:** the override lasts for the turn that runs the command. Before CC 2.1.354, a session could stay on the command's model after it was moved to the background or continued with `--continue` or `--resume`.

> **Note:** Anthropic releases new model versions periodically. For current model IDs, consult [Claude Models Overview](https://platform.claude.com/docs/en/about-claude/models/overview). Prefer shorthand names unless you need a specific version.

**Purpose:** Specify which Claude model executes the command

**Examples:**

```yaml
model: haiku # Fast, efficient for simple tasks
```

```yaml
model: sonnet # Balanced performance
```

```yaml
model: opus # Maximum capability for complex tasks
```

**When to use:**

**Use `haiku` for:**

- Simple, formulaic commands
- Fast execution needed
- Low complexity tasks
- Frequent invocations

```yaml
---
description: Format code file
model: haiku
---
```

**Use `sonnet` for:**

- Standard commands (default)
- Balanced speed/quality
- Most common use cases

```yaml
---
description: Review code changes
model: sonnet
---
```

**Use `opus` for:**

- Complex analysis
- Architectural decisions
- Deep code understanding
- Critical tasks

```yaml
---
description: Analyze system architecture
model: opus
---
```

**Best practices:**

- Omit unless specific need
- Use `haiku` for speed when possible
- Reserve `opus` for genuinely complex tasks
- Test with different models to find right balance

### argument-hint

**Type:** String
**Required:** No
**Default:** None

**Purpose:** Document expected arguments for users and autocomplete

**Format:**

```yaml
argument-hint: [arg1] [arg2] [optional-arg]
```

**Examples:**

**Single argument:**

```yaml
argument-hint: [pr-number]
```

**Multiple required arguments:**

```yaml
argument-hint: [environment] [version]
```

**Optional arguments:**

```yaml
argument-hint: [file-path] [options]
```

**Descriptive names:**

```yaml
argument-hint: [source-branch] [target-branch] [commit-message]
```

**Best practices:**

- Use square brackets `[]` for each argument
- Use descriptive names (not `arg1`, `arg2`)
- Indicate optional vs required in description
- Match order to positional arguments in command
- Keep concise but clear

**Examples by pattern:**

**Simple command:**

```yaml
---
description: Fix issue by number
argument-hint: [issue-number]
---
Fix issue #$0...
```

**Multi-argument:**

```yaml
---
description: Deploy to environment
argument-hint: [app-name] [environment] [version]
---

Deploy $0 to $1 using version $2...
```

**With options:**

```yaml
---
description: Run tests with options
argument-hint: [test-pattern] [options]
---

Run tests matching $0 with options: $1
```

### disallowed-tools

**Type:** Comma-separated string or YAML list
**Required:** No
**Default:** None (no tools blocked)

**Purpose:** Remove specific tools from Claude's available pool while command runs

**Formats:**

```yaml
disallowed-tools: AskUserQuestion, WebSearch
```

Or as a list:

```yaml
disallowed-tools:
  - AskUserQuestion
  - WebSearch
```

**Use cases:**

- **Autonomous commands:** Block `AskUserQuestion` for background execution
- **Offline workflows:** Block `WebSearch` and `WebFetch`
- **Safety constraints:** Block `Bash` for read-only analysis commands

**Comparison with allowed-tools:**

| Field              | Approach     | Use When                                                                      |
| ------------------ | ------------ | ----------------------------------------------------------------------------- |
| `allowed-tools`    | Pre-approval | Listed tools should run without a prompt (unlisted tools stay callable)       |
| `disallowed-tools` | Denylist     | Specific tools must be removed from the pool (the only way to restrict tools) |

The two fields do different jobs and can be combined: `allowed-tools` pre-approves tools, `disallowed-tools` removes them. Do not list the same tool in both.

The restriction clears when the user sends their next message.

> **CC 2.1.152:** Added `disallowed-tools` frontmatter field for skills and commands.

### disable-model-invocation

**Type:** Boolean
**Required:** No
**Default:** false

**Purpose:** Prevent Skill tool from programmatically invoking command

**Examples:**

```yaml
disable-model-invocation: true
```

**When to use:**

1. **Manual-only commands:** Commands requiring user judgment

   ```yaml
   ---
   description: Approve deployment to production
   disable-model-invocation: true
   ---
   ```

2. **Destructive operations:** Commands with irreversible effects

   ```yaml
   ---
   description: Delete all test data
   disable-model-invocation: true
   ---
   ```

3. **Interactive workflows:** Commands needing user input
   ```yaml
   ---
   description: Walk through setup wizard
   disable-model-invocation: true
   ---
   ```

**Default behavior (false):**

- Command available to Skill tool
- Claude can invoke programmatically
- Still available for manual invocation

**When true:**

- Command only invokable by user typing `/command`
- Not available to Skill tool
- Safer for sensitive operations

**Best practices:**

- Use sparingly (limits Claude's autonomy)
- Document why in command comments
- Consider if command should exist if always manual

## Complete Examples

### Minimal Command

No frontmatter needed:

```markdown
Review this code for common issues and suggest improvements.
```

### Simple Command

Just description:

```markdown
---
description: Review code for issues
---

Review this code for common issues and suggest improvements.
```

### Standard Command

Description and tools:

```markdown
---
description: Review Git changes
allowed-tools: Bash(git *), Read
---

Current changes: `git diff --name-only`

Review each changed file for:

- Code quality
- Potential bugs
- Best practices
```

### Complex Command

All common fields:

```markdown
---
description: Deploy application to environment
argument-hint: [app-name] [environment] [version]
allowed-tools: Bash(kubectl *), Bash(helm *), Read
model: sonnet
---

Deploy $0 to $1 environment using version $2

Pre-deployment checks:

- Verify $1 configuration
- Check cluster status: `kubectl cluster-info`
- Validate version $2 exists

Proceed with deployment following deployment runbook.
```

### Manual-Only Command

Restricted invocation:

```markdown
---
description: Approve production deployment
argument-hint: [deployment-id]
disable-model-invocation: true
allowed-tools: Bash(gh *)
---

<!--
MANUAL APPROVAL REQUIRED
This command requires human judgment and cannot be automated.
-->

Review deployment $0 for production approval:

Deployment details: `gh api /deployments/$0`

Verify:

- All tests passed
- Security scan clean
- Stakeholder approval
- Rollback plan ready

Type "APPROVED" to confirm deployment.
```

## Validation

### Common Errors

**Invalid YAML syntax:**

```yaml
---
description: Missing quote
allowed-tools: Read, Write
model: sonnet
--- # ❌ Missing closing quote above
```

**Fix:** Validate YAML syntax

**Windows line endings with an unquoted colon or glob (fixed in CC 2.1.333):** Before CC 2.1.333, a command, skill, agent, rule, or output style saved with CRLF line endings ignored its whole frontmatter when a value held an unquoted colon or glob, so `description`, `allowed-tools`, and the rest silently did not apply.

**Fix:** Save the file with LF line endings, or quote values that contain `:` or glob characters, for users on older versions.

**Incorrect tool specification:**

```yaml
allowed-tools: Bash # ❌ Missing command filter
```

**Fix:** Use `Bash(git *)` format

**Invalid model name:**

```yaml
model: gpt4 # ❌ Not a valid Claude model
```

**Fix:** Use shorthand (`sonnet`, `opus`, `haiku`) or full model ID (see [Claude Models Overview](https://platform.claude.com/docs/en/about-claude/models/overview))

### Validation Checklist

Before committing command:

- [ ] YAML syntax valid (no errors)
- [ ] Description under 60 characters
- [ ] allowed-tools uses proper format
- [ ] model is valid value if specified
- [ ] argument-hint matches positional arguments
- [ ] disable-model-invocation used appropriately

## Best Practices Summary

1. **Start minimal:** Add frontmatter only when needed
2. **Document arguments:** Always use argument-hint with arguments
3. **Pre-approve narrowly:** List only the tools the command needs in `allowed-tools`; use `disallowed-tools` to remove tools.
4. **Choose right model:** Use haiku for speed, opus for complexity
5. **Manual-only sparingly:** Only use disable-model-invocation when necessary
6. **Clear descriptions:** Make commands discoverable in `/help`
7. **Test thoroughly:** Verify frontmatter works as expected
