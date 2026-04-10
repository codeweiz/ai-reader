#!/bin/bash
# 校验 git commit message 是否符合规范：类型: 中文描述
# 在 PreToolUse 阶段拦截不合规的 commit message

set -euo pipefail

# 从 stdin 读取 hook 输入 JSON
INPUT=$(cat)

# 提取工具名和参数
TOOL_NAME=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('tool_name',''))" 2>/dev/null || echo "")

# 仅处理 Bash 工具的 git commit 命令
if [ "$TOOL_NAME" != "Bash" ]; then
    exit 0
fi

COMMAND=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('tool_input',{}).get('command',''))" 2>/dev/null || echo "")

# 仅匹配 git commit 命令
if ! echo "$COMMAND" | grep -q "git commit"; then
    exit 0
fi

# 提取 commit message（支持 -m "msg" 和 -m 'msg' 格式）
COMMIT_MSG=$(echo "$COMMAND" | python3 -c "
import sys, re
cmd = sys.stdin.read()
# 匹配 -m 后的消息（支持引号和 heredoc）
m = re.search(r'-m\s+[\"'\''](.*?)[\"'\'']', cmd)
if m:
    print(m.group(1).split('\n')[0])
else:
    print('')
" 2>/dev/null || echo "")

# 如果无法提取 message，放行（可能是 heredoc 格式）
if [ -z "$COMMIT_MSG" ]; then
    exit 0
fi

# 校验格式：类型: 中文描述
# 允许的类型：feat, fix, refactor, test, docs, chore
VALID_TYPES="feat|fix|refactor|test|docs|chore"
if ! echo "$COMMIT_MSG" | grep -qP "^($VALID_TYPES): .+"; then
    echo "commit message 格式不符合规范"
    echo "期望格式: 类型: 中文描述"
    echo "允许的类型: feat / fix / refactor / test / docs / chore"
    echo "当前消息: $COMMIT_MSG"
    exit 2
fi

exit 0
