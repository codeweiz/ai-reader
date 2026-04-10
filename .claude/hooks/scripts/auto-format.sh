#!/bin/bash
# PostToolUse(Edit|Write) 后自动格式化代码
# 根据文件类型调用 ruff（Python）或 dart format（Dart）

set -euo pipefail

INPUT=$(cat)

# 提取被修改的文件路径
FILE_PATH=$(echo "$INPUT" | python3 -c "
import sys, json
data = json.load(sys.stdin)
path = data.get('tool_input', {}).get('file_path', '')
print(path)
" 2>/dev/null || echo "")

if [ -z "$FILE_PATH" ] || [ ! -f "$FILE_PATH" ]; then
    exit 0
fi

# 获取文件扩展名
EXT="${FILE_PATH##*.}"

case "$EXT" in
    py)
        # Python 文件使用 ruff 格式化
        if command -v ruff &>/dev/null; then
            ruff format "$FILE_PATH" 2>/dev/null || true
            ruff check --fix "$FILE_PATH" 2>/dev/null || true
        fi
        ;;
    dart)
        # Dart 文件使用 dart format
        if command -v dart &>/dev/null; then
            dart format "$FILE_PATH" 2>/dev/null || true
        fi
        ;;
    json|yaml|yml)
        # JSON/YAML 使用 prettier（如果可用）
        if command -v prettier &>/dev/null; then
            prettier --write "$FILE_PATH" 2>/dev/null || true
        fi
        ;;
esac

exit 0
