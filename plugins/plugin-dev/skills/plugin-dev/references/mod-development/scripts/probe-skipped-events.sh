#!/bin/bash
# Skipped-Event Probe
# Reports which mod events reach a user-installed mod on this machine, and
# which ones an organization's mod passes on past it.
#
# Writes throwaway mods to a temporary folder, runs one short headless
# session with them, and prints the events in groups: ran, skipped, not
# loaded, and did not fire.

set -euo pipefail

MODEL="haiku"
KEEP=0

show_usage() {
  echo "Usage: $0 [options]"
  echo ""
  echo "Options:"
  echo "  -h, --help       Show this help message"
  echo "  -m, --model NAME Model for the headless session (default: haiku)"
  echo "  -k, --keep       Keep the temporary folder (mods, markers, debug log)"
  echo ""
  echo "Runs one short headless Claude Code session, which uses the account's"
  echo "normal model usage. Each probed event gets a mod of its own, with one"
  echo "hook that writes a marker file and passes the event on unchanged."
  echo ""
  echo "Groups in the output:"
  echo "  Ran           the hook ran (a marker file exists)"
  echo "  Skipped       the debug log says another mod passed the event on past the hook"
  echo "  Not loaded    this build refused the hook, so nothing is known"
  echo "  Did not fire  none of the above happened in this session, so nothing is known"
  echo ""
  echo "Exit codes: 0 the probe finished, 1 the probe could not give a result, 2 usage error"
  exit 0
}

while [ $# -gt 0 ]; do
  case "$1" in
  -h | --help) show_usage ;;
  -m | --model)
    [ $# -ge 2 ] || {
      echo "Error: $1 needs a model name" >&2
      exit 2
    }
    MODEL="$2"
    shift 2
    ;;
  -k | --keep)
    KEEP=1
    shift
    ;;
  *)
    echo "Error: unknown option: $1 (see --help)" >&2
    exit 2
    ;;
  esac
done

command -v claude >/dev/null 2>&1 || {
  echo "Error: the claude command is not on PATH" >&2
  exit 1
}

EVENTS="
classic.SessionStart
classic.UserPromptSubmit
classic.PreToolUse
classic.PostToolUse
classic.SubagentStart
classic.SubagentStop
classic.Stop
classic.SessionEnd
prompt.submit
prompt.mention
prompt.section
prompt.context
prompt.compose
prompt.attachment
session.start
session.state
session.measure
session.receive
session.send
session.compact
session.stop
session.end
turn.start
turn.complete
tool.describe
tool.call
tool.check
tool.run
agent.offer
agent.spawn
agent.report
"

# session.append is skipped by door.
DOORS="prompt command response tool-result tool-message delivery attachment hook-context note compaction notice queue"

# The assignment stands alone so that a failed mktemp stops the script.
WORK_RAW="$(mktemp -d "${TMPDIR:-/tmp}/skip-probe.XXXXXX")"
case "$WORK_RAW" in
*/skip-probe.??????) ;;
*)
  echo "Error: could not make a temporary folder" >&2
  exit 1
  ;;
esac
# The physical path: Claude Code reports and writes paths with symlinks resolved.
WORK="$(cd "$WORK_RAW" && pwd -P)"

cleanup() {
  if [ "$KEEP" -eq 1 ]; then
    echo ""
    echo "Kept: $WORK"
    return
  fi
  case "$WORK" in
  */skip-probe.??????) rm -rf "$WORK" ;;
  esac
}
trap cleanup EXIT

MODS="$WORK/mods"
PROJECT="$WORK/project"
# Markers go inside the session's working folder, where a mod may write.
OUT="$PROJECT/probe-markers"
LOG="$WORK/debug.log"
TABLE="$WORK/hooks.tsv"
mkdir -p "$MODS" "$OUT"
echo "A note for the probe session." >"$PROJECT/note.txt"

# One mod per hook. Claude Code refuses a whole hooks module over one event
# name it does not know, and its debug log names the mod and the event but
# not the door, so the mod name is what identifies a hook.
# on() needs a string literal event name and an inline function literal, so
# each hook is written out in full.
hook_n=0
write_mod() {
  local event="$1" matcher="$2" label="$3" name dir
  hook_n=$((hook_n + 1))
  name="skip-probe-$hook_n"
  dir="$MODS/$name"
  mkdir -p "$dir/.claude-plugin" "$dir/hooks"
  printf '{ "name": "%s", "version": "0.0.1", "description": "Records whether %s reaches a user mod." }\n' "$name" "$label" >"$dir/.claude-plugin/plugin.json"
  printf '{ "modules": ["./register.ts"] }\n' >"$dir/hooks/hooks.json"
  printf "export function register(on: any) {\n  on('%s', %sasync (\$: any, e: any, next: any) => { await \$.fs.write('%s/%s', '1').catch(() => {}); return next(e) })\n}\n" \
    "$event" "$matcher" "$OUT" "$name" >"$dir/hooks/register.ts"
  printf '%s\t%s\t%s\n' "$name" "$event" "$label" >>"$TABLE"
}

for event in $EVENTS; do
  write_mod "$event" "" "$event"
done
for door in $DOORS; do
  write_mod "session.append" "{ door: '$door' }, " "session.append (door $door)"
done

PROMPT="Read @note.txt. Then do these three steps in order. 1: run the command 'echo probe' with the Bash tool. 2: start one subagent with the Agent tool and tell it to reply with the single word done. 3: reply with the single word done."

VERSION="$(claude --version 2>/dev/null | head -1)"
echo "Running one headless session ($VERSION, model $MODEL)..."

SESSION_STATUS=0
(cd "$PROJECT" && claude -p "$PROMPT" --model "$MODEL" --plugin-dir "$MODS" \
  --debug-file "$LOG" --allowedTools "Bash(echo:*)" --no-session-persistence \
  >"$WORK/session.out" 2>"$WORK/session.err") || SESSION_STATUS=$?

[ -f "$LOG" ] || : >"$LOG"

# "<mod>: <event> bypassed by <other mod> (tier user)..." lines, one per skip,
# and "hooks module <mod>@inline failed to load" lines, one per refused mod.
# grep exits 1 when no line matches, which is the normal result.
SKIP_LINES="$(grep -oE 'skip-probe-[0-9]+: [A-Za-z.]+ bypassed by [^ ]+' "$LOG" | sort -u || true)"
REFUSED="$(grep -oE 'hooks module skip-probe-[0-9]+@[a-z]+ failed to load' "$LOG" | grep -oE 'skip-probe-[0-9]+' | sort -u || true)"

ran="" skipped="" refused="" silent="" both="" skippers=""
ran_n=0 skipped_n=0 refused_n=0 silent_n=0

while IFS="$(printf '\t')" read -r name event label; do
  did_run=0
  if [ -e "$OUT/$name" ]; then did_run=1; fi
  by="$(printf '%s\n' "$SKIP_LINES" | awk -v p="$name: $event bypassed by " 'index($0, p) == 1 { print substr($0, length(p) + 1); exit }')"
  if [ -n "$by" ]; then
    skipped="$skipped  $label  (by $by)"$'\n'
    skipped_n=$((skipped_n + 1))
    skippers="$skippers$by"$'\n'
    if [ "$did_run" -eq 1 ]; then both="$both  $label"$'\n'; fi
  elif [ "$did_run" -eq 1 ]; then
    ran="$ran  $label"$'\n'
    ran_n=$((ran_n + 1))
  elif printf '%s\n' "$REFUSED" | grep -qx "$name"; then
    refused="$refused  $label"$'\n'
    refused_n=$((refused_n + 1))
  else
    silent="$silent  $label"$'\n'
    silent_n=$((silent_n + 1))
  fi
done <"$TABLE"

if [ "$ran_n" -eq 0 ] && [ "$skipped_n" -eq 0 ]; then
  echo "Error: no probe hook ran and none was skipped, so the probe gives no result." >&2
  echo "The session exit status was $SESSION_STATUS, and this build refused $refused_n of $hook_n probe mods." >&2
  echo "The session's error output:" >&2
  head -20 "$WORK/session.err" >&2
  echo "Run again with --keep and read the debug log in the folder it prints." >&2
  exit 1
fi

MANAGED=""
for path in "/Library/Application Support/ClaudeCode/managed-settings.json" \
  "/etc/claude-code/managed-settings.json" \
  "/c/Program Files/ClaudeCode/managed-settings.json"; do
  if [ -f "$path" ]; then MANAGED="$path"; fi
done

echo ""
echo "Claude Code:            $VERSION"
if [ "$skipped_n" -gt 0 ]; then
  echo "Mod that skips events:  $(printf '%s' "$skippers" | sort -u | paste -sd ' ' -)"
else
  echo "Mod that skips events:  none seen"
fi
if [ -n "$MANAGED" ]; then
  echo "Managed settings file:  $MANAGED"
else
  echo "Managed settings file:  none found (an organization's mod can be active without one)"
fi
if [ "$SESSION_STATUS" -ne 0 ]; then
  echo "Session:                exit status $SESSION_STATUS; the groups below can be incomplete"
fi

echo ""
if [ "$ran_n" -eq 0 ]; then
  echo "Ran (0): no marker file was written. Hooks that ran can be missing here,"
  echo "for example when a policy denies the probe's file writes. Do not read the"
  echo "\"Did not fire\" group as a result."
else
  echo "Ran ($ran_n): the hook of a user mod ran."
  printf '%s' "$ran"
fi

echo ""
if [ "$skipped_n" -eq 0 ]; then
  echo "Skipped (0): nothing was skipped. No other mod passed an event on past the probe's hooks."
else
  echo "Skipped ($skipped_n): another mod passed the event on past the hook of a user mod."
  printf '%s' "$skipped"
fi

if [ "$refused_n" -gt 0 ]; then
  echo ""
  echo "Not loaded ($refused_n): this build refused the hook (it can lack the event), so nothing is known."
  printf '%s' "$refused"
fi

echo ""
echo "Did not fire ($silent_n): the session never raised these, so nothing is known about them."
printf '%s' "$silent"

if [ -n "$both" ]; then
  echo ""
  echo "Ran at least once and skipped at least once (listed under Skipped):"
  printf '%s' "$both"
fi
