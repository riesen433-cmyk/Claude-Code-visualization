#!/bin/bash
# visual-progress install script
# Configures statusLine and PreToolUse hook in ~/.claude/settings.json

set -e

SKILL_DIR="$(cd "$(dirname "$0")" && pwd)"
SETTINGS="$HOME/.claude/settings.json"

echo ""
echo "  visual-progress installer"
echo "  ─────────────────────────"
echo ""

# Ensure settings file exists
if [ ! -f "$SETTINGS" ]; then
    mkdir -p "$HOME/.claude"
    echo '{}' > "$SETTINGS"
    echo "  Created $SETTINGS"
fi

# Make scripts executable
chmod +x "$SKILL_DIR/hud.sh" "$SKILL_DIR/progress-hook.sh"

# Merge config into settings.json
SKILL_DIR="$SKILL_DIR" python3 << 'PYEOF'
import json, os

settings_path = os.path.expanduser("~/.claude/settings.json")
skill_dir = os.environ["SKILL_DIR"]

with open(settings_path) as f:
    settings = json.load(f)

hud_path = os.path.join(skill_dir, "hud.sh")
hook_path = os.path.join(skill_dir, "progress-hook.sh")

# Add statusLine
settings["statusLine"] = {"type": "command", "command": hud_path}

# Add PreToolUse hook
if "hooks" not in settings:
    settings["hooks"] = {}
if "PreToolUse" not in settings["hooks"]:
    settings["hooks"]["PreToolUse"] = []

existing = settings["hooks"]["PreToolUse"]
bash_idx = next((i for i, h in enumerate(existing) if h.get("matcher") == "Bash"), None)

if bash_idx is not None:
    bash_hooks = existing[bash_idx].get("hooks", [])
    already = any("progress-hook.sh" in h.get("command", "") for h in bash_hooks)
    if not already:
        bash_hooks.append({"type": "command", "command": hook_path})
        existing[bash_idx]["hooks"] = bash_hooks
else:
    existing.append({"matcher": "Bash", "hooks": [{"type": "command", "command": hook_path}]})

with open(settings_path, "w") as f:
    json.dump(settings, f, indent=2, ensure_ascii=False)
PYEOF

echo "  ✓ statusLine configured  →  $SKILL_DIR/hud.sh"
echo "  ✓ PreToolUse hook added  →  $SKILL_DIR/progress-hook.sh"
echo ""
echo "  Next steps:"
echo ""
echo "  1. Add to your CLAUDE.md:"
echo ""
echo "     ## Work Visualization"
echo "     Always use the visual-progress skill to make work visible."
echo ""
echo "  2. Restart Claude Code to load the new statusLine."
echo ""
