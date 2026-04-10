#!/bin/bash
# SessionStart 时检查 Docker 服务状态
# 提醒用户 postgres、redis 和 qdrant 是否在运行

set -euo pipefail

MISSING_SERVICES=""

# 检查 Docker 是否运行
if ! command -v docker &>/dev/null; then
    echo "提醒: Docker 未安装或不在 PATH 中"
    exit 0
fi

if ! docker info &>/dev/null 2>&1; then
    echo "提醒: Docker 未运行，开发环境需要 PostgreSQL、Redis 和 Qdrant"
    exit 0
fi

# 检查关键服务
if ! docker ps --format '{{.Names}}' 2>/dev/null | grep -q "postgres"; then
    MISSING_SERVICES="$MISSING_SERVICES postgres"
fi

if ! docker ps --format '{{.Names}}' 2>/dev/null | grep -q "redis"; then
    MISSING_SERVICES="$MISSING_SERVICES redis"
fi

if ! docker ps --format '{{.Names}}' 2>/dev/null | grep -q "qdrant"; then
    MISSING_SERVICES="$MISSING_SERVICES qdrant"
fi

if [ -n "$MISSING_SERVICES" ]; then
    echo "提醒: 以下服务未运行:$MISSING_SERVICES"
    echo "运行 make docker-up 启动开发环境"
fi

exit 0
