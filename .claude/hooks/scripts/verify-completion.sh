#!/bin/bash
# Stop 事件钩子：agent 声称完成时，检查是否有未通过的基础验证
# 仅做轻量级检查，不运行完整测试套件

set -euo pipefail

PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$(pwd)}"
ISSUES=""

# 确保会话标记文件存在
if [ ! -f /tmp/.claude_session_marker ]; then
    touch -t "$(date -v-1H +%Y%m%d%H%M.%S 2>/dev/null || date -d '1 hour ago' +%Y%m%d%H%M.%S 2>/dev/null)" /tmp/.claude_session_marker 2>/dev/null || touch /tmp/.claude_session_marker
fi

# 检查是否有语法错误的 Python 文件（会话标记之后修改的）
RECENT_PY=$(find "$PROJECT_DIR/app/backend" -name "*.py" -newer /tmp/.claude_session_marker 2>/dev/null || true)
if [ -n "$RECENT_PY" ]; then
    for f in $RECENT_PY; do
        if ! python3 -c "import ast; ast.parse(open('$f').read())" 2>/dev/null; then
            ISSUES="$ISSUES\n- Python 语法错误: $f"
        fi
    done
fi

# 检查是否有 Dart 分析错误
RECENT_DART=$(find "$PROJECT_DIR/app/frontend/mobile" -name "*.dart" -newer /tmp/.claude_session_marker 2>/dev/null || true)
if [ -n "$RECENT_DART" ] && command -v dart &>/dev/null; then
    DART_ERRORS=$(dart analyze "$PROJECT_DIR/app/frontend/mobile" 2>/dev/null | grep -c "error" || true)
    if [ "$DART_ERRORS" -gt 0 ]; then
        ISSUES="$ISSUES\n- Dart 分析发现 $DART_ERRORS 个错误，请运行 dart analyze 检查"
    fi
fi

# 检查是否有未暂存的变更（提醒，不阻断）
if cd "$PROJECT_DIR" && [ -n "$(git diff --name-only 2>/dev/null)" ]; then
    CHANGED_COUNT=$(git diff --name-only 2>/dev/null | wc -l | tr -d ' ')
    ISSUES="$ISSUES\n- 有 $CHANGED_COUNT 个文件已修改但未暂存"
fi

if [ -n "$ISSUES" ]; then
    echo "完成前检查发现以下问题："
    echo -e "$ISSUES"
fi

# 更新会话标记时间戳
touch /tmp/.claude_session_marker 2>/dev/null || true

exit 0
