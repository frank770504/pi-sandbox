#!/usr/bin/env bash
# test-claude.sh — exercise the opt-in Claude installer in isolated homes.
# Uses a CLI shim; never authenticates or contacts Anthropic/TypeSafe.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

PASS=0
FAIL=0
pass() { PASS=$((PASS + 1)); printf '  ok   %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf '  FAIL %s\n' "$1"; }
expect() { local label="$1"; shift; if "$@"; then pass "$label"; else fail "$label"; fi; }

FAKE_BIN="$TMP/bin"
mkdir -p "$FAKE_BIN"
cat > "$FAKE_BIN/claude" <<'FAKE_CLAUDE'
#!/usr/bin/env bash
set -euo pipefail
case "${1:-}" in
  --version)
    echo '2.1.333 (Claude Code)'
    ;;
  doctor)
    echo "${CLAUDE_DOCTOR_OUTPUT:-Claude Code configuration looks valid.}"
    ;;
  mcp)
    if [ "${2:-}" = list ]; then
      echo 'No MCP servers configured.'
    elif [ "${2:-}" = add ]; then
      printf '%s\n' "${@:3}" >> "${CLAUDE_TEST_LOG:?}"
    else
      echo 'unsupported fake MCP command' >&2
      exit 2
    fi
    ;;
  *)
    echo 'unsupported fake Claude command' >&2
    exit 2
    ;;
esac
FAKE_CLAUDE
chmod +x "$FAKE_BIN/claude"

HOME_TEST="$TMP/home"
CLAUDE_TEST_DIR="$HOME_TEST/.claude"
mkdir -p "$CLAUDE_TEST_DIR"
printf '%s\n' '{"theme":"light","customSetting":{"keep":true},"permissions":{"allow":["Bash(git status)"],"deny":["Bash(sudo *)"]}}' > "$CLAUDE_TEST_DIR/settings.json"

run_installer() {
  env HOME="$HOME_TEST" CLAUDE_CONFIG_DIR="$CLAUDE_TEST_DIR" PATH="$FAKE_BIN:$PATH" \
    bash "$REPO_ROOT/install.sh" --claude --no-external "$@"
}

printf '== install into temporary home ==\n'
run_installer >/dev/null
expect 'managed Claude instructions installed' test -f "$CLAUDE_TEST_DIR/CLAUDE.md"
expect 'managed Claude keybindings installed' test -f "$CLAUDE_TEST_DIR/keybindings.json"
expect 'Claude scroll keybindings use one-line and half-page parity' python3 - "$CLAUDE_TEST_DIR/keybindings.json" <<'PY'
import json, sys
bindings = json.load(open(sys.argv[1], encoding="utf-8"))["bindings"]
scroll = next(b["bindings"] for b in bindings if b["context"] == "Scroll")
assert scroll["alt+j"] == "scroll:lineDown"
assert scroll["alt+k"] == "scroll:lineUp"
assert scroll["alt+u"] == "scroll:halfPageUp"
assert scroll["alt+e"] == "scroll:halfPageDown"
assert scroll["alt+g"] == "scroll:top"
assert scroll["ctrl+end"] == "scroll:bottom"
PY
expect 'managed statusline installed' test -f "$CLAUDE_TEST_DIR/statusline.py"
expect 'common skills link to repo sources' test -L "$CLAUDE_TEST_DIR/skills/coding-style"
expect 'pre-existing settings backup created' bash -c 'compgen -G "$1/settings.json.bak.*" >/dev/null' _ "$CLAUDE_TEST_DIR"

python3 - "$CLAUDE_TEST_DIR/settings.json" <<'PY'
import json
import sys
settings = json.load(open(sys.argv[1], encoding="utf-8"))
assert settings["theme"] == "dark"
assert settings["editorMode"] == "vim"
assert settings["customSetting"] == {"keep": True}
assert "Bash(git status)" in settings["permissions"]["allow"]
assert len(settings["permissions"]["deny"]) == 7
assert "Bash(*)" not in settings["permissions"]["allow"]
assert settings["statusLine"]["type"] == "command"
PY
expect 'settings merge preserves user data and adds managed values' [ "$?" -eq 0 ]

env HOME="$HOME_TEST" CLAUDE_CONFIG_DIR="$CLAUDE_TEST_DIR" PATH="$FAKE_BIN:$PATH" \
  bash "$REPO_ROOT/tools/install/verify.sh" --claude-only --no-external >/dev/null
expect 'Claude verifier accepts the isolated setup' [ "$?" -eq 0 ]

env HOME="$HOME_TEST" CLAUDE_CONFIG_DIR="$CLAUDE_TEST_DIR" PATH="$FAKE_BIN:$PATH" \
  bash "$REPO_ROOT/tools/install/install-claude.sh" --check --no-external >/dev/null
expect 'check mode accepts installed state' [ "$?" -eq 0 ]

if env HOME="$HOME_TEST" CLAUDE_CONFIG_DIR="$CLAUDE_TEST_DIR" PATH="$FAKE_BIN:$PATH" \
  CLAUDE_DOCTOR_OUTPUT='Unknown settings key was rejected' \
  bash "$REPO_ROOT/tools/install/verify.sh" --claude-only --no-external >/dev/null 2>&1; then
  fail 'verifier rejects Claude-reported invalid settings'
else
  pass 'verifier rejects Claude-reported invalid settings'
fi

printf '\n== repeat install ==\n'
backups_before="$(find "$CLAUDE_TEST_DIR" -maxdepth 1 -name 'settings.json.bak.*' | wc -l | tr -d ' ')"
run_installer >/dev/null
backups_after="$(find "$CLAUDE_TEST_DIR" -maxdepth 1 -name 'settings.json.bak.*' | wc -l | tr -d ' ')"
expect 'repeat install creates no extra settings backup' [ "$backups_before" = "$backups_after" ]

printf '\n== dry-run ==\n'
DRY_HOME="$TMP/dry-home"
env HOME="$DRY_HOME" CLAUDE_CONFIG_DIR="$DRY_HOME/.claude" PATH="$FAKE_BIN:$PATH" \
  bash "$REPO_ROOT/tools/install/install-claude.sh" --dry-run --no-external >/dev/null
expect 'dry-run leaves Claude config absent' [ ! -e "$DRY_HOME/.claude/settings.json" ]

printf '\n== preserve conflicting instructions ==\n'
CONFLICT_HOME="$TMP/conflict-home"
mkdir -p "$CONFLICT_HOME/.claude"
printf 'user-owned instruction\n' > "$CONFLICT_HOME/.claude/CLAUDE.md"
if env HOME="$CONFLICT_HOME" CLAUDE_CONFIG_DIR="$CONFLICT_HOME/.claude" PATH="$FAKE_BIN:$PATH" \
  bash "$REPO_ROOT/tools/install/install-claude.sh" --no-external >/dev/null 2>&1; then
  fail 'conflicting CLAUDE.md is refused'
else
  pass 'conflicting CLAUDE.md is refused'
fi
expect 'conflicting instructions remain unchanged' grep -q 'user-owned instruction' "$CONFLICT_HOME/.claude/CLAUDE.md"
expect 'preflight prevents partial settings install' test ! -e "$CONFLICT_HOME/.claude/settings.json"

printf '\n== reject invalid settings without modifying them ==\n'
INVALID_HOME="$TMP/invalid-home"
mkdir -p "$INVALID_HOME/.claude"
printf 'not-json\n' > "$INVALID_HOME/.claude/settings.json"
if env HOME="$INVALID_HOME" CLAUDE_CONFIG_DIR="$INVALID_HOME/.claude" PATH="$FAKE_BIN:$PATH" \
  bash "$REPO_ROOT/tools/install/install-claude.sh" --no-external >/dev/null 2>&1; then
  fail 'invalid settings JSON is rejected'
else
  pass 'invalid settings JSON is rejected'
fi
expect 'invalid settings remain byte-for-byte unchanged' grep -qx 'not-json' "$INVALID_HOME/.claude/settings.json"
expect 'invalid settings preflight creates no instructions' test ! -e "$INVALID_HOME/.claude/CLAUDE.md"

printf '\n== statusline fixture ==\n'
STATUS="$(printf '%s\n' '{"model":{"display_name":"Claude Test"},"workspace":{"current_dir":"/tmp/sample-project"},"context_window":{"used_percentage":37}}' | python3 "$REPO_ROOT/config/claude/statusline.py")"
expect 'statusline renders model, project, and context' [ "$STATUS" = 'Claude Test | sample-project | 37% context' ]

if [ -f "$REPO_ROOT/tools/antigravity/jev-mcp/dist/index.js" ]; then
  printf '\n== opt-in Jev registration uses only a key-file path ==\n'
  JEV_HOME="$TMP/jev-home"
  mkdir -p "$JEV_HOME/.config/typesafe"
  printf '%s\n' 'sk-placeholder' > "$JEV_HOME/.config/typesafe/jev_api_key"
  chmod 600 "$JEV_HOME/.config/typesafe/jev_api_key"
  JEV_CLAUDE_DIR="$JEV_HOME/.claude"
  JEV_LOG="$TMP/claude-mcp-args.log"
  env HOME="$JEV_HOME" CLAUDE_CONFIG_DIR="$JEV_CLAUDE_DIR" CLAUDE_TEST_LOG="$JEV_LOG" PATH="$FAKE_BIN:$PATH" \
    bash "$REPO_ROOT/tools/install/install-claude.sh" --with-jev --no-external >/dev/null
  expect 'optional Jev skill installed' test -L "$JEV_CLAUDE_DIR/skills/jev-development"
  expect 'MCP registration stores the key-file path' grep -Fq "TYPESAFE_API_KEY_FILE=$JEV_HOME/.config/typesafe/jev_api_key" "$JEV_LOG"
  if grep -Fq 'sk-placeholder' "$JEV_LOG"; then
    fail 'MCP registration does not expose key contents'
  else
    pass 'MCP registration does not expose key contents'
  fi
else
  printf '\n== opt-in Jev registration ==\n  skipped: adapter build artifact is absent\n'
fi

printf '\npassed: %d, failed: %d\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
