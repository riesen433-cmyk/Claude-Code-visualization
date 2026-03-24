#!/bin/bash
# Visual Progress HUD — statusLine script
# Claude Code calls this every ~300ms, output goes to terminal bottom bar
#
# Progress file formats:
#   step-based:  current|total|step_name|task_name
#   pct-based:   pct|number|step_name|task_name
#   done:        done|total|summary|task_name

PROGRESS_FILE="/tmp/claude-visual-progress.txt"

# No file = no output (statusLine hidden)
[ ! -f "$PROGRESS_FILE" ] && exit 0

# Expire after 3 min
if [[ "$OSTYPE" == darwin* ]]; then
  file_mod=$(stat -f %m "$PROGRESS_FILE" 2>/dev/null)
else
  file_mod=$(stat -c %Y "$PROGRESS_FILE" 2>/dev/null)
fi
now=$(date +%s)
age=$(( now - file_mod ))
[ "$age" -gt 180 ] && rm -f "$PROGRESS_FILE" && exit 0

# Read data
IFS='|' read -r f1 f2 f3 f4 < "$PROGRESS_FILE"
[ -z "$f2" ] && exit 0

BAR_WIDTH=25

if [ "$f1" = "done" ]; then
  pct=100
  step_name="$f3"
  detail=""
elif [ "$f1" = "pct" ]; then
  pct=$((f2))
  step_name="$f3"
  detail=""
else
  # step-based: f1=current, f2=total
  current_num=$((f1))
  total_num=$((f2))
  [ "$total_num" -eq 0 ] && exit 0
  pct=$(( current_num * 100 / total_num ))
  step_name="$f3"
  detail="[$f1/$f2]"
fi

# Clamp
[ "$pct" -gt 100 ] && pct=100
[ "$pct" -lt 0 ] && pct=0

# Build bar
filled=$(( pct * BAR_WIDTH / 100 ))
empty=$(( BAR_WIDTH - filled ))

bar=""
i=0; while [ $i -lt $filled ]; do bar="${bar}█"; i=$((i+1)); done
i=0; while [ $i -lt $empty  ]; do bar="${bar}░"; i=$((i+1)); done

# Output
if [ "$f1" = "done" ]; then
  printf "\033[32m%s\033[0m 100%% ✅ %s" "$bar" "$step_name"
else
  if [ -n "$detail" ]; then
    printf "\033[36m%s\033[0m %d%% \033[90m%s\033[0m %s" "$bar" "$pct" "$detail" "$step_name"
  else
    printf "\033[36m%s\033[0m %d%% %s" "$bar" "$pct" "$step_name"
  fi
fi
