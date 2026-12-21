#!/usr/bin/env bash
# Extract machine-checkable facts about hooks, permission modes, and the plugin
# environment for the documentation drift guard to compare plugin-dev's docs
# against.
#
# The Claude Code binary holds compiled bytecode and string tables, not source
# text, so no fact can be read from code structure. Two sources remain:
#
#   - The type file (sdk.d.ts) of the @anthropic-ai/claude-agent-sdk npm
#     release whose package.json names the same Claude Code version as the
#     binary. It declares the hook events, the hook types, and the enums.
#   - Whole string literals in the binary, for wording the type file does not
#     carry.

set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: extract-cc-facts.sh [--binary PATH] [--sdk-types PATH] [--out PATH]

  --binary PATH     Claude Code executable to read (default: resolved `claude` on PATH)
  --sdk-types PATH  sdk.d.ts of the Agent SDK release that matches the binary
                    (default: downloaded from the npm registry)
  --out PATH        JSON destination (default: docs/claude-code-facts.json)

Exit 0 on success, 2 on a failed sanity check or missing tooling.
USAGE
}

die() {
  printf 'extract-cc-facts: %s\n' "$*" >&2
  exit 2
}

binary=""
sdk_types=""
# The default destination is the checked-in facts file, so it is anchored to
# the repository rather than to wherever the script was invoked from.
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
out="$REPO_ROOT/docs/claude-code-facts.json"

while [ $# -gt 0 ]; do
  case "$1" in
  --binary)
    [ $# -ge 2 ] || die "--binary needs a path"
    binary="$2"
    shift 2
    ;;
  --sdk-types)
    [ $# -ge 2 ] || die "--sdk-types needs a path"
    sdk_types="$2"
    shift 2
    ;;
  --out)
    [ $# -ge 2 ] || die "--out needs a path"
    out="$2"
    shift 2
    ;;
  -h | --help)
    usage
    exit 0
    ;;
  *) die "unknown argument: $1" ;;
  esac
done

for tool in jq python3; do
  command -v "$tool" >/dev/null 2>&1 || die "required tool not found: $tool"
done

if [ -z "$binary" ]; then
  claude_path="$(command -v claude || true)"
  [ -n "$claude_path" ] || die "no --binary given and no 'claude' on PATH"
  # The PATH entry is a launcher symlink; the executable lives in the versions dir.
  binary="$(readlink -f "$claude_path" 2>/dev/null || printf '%s' "$claude_path")"
fi
[ -f "$binary" ] || die "not a file: $binary"
[ -z "$sdk_types" ] || [ -f "$sdk_types" ] || die "not a file: $sdk_types"

version_line="$("$binary" --version 2>/dev/null || true)"
version="$(printf '%s\n' "$version_line" | head -n 1 | sed -nE 's/^[^0-9]*([0-9]+\.[0-9]+\.[0-9]+).*$/\1/p')"
[ -n "$version" ] || die "could not read a version from: $binary --version"

workdir="$(mktemp -d)"
cleanup() { rm -rf "$workdir"; }
trap cleanup EXIT

raw="$workdir/facts.raw.json"

python3 - "$binary" "$version" "$sdk_types" >"$raw" <<'PYTHON'
import base64
import hashlib
import io
import json
import re
import sys
import tarfile
import urllib.request

binary_path, version, sdk_types_path = sys.argv[1], sys.argv[2], sys.argv[3]

SDK_PACKAGE = "@anthropic-ai/claude-agent-sdk"
REGISTRY_URL = "https://registry.npmjs.org/" + SDK_PACKAGE
TYPES_MEMBER = "package/sdk.d.ts"


def die(message):
    sys.stderr.write("extract-cc-facts: %s\n" % message)
    sys.exit(2)


def fetch(url):
    try:
        with urllib.request.urlopen(url, timeout=120) as response:
            return response.read()
    except OSError as exc:
        die("download failed for %s: %s" % (url, exc))


def download_sdk_types():
    """sdk.d.ts from the Agent SDK release built for this Claude Code version.

    Each SDK release names its Claude Code version in package.json, so the
    match is read from the registry rather than guessed from version numbers.
    """
    try:
        releases = json.loads(fetch(REGISTRY_URL))["versions"]
    except (ValueError, KeyError) as exc:
        die("npm registry answer for %s is unusable: %r" % (SDK_PACKAGE, exc))
    matching = [r for r in releases.values() if r.get("claudeCodeVersion") == version]
    if not matching:
        die("no %s release names Claude Code %s in its package.json" % (SDK_PACKAGE, version))
    dist = matching[-1].get("dist") or {}
    tarball_url, integrity = dist.get("tarball"), dist.get("integrity", "")
    if not tarball_url or not integrity.startswith("sha512-"):
        die("%s %s has no tarball URL or sha512 integrity" % (SDK_PACKAGE, matching[-1].get("version")))
    tarball = fetch(tarball_url)
    digest = base64.b64encode(hashlib.sha512(tarball).digest()).decode()
    if digest != integrity[len("sha512-"):]:
        die("integrity mismatch for %s" % tarball_url)
    try:
        with tarfile.open(fileobj=io.BytesIO(tarball), mode="r:gz") as archive:
            member = archive.extractfile(TYPES_MEMBER)
            if member is None:
                raise KeyError(TYPES_MEMBER)
            return member.read().decode("utf-8")
    except (tarfile.TarError, KeyError, UnicodeDecodeError) as exc:
        die("could not read %s from %s: %r" % (TYPES_MEMBER, tarball_url, exc))


if sdk_types_path:
    with open(sdk_types_path, encoding="utf-8") as handle:
        types = handle.read()
else:
    types = download_sdk_types()

with open(binary_path, "rb") as handle:
    blob = handle.read()

problems = []

QUOTED = re.compile(r"'([^']+)'")


def sole(label, pattern, text=None):
    """The single match of pattern, or None with a problem recorded.

    More than one match means the anchor stopped being unique, and picking the
    first would quietly accept the wrong declaration.
    """
    found = re.findall(pattern, types if text is None else text)
    if len(found) != 1:
        problems.append("%s: expected exactly one declaration, found %d" % (label, len(found)))
        return None
    return found[0]


def members(label, pattern, text=None):
    declaration = sole(label, pattern, text)
    return QUOTED.findall(declaration) if declaration else []


def input_field_union(label, input_type, field):
    """The string-literal union of one field of a hook input type."""
    match = re.search(
        r"export declare type %s = BaseHookInput & \{(.*?)\n\};" % re.escape(input_type),
        types,
        re.DOTALL,
    )
    if not match:
        problems.append("%s: type %s not found" % (label, input_type))
        return []
    return members(label, r"\n\s+%s: ('[^;\n]+);" % re.escape(field), match.group(1))


# --- type file -------------------------------------------------------------
hook_events = members("hook_events", r"export declare const HOOK_EVENTS: readonly \[([^\]]+)\];")
session_end_reasons = members(
    "session_end_reasons", r"export declare const EXIT_REASONS: readonly \[([^\]]+)\];"
)
# The set is the fact, so the output is sorted.
permission_modes = sorted(
    members("permission_modes", r"export declare type PermissionMode = ([^;]+);")
)
session_start_sources = input_field_union("session_start_sources", "SessionStartHookInput", "source")
directory_added_sources = input_field_union(
    "directory_added_sources", "DirectoryAddedHookInput", "source"
)

# The configurable hook kinds are the `type` discriminators of the settings
# hook union, each introduced by a doc comment that ends in "hook type".
hook_types = []
for name in re.findall(r"\* [^\n]*hook type\s*\n\s*\*/\s*\n\s*type: '([a-z_]+)';", types):
    if name not in hook_types:
        hook_types.append(name)

# --- binary strings --------------------------------------------------------
# The runtime's own wording for a skipped mcp_tool hook. The event name is
# interpolated between two string pieces, so it is stored as `<event>` and the
# docs quote the same placeholder.
mcp_tool_unavailable_message = ""
skip_message = re.search(
    rb"(mcp_tool hooks are not available for the ')(' hook event \([A-Za-z ]+\))", blob
)
if skip_message:
    mcp_tool_unavailable_message = (
        skip_message.group(1) + b"<event>" + skip_message.group(2)
    ).decode("ascii")
else:
    problems.append("mcp_tool_unavailable_message: skip-message wording not found")

plugin_option_env_prefix = ""
option_prefixes = set(re.findall(rb"\$(CLAUDE_[A-Z_]+_)<KEY>", blob))
if len(option_prefixes) == 1:
    plugin_option_env_prefix = option_prefixes.pop().decode("ascii")
else:
    problems.append(
        "plugin_option_env_prefix: expected one '$<PREFIX><KEY>' marker, found %d"
        % len(option_prefixes)
    )

# --- sanity checks ---------------------------------------------------------
if not 30 <= len(hook_events) <= 60:
    problems.append("hook_events: %d events, expected between 30 and 60" % len(hook_events))
for required_event in ("PreToolUse", "Stop", "SessionStart"):
    if required_event not in hook_events:
        problems.append("hook_events: %s missing" % required_event)
if len(hook_types) < 3:
    problems.append("hook_types: found %d, expected at least 3" % len(hook_types))
if len(permission_modes) < 5:
    problems.append("permission_modes: %d modes, expected at least 5" % len(permission_modes))
for label, values, required in (
    ("session_start_sources", session_start_sources, "startup"),
    ("session_end_reasons", session_end_reasons, "logout"),
    ("directory_added_sources", directory_added_sources, "slash_command"),
):
    if required not in values:
        problems.append("%s: %r missing" % (label, required))
if mcp_tool_unavailable_message and "MCP" not in mcp_tool_unavailable_message:
    problems.append(
        "mcp_tool_unavailable_message: %r does not mention MCP" % mcp_tool_unavailable_message
    )

if problems:
    for problem in problems:
        sys.stderr.write("extract-cc-facts: %s\n" % problem)
    sys.exit(2)

json.dump(
    {
        "claude_code_version": version,
        "hook_events": hook_events,
        "hook_types": hook_types,
        "mcp_tool_unavailable_message": mcp_tool_unavailable_message,
        "permission_modes": permission_modes,
        "session_start_sources": session_start_sources,
        "session_end_reasons": session_end_reasons,
        "directory_added_sources": directory_added_sources,
        "plugin_option_env_prefix": plugin_option_env_prefix,
    },
    sys.stdout,
)
PYTHON

out_dir="$(dirname "$out")"
[ -d "$out_dir" ] || mkdir -p "$out_dir"
tmp_out="$(mktemp "$out_dir/.claude-code-facts.XXXXXX")"
jq -S . "$raw" >"$tmp_out" || {
  rm -f "$tmp_out"
  die "invalid JSON produced for: $out"
}
# mktemp creates the file 0600; the destination is a checked-in, world-readable
# document.
chmod 644 "$tmp_out"
mv "$tmp_out" "$out"
printf 'extract-cc-facts: wrote %s from Claude Code %s\n' "$out" "$version" >&2
