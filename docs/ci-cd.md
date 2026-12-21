# CI/CD Workflows

Documentation for GitHub Actions workflows, labels, and templates.

## PR Workflows

| Workflow                   | Trigger                        | Purpose                     |
| -------------------------- | ------------------------------ | --------------------------- |
| `links.yml`                | `**.md` changed                | Check for broken links      |
| `component-validation.yml` | Plugin components changed      | Validate plugin components  |
| `doc-drift.yml`            | Plugin docs, scripts, `.github`, or version files changed | Check docs against the installed CC binary |
| `version-check.yml`        | Version files changed          | Ensure version consistency  |
| `validate-workflows.yml`   | `.github/workflows/**` changed | Lint GitHub Actions         |
| `yaml-lint.yml`            | `.github/workflows/**` changed | Lint YAML files             |

## Scheduled Workflows

| Workflow            | Schedule     | Purpose                                       |
| ------------------- | ------------ | --------------------------------------------- |
| `upstream-sync.yml` | Every 3 days | Sync plugin-dev docs with Claude Code releases |

The `upstream-sync.yml` job reads the newest version heading from the upstream
Claude Code changelog and installs exactly that CLI release before the agent run,
falling back to `latest` only when that build is not downloadable yet. It then
extracts ground truth from the installed binary into `docs/claude-code-facts.json`,
refreshes the vendored mod reference with `scripts/sync-mod-api.sh`, and writes
`.agent-history/drift-report.txt`. The agent reads both artifacts as
Stage 0 of the sync pipeline, and the changelog range it audits never extends past
the version the facts file records, so `Last audited:` never names a release whose
binary the run did not inspect. See [Documentation Drift Guard](#documentation-drift-guard).

`.agent-history/` is scratch space for the pipeline — the drift report, the drift
run's stderr, and the change manifest live there and are inputs to the run, not
deliverables. The directory is git-ignored, and the sync's release step stages with
`git add -A -- plugins docs CLAUDE.md CHANGELOG.md .claude-plugin`, so those
artifacts stay out of the pull request while files Stage 3 newly creates stay in.

Every run branches fresh from main after Stage 0, because Stage 0 rewrites
`docs/claude-code-facts.json` in the working tree and the drift report it produces
describes main. A run with any changelog content branches as
`claude/upstream-sync-<date>`; a run whose changelog range is empty is a drift-only
run and branches as `claude/doc-drift-<date>` with the pull request title
`docs: fix documentation drift (<date>)`. CI appends the workflow run id to the
branch name so two runs on the same day never collide on one branch.

The job's time limit is 120 minutes. A full sync with a changelog range runs the
five agent stages in sequence and takes about an hour. The orchestrator's turn
limit is 150 of its own assistant messages; subagent turns do not count. Every
stage after Stage 0 runs in a subagent, so the count stays flat regardless of
how many manifest items a release range produces.

The housekeeping step runs last and treats those two prefixes as separate buckets,
keeping the newest open pull request in each and closing the older ones in the same
bucket as superseded. Open sync pull requests all audit forward from the same
merged baseline, so the newest covers the rest; drift findings are deterministic
and recur on every run from the same main baseline, so the newest drift pull
request carries the older ones' findings too.

## Other Workflows

- `claude.yml` - On-demand `@claude` in issues/PRs
- `sync-labels.yml` - Synchronizes repository labels

## Documentation Drift Guard

The plugin's reference docs describe Claude Code's runtime behavior. Two scripts
keep those claims tied to the release itself rather than to the changelog, so a
fact that was wrong from the start, or that changed upstream without a changelog
line, is still caught.

| Script                        | Reads                   | Writes                        |
| ----------------------------- | ----------------------- | ----------------------------- |
| `scripts/extract-cc-facts.sh` | The Claude Code binary's strings, and the type file of the Agent SDK npm release built for the same version | `docs/claude-code-facts.json` |
| `scripts/sync-mod-api.sh`     | The built-in `plugin-authoring` skill, loaded in a one-turn headless session | `references/mod-development/vendor/` |
| `scripts/check-doc-drift.sh`  | The facts file and docs | One `DRIFT` line per finding on stdout, a run summary on stderr |

The binary holds compiled bytecode, so the facts are limited to what a
published type or a whole string states: the hook events, the hook types, the
permission modes, the session start sources, the session end reasons, the
directory-added sources, the wording of the skipped `mcp_tool` hook message, and
the plugin option variable prefix. The facts do not say which hook types each
event accepts, which events refuse HTTP hooks, or which fields a `userConfig`
option takes. For hook types per event, the drift check holds the event
sections, the prose counts, and the validator script to the Types column of the
Hook Events Reference table. `userConfig` examples are checked by
`claude plugin validate`. The `doc-drift-auditor` agent and the changelog stages
cover the rest.

```bash
# Ground truth from the installed CLI
scripts/extract-cc-facts.sh --out docs/claude-code-facts.json

# Refresh the vendored mod reference from the same CLI (one model call)
scripts/sync-mod-api.sh

# Compare the shipped docs against it
scripts/check-doc-drift.sh

# Without a Claude Code CLI: skips checks G and H, the two that shell out to it
scripts/check-doc-drift.sh --skip-validate
```

Findings go to stdout, one `DRIFT <check> <file>:<line> <message>` line each; the
run summary goes to stderr. Redirecting stdout to a file gives a report of findings
and nothing else. Use `--skip-validate` only where no `claude` CLI is available —
it drops the manifest checks, so the drift report is incomplete.

`sync-mod-api.sh` loads the skill in an empty temp folder, so it needs a Claude
Code login; `upstream-sync.yml` passes it `CLAUDE_CODE_OAUTH_TOKEN`. It copies the
skill's examples, `reference.md`, and `types/claude-code.d.ts`, and reads the
skill's main text from the session transcript, with placeholders for the text that
differs per session. It exits 1 when the skill did not load or its copy is
incomplete. The other drift checks skip the vendor folder, because it holds
upstream's text. Check O of `check-doc-drift.sh` reports a vendored copy older than
`claude_code_version` in the facts file. A newer copy passes, because
`doc-drift.yml` installs the facts file's release.

`extract-cc-facts.sh` exits 2 and writes nothing when a sanity check fails.
`check-doc-drift.sh` exits 0 when clean, 1 when it finds drift, and 2 when a check
could not run, printing an `ERROR` line on stderr for each one. Both workflows
capture that stderr to a file — `.agent-history/drift-errors.txt` in
`upstream-sync.yml`, `drift-errors.txt` in `doc-drift.yml` — echo it into the step
summary and the job log, and fail the job on exit 2, so a check that silently
stopped running cannot pass as a clean report.

When the ground-truth step in `upstream-sync.yml` fails, the next step opens one
GitHub issue titled "Upstream sync: ground-truth step failing", or rewrites its
body and adds a comment if it is already open. The issue names the tool that
failed and its exit code, the CLI version, the run link, and the error lines from
`.agent-history/extract-errors.txt`, `.agent-history/sync-mod-api-errors.txt`, or
`.agent-history/drift-errors.txt`. The next
run whose ground-truth step succeeds closes it. The reporting step never changes
the job's result; if it cannot reach GitHub it posts a warning instead.

Both feed the upstream sync pipeline in
`.claude/skills/update-from-upstream/SKILL.md`:

- **Stage 0 (ground truth)** runs all three scripts. A diff in the vendored mod
  reference is not a signal: the folder changes with every release and rides along
  with the next sync that has real content. A diff in
  `docs/claude-code-facts.json` outside the `claude_code_version` key is an upstream
  change signal on its own, and each `DRIFT` line becomes a manifest item. Every
  consumer reads `git diff -I '"claude_code_version"' docs/claude-code-facts.json`:
  the key names the binary the facts came from, and `upstream-sync.yml` installs the
  latest CLI on every run, so on its own it would open a content-free pull request
  every three days. A version-only change is committed alongside the next sync that
  has real content.
- **Stage 1b (doc drift audit)** dispatches the `doc-drift-auditor` agent for the
  contradictions a script cannot detect: the same fact stated two ways, claims a
  sibling file refutes, terminology drift.
- **Stage 4** fails the review on any `DRIFT` line and on a stale facts file. That
  staleness check does include `claude_code_version`: the committed facts must match
  the binary they were read from.

`doc-drift.yml` runs the deterministic half on every pull request that touches the
plugin docs, the facts file, the scripts, or the `.github` tree that check E reads
and check J sweeps for denylisted names. It installs the Claude Code release that
`claude_code_version` in `docs/claude-code-facts.json` names, extracts facts from
that binary into `/tmp/facts.json`, and runs
`scripts/check-doc-drift.sh --facts /tmp/facts.json`, so the docs are judged
against the release they claim to describe and checks G and H run. The gate does
not install `latest`: that would fail every pull request the moment upstream ships
a release, until the sync caught up, and finding new releases is the sync's job.
Both workflows open with a
preflight step that walks `jq` and `python3` one at a time and fails
naming the first tool it cannot find; `upstream-sync.yml` also installs ripgrep,
which the runner image does not carry and the pipeline's agents sweep the docs
tree with.

A final step compares `/tmp/facts.json` with the checked-in
`docs/claude-code-facts.json`. Both come from the same release, so any difference
means the extractor changed without the file being regenerated, or the file was
hand-edited; the step fails and names the regenerate command. When the pinned
release was not downloadable and `latest` stood in, the comparison is skipped.

## Labels

Issues and PRs use a structured labeling system defined in `.github/labels.yml`:

| Category  | Format        | Examples                                                                                      |
| --------- | ------------- | --------------------------------------------------------------------------------------------- |
| Component | `component:*` | `component:skill`, `component:agent`, `component:hook`, `component:command`, `component:docs` |
| Priority  | `priority:*`  | `priority:critical`, `priority:high`, `priority:medium`, `priority:low`                       |
| Status    | `status:*`    | `status:blocked`, `status:in-progress`, `status:needs-review`                                 |
| Effort    | `effort:*`    | `effort:small` (<1h), `effort:medium` (1-4h), `effort:large` (>4h)                            |

## Issue & PR Templates

The repository includes templates in `.github/`:

**Issue Templates** (4 types):

- `bug_report.yml` - Bug reports with reproduction steps
- `feature_request.yml` - Feature requests with use cases
- `documentation.yml` - Documentation improvements
- `question.yml` - Questions and discussions

**Pull Request Template**: Component-specific checklists with validation requirements.
