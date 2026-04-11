#!/bin/bash
# PreToolUse(git commit) — 检查即将提交的代码文件是否有对应的测试文件
# 本项目第一原则：任何代码新增或修改都必须覆盖单元测试

set -euo pipefail

INPUT=$(cat)

TOOL_NAME=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('tool_name',''))" 2>/dev/null || echo "")
if [ "$TOOL_NAME" != "Bash" ]; then
    exit 0
fi

COMMAND=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('tool_input',{}).get('command',''))" 2>/dev/null || echo "")
if ! echo "$COMMAND" | grep -q "git commit"; then
    exit 0
fi

PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$(pwd)}"

# 获取已暂存的文件列表
STAGED_FILES=$(cd "$PROJECT_DIR" && git diff --cached --name-only 2>/dev/null || true)
if [ -z "$STAGED_FILES" ]; then
    exit 0
fi

MISSING_TESTS=""

while IFS= read -r file; do
    # 跳过非代码文件
    case "$file" in
        tests/*|test/*|*/tests/*|*/test/*) continue ;;  # 测试文件本身
        docs/*|.claude/*|*.md|*.json|*.yaml|*.yml|*.toml|*.lock|*.sh) continue ;;  # 配置/文档
        Makefile|*.gitignore|*.env*) continue ;;  # 基础设施
        app/deploy/*) continue ;;  # 部署配置
    esac

    # Python 代码文件 → 检查对应测试
    if [[ "$file" == *.py ]]; then
        # 跳过 __init__.py（模块标记文件，无需测试）
        if [[ "$(basename "$file")" == "__init__.py" ]]; then
            continue
        fi
        # 提取模块路径（如 app/backend/server/src/app/modules/book/service.py → modules/book）
        if [[ "$file" == app/backend/server/src/app/modules/* ]]; then
            MODULE_PATH=$(echo "$file" | sed 's|app/backend/server/src/app/||' | sed 's|/[^/]*$||')
            BASE_NAME=$(basename "$file" .py)
            TEST_FILE="app/backend/server/tests/unit/${MODULE_PATH}/test_${BASE_NAME}.py"
            if [ ! -f "$PROJECT_DIR/$TEST_FILE" ]; then
                MISSING_TESTS="$MISSING_TESTS\n  - $file → 缺少 $TEST_FILE"
            fi
        elif [[ "$file" == app/backend/ai-agent/src/agent/tools/* ]]; then
            BASE_NAME=$(basename "$file" .py)
            TEST_FILE="app/backend/ai-agent/tests/test_${BASE_NAME}.py"
            if [ ! -f "$PROJECT_DIR/$TEST_FILE" ]; then
                MISSING_TESTS="$MISSING_TESTS\n  - $file → 缺少 $TEST_FILE"
            fi
        fi
    fi

    # Dart 代码文件 → 检查对应测试
    if [[ "$file" == *.dart ]] && [[ "$file" == app/frontend/mobile/lib/* ]]; then
        # lib/services/book_service.dart → test/services/book_service_test.dart
        RELATIVE=$(echo "$file" | sed 's|app/frontend/mobile/lib/||')
        BASE_NAME=$(basename "$RELATIVE" .dart)
        DIR_PATH=$(dirname "$RELATIVE")
        TEST_FILE="app/frontend/mobile/test/${DIR_PATH}/${BASE_NAME}_test.dart"
        if [ ! -f "$PROJECT_DIR/$TEST_FILE" ]; then
            # 跳过无需独立测试的文件
            case "$RELATIVE" in
                widgets/*|router/*|core/theme*|core/constants*) continue ;;  # UI 基础设施
                main.dart) continue ;;  # 应用入口
                database/tables/*) continue ;;  # Drift 表定义（通过 DAO 测试覆盖）
                database/database.dart) continue ;;  # Drift 数据库类（通过 DAO 测试覆盖）
                features/*/screens/*) continue ;;  # 页面组件（Widget 测试为建议而非强制）
            esac
            # 跳过 Drift/Riverpod 生成文件
            if [[ "$BASE_NAME" == *".g" ]]; then
                continue
            fi
            MISSING_TESTS="$MISSING_TESTS\n  - $file → 缺少 $TEST_FILE"
        fi
    fi
done <<< "$STAGED_FILES"

if [ -n "$MISSING_TESTS" ]; then
    echo "⚠ 测试覆盖检查：以下代码文件缺少对应的测试文件"
    echo -e "$MISSING_TESTS"
    echo ""
    echo "本项目要求：任何代码新增或修改都必须覆盖单元测试"
    echo "请先补齐测试再提交（详见 .claude/rules/testing.md）"
    # exit 2 会阻断 commit，exit 0 仅提醒
    # 使用 exit 2 硬性阻断
    exit 2
fi

exit 0
