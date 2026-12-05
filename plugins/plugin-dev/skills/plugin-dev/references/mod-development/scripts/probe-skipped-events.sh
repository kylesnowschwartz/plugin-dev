#!/bin/bash
# Skipped-Event Probe
# Reports which mod events reach a user-installed mod on this machine, and
# which ones an organization's mod passes on past it.
#
# Writes throwaway mods to a temporary folder, runs one short headless
# session with them, and prints three groups: events that ran, events that
# were skipped, and events that did not fire in the session.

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
  echo "normal model usage. Each probed event gets a hook that writes a marker"
  echo "file and passes the event on unchanged."
  echo ""
  echo "Groups in the output:"
  echo "  Ran           the hook ran (a marker file exists)"
  echo "  Skipped       the debug log says another mod passed the event on past the hook"
  echo "  Did not fire  neither happened in this session, so nothing is known"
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

# Events with one hook each, all in the mod "skip-probe".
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

# session.append is skipped by door, and the debug log names the mod but not
# the door. Each door gets a mod of its own, so the mod name gives the door.
DOORS="prompt command response tool-result tool-message delivery attachment hook-context note compaction notice queue"

# The physical path: Claude Code reports and writes paths with symlinks resolved.
WORK="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/skip-probe.XXXXXX")" && pwd -P)"
cleanup() {
  if [ "$KEEP" -eq 1 ]; then
    echo ""
    echo "Kept: $WORK"
  else
    rm -rf "$WORK"
  fi
}
trap cleanup EXIT

MODS="$WORK/mods"
OUT="$WORK/out"
PROJECT="$WORK/project"
LOG="$WORK/debug.log"
mkdir -p "$OUT" "$PROJECT"
echo "A note for the probe session." >"$PROJECT/note.txt"

# write_mod <mod name> : reads "event<TAB>matcher<TAB>marker" lines on stdin.
# on() needs a string literal event name and an inline function literal, so
# each hook is written out in full.
write_mod() {
  local name="$1" dir="$MODS/$1" event matcher marker
  mkdir -p "$dir/.claude-plugin" "$dir/hooks"
  printf '{ "name": "%s", "version": "0.0.1", "description": "Records which events reach a user mod." }\n' "$name" >"$dir/.claude-plugin/plugin.json"
  printf '{ "modules": ["./register.ts"] }\n' >"$dir/hooks/hooks.json"
  {
    echo "export function register(on: any) {"
    while IFS="$(printf '\t')" read -r event matcher marker; do
      [ -n "$event" ] || continue
      if [ "$matcher" = "-" ]; then
        printf "  on('%s', async (\$: any, e: any, next: any) => { await \$.fs.write('%s/%s', '1').catch(() => {}); return next(e) })\n" "$event" "$OUT" "$marker"
      else
        printf "  on('%s', %s, async (\$: any, e: any, next: any) => { await \$.fs.write('%s/%s', '1').catch(() => {}); return next(e) })\n" "$event" "$matcher" "$OUT" "$marker"
      fi
    done
    echo "}"
  } >"$dir/hooks/register.ts"
}

for event in $EVENTS; do
  printf '%s\t-\t%s\n' "$event" "$event"
done | write_mod "skip-probe"

for door in $DOORS; do
  printf "session.append\t{ door: '%s' }\tsession.append@%s\n" "$door" "$door" | write_mod "skip-probe-door-$door"
done

PROMPT="Read @note.txt. Then do these three steps in order. 1: run the command 'echo probe' with the Bash tool. 2: start one subagent with the Agent tool and tell it to reply with the single word done. 3: reply with the single word done."

VERSION="$(claude --version 2>/dev/null | head -1)"
echo "Running one headless session ($VERSION, model $MODEL)..."

SESSION_STATUS=0
(cd "$PROJECT" && claude -p "$PROMPT" --model "$MODEL" --plugin-dir "$MODS" \
  --debug-file "$LOG" --allowedTools "Bash(echo:*)" --no-session-persistence \
  >"$WORK/session.out" 2>"$WORK/session.err") || SESSION_STATUS=$?

[ -f "$LOG" ] || : >"$LOG"

# "<mod>: <event> bypassed by <other mod> (tier user)..." lines, one per skip.
# grep exits 1 when no line matches, which is the normal result on a machine
# where nothing is skipped.
SKIP_LINES="$(grep -oE 'skip-probe[a-z-]*: [A-Za-z.]+ bypassed by [^ ]+' "$LOG" | sort -u || true)"

ran="" skipped="" silent="" both=""
ran_n=0 skipped_n=0 silent_n=0

# classify <label shown> <marker file name> <mod name> <event name>
classify() {
  local label="$1" marker="$2" mod="$3" event="$4" by="" did_run=0
  if [ -e "$OUT/$marker" ]; then did_run=1; fi
  by="$(printf '%s\n' "$SKIP_LINES" | awk -v p="$mod: $event bypassed by " 'index($0, p) == 1 { print substr($0, length(p) + 1); exit }')"
  if [ -n "$by" ]; then
    skipped="$skipped  $label  (by $by)"$'\n'
    skipped_n=$((skipped_n + 1))
    if [ "$did_run" -eq 1 ]; then both="$both  $label"$'\n'; fi
  elif [ "$did_run" -eq 1 ]; then
    ran="$ran  $label"$'\n'
    ran_n=$((ran_n + 1))
  else
    silent="$silent  $label"$'\n'
    silent_n=$((silent_n + 1))
  fi
}

for event in $EVENTS; do
  classify "$event" "$event" "skip-probe" "$event"
done
for door in $DOORS; do
  classify "session.append (door $door)" "session.append@$door" "skip-probe-door-$door" "session.append"
done

if [ "$ran_n" -eq 0 ] && [ "$skipped_n" -eq 0 ]; then
  echo "Error: no probe hook ran and none was skipped, so the probe mods did not load." >&2
  echo "The session exit status was $SESSION_STATUS. Its error output:" >&2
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
echo "Claude Code:       $VERSION"
if [ -n "$MANAGED" ]; then
  echo "Managed settings:  $MANAGED"
else
  echo "Managed settings:  no file found"
fi
[ "$SESSION_STATUS" -eq 0 ] || echo "Session:           exit status $SESSION_STATUS; the groups below can be incomplete"

echo ""
echo "Ran ($ran_n): the hook of a user mod ran."
printf '%s' "$ran"

echo ""
if [ "$skipped_n" -eq 0 ]; then
  echo "Skipped (0): nothing was skipped. No other mod passed an event on past the probe's hooks."
else
  echo "Skipped ($skipped_n): another mod passed the event on past the hook of a user mod."
  printf '%s' "$skipped"
fi

echo ""
echo "Did not fire ($silent_n): the session never raised these, so nothing is known about them."
printf '%s' "$silent"

if [ -n "$both" ]; then
  echo ""
  echo "Ran at least once and skipped at least once (listed under Skipped):"
  printf '%s' "$both"
fi
