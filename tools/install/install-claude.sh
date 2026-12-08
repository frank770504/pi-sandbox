#!/usr/bin/env bash
# install-claude.sh — install the opt-in, repo-managed Claude Code configuration.
#
# Usage:
#   install-claude.sh [--dry-run] [--check] [--no-external] [--with-jev]
#
# Authentication is never configured. Jev/MCP is manual and opt-in.

set -euo pipefail

DRY_RUN=0
CHECK=0
NO_EXTERNAL=0
WITH_JEV=0
CHANGES=0

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    --check) CHECK=1 ;;
    --no-external) NO_EXTERNAL=1 ;;
    --with-jev) WITH_JEV=1 ;;
    -h|--help)
      printf '%s\n' \
        'Usage: install-claude.sh [--dry-run] [--check] [--no-external] [--with-jev]' \
        '  --dry-run      preview changes without writing' \
        '  --check        report drift without writing' \
        '  --no-external  skip the pinned code-review skill' \
        '  --with-jev     manually register the Jev MCP server and skill'
      exit 0
      ;;
    *) printf '[error] install-claude: unknown option: %s\n' "$arg" >&2; exit 2 ;;
  esac
done

if [ "$DRY_RUN" = 1 ] && [ "$CHECK" = 1 ]; then
  echo '[error] install-claude: --dry-run and --check cannot be combined' >&2
  exit 2
fi

INSTALL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
REPO_ROOT="$(cd "$INSTALL_DIR/../.." && pwd -P)"
# shellcheck source=/dev/null
. "$INSTALL_DIR/lib.sh"

require_cmd claude
require_cmd python3

CLAUDE_HOME="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
case "$CLAUDE_HOME" in
  '~') CLAUDE_HOME="$HOME" ;;
  '~/'*) CLAUDE_HOME="$HOME/${CLAUDE_HOME#\~/}" ;;
esac
case "$CLAUDE_HOME" in
  /*) ;;
  *) CLAUDE_HOME="$PWD/$CLAUDE_HOME" ;;
esac

VERSION_OUTPUT="$(claude --version 2>&1)" || die "could not query Claude Code version"
VERSION_OK="$(python3 - "$VERSION_OUTPUT" <<'PY'
import re
import sys
match = re.search(r"(?<!\d)(\d+)\.(\d+)\.(\d+)", sys.argv[1])
version = tuple(map(int, match.groups())) if match else (0, 0, 0)
print("yes" if version >= (2, 1, 281) else "no")
PY
)"
[ "$VERSION_OK" = yes ] || die "Claude Code 2.1.281 or newer is required; found: $VERSION_OUTPUT"

CLAUDE_SOURCE="$REPO_ROOT/config/claude"
SETTINGS_SOURCE="$CLAUDE_SOURCE/settings.template.json"
SETTINGS_TARGET="$CLAUDE_HOME/settings.json"
INSTRUCTIONS_SOURCE="$CLAUDE_SOURCE/CLAUDE.md"
INSTRUCTIONS_TARGET="$CLAUDE_HOME/CLAUDE.md"
KEYBINDINGS_SOURCE="$CLAUDE_SOURCE/keybindings.json"
KEYBINDINGS_TARGET="$CLAUDE_HOME/keybindings.json"
STATUSLINE_SOURCE="$CLAUDE_SOURCE/statusline.py"
STATUSLINE_TARGET="$CLAUDE_HOME/statusline.py"

same_link() {
  local target="$1" source="$2"
  [ -L "$target" ] && [ "$(readlink -f "$target" 2>/dev/null || true)" = "$(readlink -f "$source" 2>/dev/null || true)" ]
}

same_file() {
  local source="$1" target="$2"
  [ -f "$target" ] && [ ! -L "$target" ] && cmp -s "$source" "$target"
}

preflight_source_target() {
  local source="$1" target="$2" label="$3"
  if [ -e "$target" ] || [ -L "$target" ]; then
    if same_link "$target" "$source" || same_file "$source" "$target"; then
      return 0
    fi
    die "preserving conflicting $label at $target; review it before installing"
  fi
}

install_managed_copy() {
  local source="$1" target="$2" mode="$3" label="$4"
  if same_link "$target" "$source" || same_file "$source" "$target"; then
    info "unchanged: $label"
    return 0
  fi
  install_copy "$source" "$target" "$mode" "$label"
}

preflight_settings() {
  python3 - "$SETTINGS_SOURCE" "$SETTINGS_TARGET" <<'PY'
import json
import pathlib
import sys

source = json.loads(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))
target = pathlib.Path(sys.argv[2])
if not target.exists():
    raise SystemExit(0)
try:
    current = json.loads(target.read_text(encoding="utf-8"))
except (OSError, json.JSONDecodeError) as exc:
    print(f"install-claude: refusing invalid settings JSON ({type(exc).__name__})", file=sys.stderr)
    raise SystemExit(1)
if not isinstance(current, dict):
    print("install-claude: refusing settings JSON that is not an object", file=sys.stderr)
    raise SystemExit(1)
for key in ("theme", "editorMode"):
    if key in current and not isinstance(current[key], str):
        print(f"install-claude: refusing unexpected type for managed key {key}", file=sys.stderr)
        raise SystemExit(1)
permissions = current.get("permissions")
if "permissions" in current and not isinstance(permissions, dict):
    print("install-claude: refusing unexpected type for permissions", file=sys.stderr)
    raise SystemExit(1)
if isinstance(permissions, dict) and "deny" in permissions and not isinstance(permissions["deny"], list):
    print("install-claude: refusing unexpected type for permissions.deny", file=sys.stderr)
    raise SystemExit(1)
status_line = current.get("statusLine")
if "statusLine" in current and status_line != source["statusLine"]:
    print("install-claude: preserving an existing custom statusLine; review it before installing", file=sys.stderr)
    raise SystemExit(1)
PY
}

review_skill_source() {
  local row name url commit clone_rel subdir pi_link agy_link clone_dir origin head
  row="$(awk -F '\t' '$1 == "code-review-skill" { print; exit }' "$REPO_ROOT/tools/skills.lock")"
  [ -n "$row" ] || return 1
  IFS=$'\t' read -r name url commit clone_rel subdir pi_link agy_link <<< "$row"
  clone_dir="$(expand_home "$clone_rel")"
  if [ -n "${PI_SANDBOX_SKILLS_ROOT:-}" ]; then
    clone_dir="$(expand_home "$PI_SANDBOX_SKILLS_ROOT")/$(basename "$clone_dir")"
  fi
  [ -d "$clone_dir/.git" ] || return 1
  origin="$(git -C "$clone_dir" remote get-url origin 2>/dev/null || true)"
  head="$(git -C "$clone_dir" rev-parse HEAD 2>/dev/null || true)"
  if [ "$origin" != "$url" ] || [ "$head" != "$commit" ]; then
    echo "install-claude: pinned code-review skill clone has an unexpected origin or commit" >&2
    return 2
  fi
  if [ -n "$(git -C "$clone_dir" status --porcelain 2>/dev/null)" ]; then
    echo "install-claude: refusing dirty pinned code-review skill clone" >&2
    return 2
  fi
  if [ "$subdir" = "." ]; then printf '%s\n' "$clone_dir"; else printf '%s\n' "$clone_dir/$subdir"; fi
}

if [ -L "$SETTINGS_TARGET" ]; then
  die "preserving symlinked Claude settings at $SETTINGS_TARGET; review it before installing"
fi
preflight_settings || die "settings preflight failed; no files changed"
preflight_source_target "$INSTRUCTIONS_SOURCE" "$INSTRUCTIONS_TARGET" "Claude instructions"
preflight_source_target "$STATUSLINE_SOURCE" "$STATUSLINE_TARGET" "Claude status line"
if [ -e "$KEYBINDINGS_TARGET" ] || [ -L "$KEYBINDINGS_TARGET" ]; then
  same_link "$KEYBINDINGS_TARGET" "$KEYBINDINGS_SOURCE" || same_file "$KEYBINDINGS_SOURCE" "$KEYBINDINGS_TARGET" || die "preserving conflicting Claude keybindings at $KEYBINDINGS_TARGET; review before installing"
fi

for skill in catch-up-project grill-me coding-style; do
  preflight_source_target "$REPO_ROOT/skills/common/$skill" "$CLAUDE_HOME/skills/$skill" "Claude skill $skill"
done

REVIEW_SOURCE=""
if [ "$NO_EXTERNAL" != 1 ]; then
  if REVIEW_SOURCE="$(review_skill_source)"; then
    [ -f "$REVIEW_SOURCE/SKILL.md" ] || die "pinned code-review skill is missing SKILL.md"
    preflight_source_target "$REVIEW_SOURCE" "$CLAUDE_HOME/skills/code-review-skill" "Claude code-review skill"
  else
    review_status=$?
    if [ "$review_status" -eq 1 ]; then
      warn "pinned code-review skill clone unavailable; skipping optional external skill"
    else
      die "could not verify the pinned code-review skill clone"
    fi
  fi
fi

JEV_SKILL_SOURCE="$CLAUDE_SOURCE/skills/jev-development"
if [ "$WITH_JEV" = 1 ]; then
  MCP_ENTRY="$REPO_ROOT/tools/antigravity/jev-mcp/dist/index.js"
  KEY_FILE="$HOME/.config/typesafe/jev_api_key"
  [ -f "$MCP_ENTRY" ] || die "Jev MCP adapter is not built: $MCP_ENTRY"
  [ -f "$KEY_FILE" ] || die "--with-jev requires the protected TypeSafe key file; its contents are never read"
  python3 - "$KEY_FILE" <<'PY'
import os
import pathlib
import stat
import sys
path = pathlib.Path(sys.argv[1])
info = path.stat()
if not stat.S_ISREG(info.st_mode) or info.st_uid != os.getuid() or stat.S_IMODE(info.st_mode) & 0o077:
    print("install-claude: TypeSafe key file must be a regular owner-owned file with owner-only permissions", file=sys.stderr)
    raise SystemExit(1)
PY
  preflight_source_target "$JEV_SKILL_SOURCE" "$CLAUDE_HOME/skills/jev-development" "Claude Jev skill"
  MCP_LIST="$(claude mcp list 2>/dev/null)" || die "could not inspect Claude MCP registrations"
  if printf '%s\n' "$MCP_LIST" | grep -Eq '(^|[[:space:]])pi-sandbox-jev([[:space:]]|$)'; then
    die "a Claude MCP server named pi-sandbox-jev already exists; preserving it for manual review"
  fi
fi

info "Claude Code configuration target: $CLAUDE_HOME"
install_json_merge "$SETTINGS_SOURCE" "$SETTINGS_TARGET" "Claude settings" \
  --append-path permissions.deny
install_managed_copy "$INSTRUCTIONS_SOURCE" "$INSTRUCTIONS_TARGET" 0644 "Claude global instructions"
install_managed_copy "$STATUSLINE_SOURCE" "$STATUSLINE_TARGET" 0644 "Claude status line"
install_managed_copy "$KEYBINDINGS_SOURCE" "$KEYBINDINGS_TARGET" 0644 "Claude keybindings"
for skill in catch-up-project grill-me coding-style; do
  install_link "$REPO_ROOT/skills/common/$skill" "$CLAUDE_HOME/skills/$skill" "Claude common skill $skill"
done
if [ -n "$REVIEW_SOURCE" ]; then
  install_link "$REVIEW_SOURCE" "$CLAUDE_HOME/skills/code-review-skill" "Claude pinned code-review skill"
fi

if [ "$WITH_JEV" = 1 ]; then
  install_link "$JEV_SKILL_SOURCE" "$CLAUDE_HOME/skills/jev-development" "Claude manual Jev skill"
  if [ "$DRY_RUN" = 1 ]; then
    CHANGES=$((CHANGES + 1))
    info "would register optional user-scope Jev MCP server"
  elif [ "$CHECK" = 1 ]; then
    CHANGES=$((CHANGES + 1))
    warn "optional Jev MCP server is not registered"
  else
    claude mcp add pi-sandbox-jev --scope user --env "TYPESAFE_API_KEY_FILE=$KEY_FILE" -- node "$MCP_ENTRY"
    info "registered optional user-scope Jev MCP server (no key value was passed)"
  fi
fi

summary
