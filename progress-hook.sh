#!/bin/bash
# PreToolUse hook: parse progress markers from Bash description
# Supported formats:
#   [P:step/total:desc:task]   — step-based (e.g. [P:3/8:reading file:task])
#   [P:35%:desc:task]          — percentage-based (e.g. [P:35%:reading file 3/8:task])
#   [D:total:summary:task]     — mark done
PROGRESS="/tmp/claude-visual-progress.txt"

# Read tool input JSON from stdin
input=$(cat)

# Extract description from tool_input
desc=$(echo "$input" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    ti = d.get('tool_input', {})
    print(ti.get('description', '') or '')
except:
    print('')
" 2>/dev/null)

[ -z "$desc" ] && exit 0

# Percentage-based: [P:35%:步骤描述:任务名]
if [[ "$desc" =~ \[P:([0-9]+)%:([^:]+):([^]]+)\] ]]; then
    echo "pct|${BASH_REMATCH[1]}|${BASH_REMATCH[2]}|${BASH_REMATCH[3]}" > "$PROGRESS"
# Step-based: [P:3/8:步骤描述:任务名]
elif [[ "$desc" =~ \[P:([0-9]+)/([0-9]+):([^:]+):([^]]+)\] ]]; then
    echo "${BASH_REMATCH[1]}|${BASH_REMATCH[2]}|${BASH_REMATCH[3]}|${BASH_REMATCH[4]}" > "$PROGRESS"
# Done: [D:总步数:完成摘要:任务名]
elif [[ "$desc" =~ \[D:([0-9]+):([^:]+):([^]]+)\] ]]; then
    echo "done|${BASH_REMATCH[1]}|${BASH_REMATCH[2]}|${BASH_REMATCH[3]}" > "$PROGRESS"
fi

exit 0
