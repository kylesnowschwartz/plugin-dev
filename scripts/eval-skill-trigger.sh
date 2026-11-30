#!/usr/bin/env bash
# Measures how often a skill loads for the prompts in evals/skill-trigger/.
#
# Usage: scripts/eval-skill-trigger.sh <plugin-dir> [skill-name] [--runs N]
#          [--case GLOB] [--out FILE.json] [-- extra plugin-eval flags]
#
# The suite lives outside the plugin so it never ships to plugin users. The
# script copies the plugin into a temporary directory, adds the suite as its
# evals/ directory, rewrites the graders for the requested skill name, runs
# `claude plugin eval --ablation none`, and prints the trigger rate per group:
#   trigger-*  prompts about Claude Code features; the skill must load
#   quiet-*    unrelated prompts sharing vocabulary; the skill must not load
#   scope-*    other harnesses and open standards; recorded, not scored
set -euo pipefail

usage() {
  sed -n '4,5p' "$0" | sed 's/^# //'
  exit 2
}

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
suite_dir="$repo_root/evals/skill-trigger"

[[ $# -ge 1 ]] || usage
plugin_dir="$1"
shift
skill_name="plugin-dev"
if [[ $# -gt 0 && "$1" != -* ]]; then
  skill_name="$1"
  shift
fi

runs=""
case_glob=""
out_file=""
extra=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --runs) runs="$2"; shift 2 ;;
    --case) case_glob="$2"; shift 2 ;;
    --out) out_file="$2"; shift 2 ;;
    --) shift; extra+=("$@"); break ;;
    -h|--help) usage ;;
    *) extra+=("$1"); shift ;;
  esac
done

[[ -f "$plugin_dir/.claude-plugin/plugin.json" ]] || {
  echo "error: $plugin_dir has no .claude-plugin/plugin.json" >&2
  exit 2
}
[[ "$skill_name" =~ ^[A-Za-z0-9_-]+$ ]] || {
  echo "error: skill name must match [A-Za-z0-9_-]+" >&2
  exit 2
}
command -v jq >/dev/null || { echo "error: jq is required" >&2; exit 2; }

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cp -R "$plugin_dir/." "$work/plugin"
rm -rf "$work/plugin/evals"
cp -R "$suite_dir" "$work/plugin/evals"
while IFS= read -r grader; do
  sed -i.bak "s/:)?plugin-dev\"/:)?${skill_name}\"/" "$grader"
  rm -f "$grader.bak"
done < <(find "$work/plugin/evals" -path '*/graders/*.md')

if [[ -z "$out_file" ]]; then
  mkdir -p "$repo_root/evals/results"
  out_file="$repo_root/evals/results/skill-trigger-$(date +%Y%m%dT%H%M%S).json"
fi

args=("$work/plugin" --ablation none --trust-plugin --no-publish)
[[ -n "$runs" ]] && args+=(--runs "$runs")
[[ -n "$case_glob" ]] && args+=(--case "$case_glob")
args+=("${extra[@]}" --json "$out_file")

status=0
claude plugin eval "${args[@]}" >&2 || status=$?
[[ -f "$out_file" ]] || { echo "error: no JSON written (exit $status)" >&2; exit "$status"; }

# One grader per case, so the case score is the fraction of runs that passed.
# trigger-* and scope-* pass when the skill loaded; quiet-* pass when it did not.
jq -r --arg skill "$skill_name" '
  def runs: (.arms.with | length);
  def loaded: (if (.name | startswith("quiet-"))
               then (1 - .aggregates.score) else .aggregates.score end) * runs | round;
  def group($p): [.cases[] | select(.name | startswith($p))];
  def line($p; $label):
    group($p) as $c
    | ($c | map(loaded) | add // 0) as $l
    | ($c | map(runs) | add // 0) as $t
    | "\($label)  loaded \($l)/\($t)" + (if $t > 0 then "  (\($l * 100 / $t | round)%)" else "" end);
  "skill: \($skill)  cost: $\(.costUsd // "?")  partial: \(.partial // false)",
  line("trigger-"; "trigger (must load)    "),
  line("quiet-";   "quiet (must not load)  "),
  line("scope-";   "scope (unscored)       "),
  "",
  "misses (case  loaded/runs):",
  ([.cases[]
    | select((.name | startswith("trigger-")) and loaded < runs)
    | {name, l: loaded, r: runs}]
   | sort_by(.l / .r) | .[] | "  \(.name)  \(.l)/\(.r)"),
  ([.cases[]
    | select((.name | startswith("quiet-")) and loaded > 0)
    | "  \(.name)  \(loaded)/\(runs)  (false load)"] | .[])
' "$out_file"
echo "json: $out_file" >&2
exit "$status"
