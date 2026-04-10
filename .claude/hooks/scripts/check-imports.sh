#!/bin/bash
# PostToolUse(Edit|Write) 后检查 Python 模块导入边界
# 规则：
#   - common/ 不可导入 modules/ 或 worker/
#   - modules/ 中的模块不可直接导入其他模块的 entity 或 repository

set -euo pipefail

INPUT=$(cat)

FILE_PATH=$(echo "$INPUT" | python3 -c "
import sys, json
data = json.load(sys.stdin)
print(data.get('tool_input', {}).get('file_path', ''))
" 2>/dev/null || echo "")

# 仅检查后端 Python 文件
if [ -z "$FILE_PATH" ] || [[ "$FILE_PATH" != *.py ]]; then
    exit 0
fi

if [[ "$FILE_PATH" != *"app/backend/server/src/app/"* ]]; then
    exit 0
fi

VIOLATIONS=""

# 规则 1：common/ 不可导入 modules/ 或 worker/
if [[ "$FILE_PATH" == *"/common/"* ]]; then
    if grep -nE "from app\.(modules|worker)\." "$FILE_PATH" 2>/dev/null; then
        VIOLATIONS="$VIOLATIONS\n- common/ 禁止导入 modules/ 或 worker/: $FILE_PATH"
    fi
fi

# 规则 2：modules/ 中的模块不可导入其他模块的 entity 或 repository
if [[ "$FILE_PATH" == *"/modules/"* ]]; then
    # 提取当前模块名
    CURRENT_MODULE=$(echo "$FILE_PATH" | python3 -c "
import sys, re
path = sys.stdin.read().strip()
m = re.search(r'/modules/([^/]+)/', path)
print(m.group(1) if m else '')
" 2>/dev/null || echo "")

    if [ -n "$CURRENT_MODULE" ]; then
        CROSS_IMPORTS=$(python3 -c "
import re, sys
pattern = re.compile(r'from app\.modules\.(?!${CURRENT_MODULE}\.)[a-z_]+\.(entity|repository)')
with open('$FILE_PATH') as f:
    for i, line in enumerate(f, 1):
        if pattern.search(line):
            print(f'{i}:{line.rstrip()}')
" 2>/dev/null || true)
        if [ -n "$CROSS_IMPORTS" ]; then
            VIOLATIONS="$VIOLATIONS\n- 禁止跨模块导入 entity/repository: $FILE_PATH"
            VIOLATIONS="$VIOLATIONS\n  $CROSS_IMPORTS"
        fi
    fi
fi

if [ -n "$VIOLATIONS" ]; then
    echo "导入边界检查发现违规："
    echo -e "$VIOLATIONS"
fi

exit 0
