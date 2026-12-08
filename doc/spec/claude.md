# Spec — Claude Code configuration

Claude Code support is opt-in and managed separately from the existing Pi and Antigravity setup. Install it with `./install.sh --claude`; this does not change the behavior of `./install.sh` or `./install.sh --all`.

The CLI is already installed on the maintainer's machine. The installer requires Claude Code 2.1.281 or newer for the documented instruction and keybinding behavior; it does not install or update the CLI and does not authenticate.

## Managed files

| Repo source | Default user target | Behavior |
|---|---|---|
| `config/claude/CLAUDE.md` | `~/.claude/CLAUDE.md` | Copy user-level workflow guidance; preserve a differing existing file and stop |
| `config/claude/settings.template.json` | `~/.claude/settings.json` | Merge managed theme, editor mode, status line, and additive deny rules; preserve unrelated keys |
| `config/claude/keybindings.json` | `~/.claude/keybindings.json` | Install only if absent or already identical; preserve conflicts |
| `config/claude/statusline.py` | `~/.claude/statusline.py` | Small standard-library status-line renderer |
| `skills/common/` | `~/.claude/skills/` | Link the shared catch-up, grill-me, and coding-style skills |
| Pinned code-review skill | `~/.claude/skills/code-review-skill` | Link only when the existing clone is at the pinned commit and clean |

Set `CLAUDE_CONFIG_DIR` to use an alternate Claude user configuration directory. No settings, skills, or credentials are written to target work repositories by default. Organization-managed settings remain authoritative.

The managed permissions add selected command-deny patterns. They do not add a blanket shell allow rule or enable permission bypass. Claude's permission matching is not identical to Antigravity's, so these patterns are not a guarantee against every destructive command or wrapper.

## Optional Jev integration

`--with-jev` is an explicit opt-in. It links the manual `jev-development` skill and registers the existing local stdio adapter at user scope through Claude Code's MCP command. Registration stores only the protected TypeSafe key-file path; the key value is never passed to the CLI or written to the repository. It does not make automatic Jev requests. Use it for company work only when company policy permits sending the requested evaluation state to TypeSafe.

If a Claude MCP server named `pi-sandbox-jev` already exists, the installer preserves it and stops for manual review rather than replacing it.

## Validation

`tools/install/verify.sh --claude-only` checks:

- Claude Code is installed at the minimum supported version;
- managed settings are parseable JSON and contain the expected values/types;
- keybindings are parseable and contain the supported contexts/actions this setup uses;
- instructions and status-line files match the repo sources;
- shared skill links resolve, and the optional pinned skill source is clean and pinned;
- `claude doctor` exits successfully without reporting invalid or rejected configuration;
- `install-claude.sh --check` reports no drift.

The verifier captures Claude's diagnostic output and does not print configuration values. It never reads authentication files or secret values. `--claude` adds these checks to the normal Pi/AGY verification. `--no-external` skips checks for the optional third-party skill.

The isolated Claude installer test uses a temporary home and a CLI shim. It does not contact Anthropic or TypeSafe. Interactive verification of loaded instructions, permissions, hooks, skills, and MCP remains a separate smoke check and may require the user's approved company login.
