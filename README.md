# visual-progress

Real-time task progress bar for [Claude Code](https://docs.anthropic.com/en/docs/claude-code) — see what Claude is doing, right in your terminal.

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Linux-lightgrey.svg)

## What it does

When Claude works on multi-step tasks, a progress bar appears at the bottom of your terminal:

```
██████████████░░░░░░░░░░░ 55%  Reading case file 5/8
```

When the task completes:

```
█████████████████████████ 100% ✅ 8 files analyzed, summary ready
```

No ASCII art in the conversation. No "Step 3/8..." text. Just a clean status bar that updates in real time.

## How it works

Three Claude Code features work together:

```
Claude calls Bash(description="[P:55%:Reading file 5/8:Analysis]", command="...")
        │
        ▼
  PreToolUse hook (progress-hook.sh)
        │  Parses [P:55%:Reading file 5/8:Analysis]
        │  Writes to /tmp/claude-visual-progress.txt
        ▼
  statusLine (hud.sh) — reads file every ~300ms
        │
        ▼
  ██████████████░░░░░░░░░░░ 55% Reading file 5/8
```

1. **SKILL.md** tells Claude to embed progress markers like `[P:55%:desc:task]` in Bash `description` fields
2. **progress-hook.sh** (PreToolUse hook) silently parses those markers and writes state to a temp file
3. **hud.sh** (statusLine) reads the file every ~300ms and renders the progress bar

Progress updates are **invisible** — they piggyback on the hook system, producing no conversation output.

## Installation

### Quick install

```bash
# Clone
git clone https://github.com/riesen433-cmyk/Claude-Code-visualization.git ~/.claude/skills/visual-progress

# Install (configures settings.json automatically)
bash ~/.claude/skills/visual-progress/install.sh

# Restart Claude Code to load the new statusLine
```

### Manual install

If you prefer to configure manually, add to `~/.claude/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "~/.claude/skills/visual-progress/hud.sh"
  },
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/skills/visual-progress/progress-hook.sh"
          }
        ]
      }
    ]
  }
}
```

> If you already have `PreToolUse` hooks, merge the Bash matcher into your existing array.

### Activate

Add to your `CLAUDE.md` (project-level or `~/.claude/CLAUDE.md`):

```markdown
## Work Visualization
Always use the visual-progress skill to make your work process visible.
```

## Progress marker format

Claude embeds these markers in the Bash tool's `description` field:

| Type | Format | Example |
|------|--------|---------|
| Percentage | `[P:N%:description:task]` | `[P:55%:Reading file 5/8:Code Review]` |
| Step-based | `[P:current/total:description:task]` | `[P:5/8:Reading file:Code Review]` |
| Done | `[D:total:summary:task]` | `[D:8:Review complete:Code Review]` |

Progress auto-clears after 3 minutes of inactivity.

### Zero-cost progress updates

When Claude needs to update progress between non-Bash operations (like `Read` or `Glob`), it uses:

```
Bash(command="true", description="[P:35%:Analyzing results:My Task]")
```

The `true` command has zero overhead — it exists only to trigger the hook.

## File structure

```
visual-progress/
├── SKILL.md              # Instructions for Claude (progress format, output rules)
├── hud.sh                # statusLine script — renders the progress bar
├── progress-hook.sh      # PreToolUse hook — parses markers from descriptions
├── install.sh            # One-command setup
├── noise-registry.md     # Known CLI noise patterns and fixes (self-updating)
├── README.md
└── LICENSE
```

## The SKILL.md

The skill file does more than just progress tracking. It includes comprehensive **output governance rules** that keep the Claude Code terminal clean:

- **Script execution tiers** — short scripts use heredoc, only long scripts use Write (avoids code preview noise)
- **Error handling** — every error must be followed by a natural language explanation
- **Data output** — raw data dumps are replaced with summaries
- **Dependency management** — check before install, install quietly
- **Tool output context** — every visible tool call gets a human-readable description

These rules were refined through real-world usage and address common pain points in Claude Code's terminal UX.

## Self-optimization

The skill includes a **noise registry** (`noise-registry.md`) that Claude updates automatically:

1. When Claude detects unexpected terminal noise (warnings, verbose output, etc.), it logs the pattern
2. Next time, Claude proactively avoids the same noise
3. The registry grows over time, making the terminal progressively cleaner

## Requirements

- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) CLI
- `python3` (for JSON parsing in the hook)
- `bash` (macOS or Linux)

## Compatibility

- macOS and Linux (uses `stat` with platform detection)
- Works with all Claude models (Opus, Sonnet, Haiku)
- Claude Code version with `statusLine` and hooks support

## License

MIT
