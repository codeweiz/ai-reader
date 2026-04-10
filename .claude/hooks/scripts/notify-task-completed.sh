#!/bin/bash
# TaskCompleted 时发送系统通知
# 当 teammate 完成任务时提醒用户

set -euo pipefail

INPUT=$(cat)

TASK_SUBJECT=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('task',{}).get('subject','未知任务'))" 2>/dev/null || echo "任务完成")
TASK_OWNER=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('task',{}).get('owner','未知'))" 2>/dev/null || echo "")

TITLE="AI-Reader 任务完成"
if [ -n "$TASK_OWNER" ]; then
    MESSAGE="[$TASK_OWNER] $TASK_SUBJECT"
else
    MESSAGE="$TASK_SUBJECT"
fi

# macOS 通知
if command -v osascript &>/dev/null; then
    osascript -e "display notification \"$MESSAGE\" with title \"$TITLE\"" 2>/dev/null || true
fi

exit 0
