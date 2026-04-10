---
name: infra-patterns
description: Docker 部署与基础设施开发模式模板，包含 Compose 编排、迁移管理示例
user-invocable: false
---

# 基础设施开发模式

## Docker Compose 服务定义

5 个服务，定义在 `app/deploy/docker-compose.yml`：

```yaml
services:
  ai-reader-app:
    build:
      context: ../backend/server
    ports:
      - "8000:8000"
    environment:
      READER_DATABASE_URL: ${READER_DATABASE_URL}
      READER_REDIS_URL: ${READER_REDIS_URL}
      READER_SECRET_KEY: ${READER_SECRET_KEY}
      READER_AI_SERVICE_URL: ${READER_AI_SERVICE_URL}
    depends_on:
      postgres:
        condition: service_healthy
      redis:
        condition: service_healthy

  ai-reader-agent:
    build:
      context: ../backend/ai-agent
    ports:
      - "8001:8001"
    environment:
      READER_AI_LLM_MODEL: ${READER_AI_LLM_MODEL}
      READER_AI_QDRANT_URL: ${READER_AI_QDRANT_URL}
      READER_AI_ANTHROPIC_API_KEY: ${READER_AI_ANTHROPIC_API_KEY}
    depends_on:
      qdrant:
        condition: service_healthy

  postgres:
    image: pgvector/pgvector:pg16
    ports:
      - "5432:5432"
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U reader"]
      interval: 5s
      timeout: 5s
      retries: 5

  redis:
    image: redis:7-alpine
    ports:
      - "6379:6379"
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 5s
      timeout: 5s
      retries: 5

  qdrant:
    image: qdrant/qdrant:latest
    ports:
      - "6333:6333"
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:6333/healthz"]
      interval: 5s
      timeout: 5s
      retries: 5
```

## 容器架构

```
┌─ ai-reader-app 容器 ──────────────────┐
│  supervisord                           │
│  ├── uvicorn (:8000) → FastAPI API     │
│  └── celery worker   → 异步任务队列    │
└────────────────────────────────────────┘

┌─ ai-reader-agent 容器 ────────────────┐
│  uvicorn (:8001) → AI Agent 服务       │
│  ├── LangChain/LangGraph               │
│  └── RAG Pipeline → Qdrant             │
└────────────────────────────────────────┘
```

## Dockerfile 镜像源

```dockerfile
# apt 镜像源
RUN sed -i 's|deb.debian.org|mirrors.aliyun.com|g' /etc/apt/sources.list.d/debian.sources

# Python 依赖
RUN uv sync --index-url https://mirrors.aliyun.com/pypi/simple/

# HuggingFace 模型镜像
ENV HF_ENDPOINT=https://hf-mirror.com
```

## 数据库迁移

```bash
# 生成迁移文件（描述用中文）
make migrate-gen msg="添加知识关联表"

# 执行迁移
make migrate
```

迁移文件必须包含完整的 `upgrade()` 和 `downgrade()`。

## Gotchas（Claude 常犯错误）

- **忘记 healthcheck**：postgres、redis、qdrant 必须配置 healthcheck，应用服务用 `depends_on: condition: service_healthy`
- **忘记国内镜像**：apt-get、pip/uv 都必须配置国内源
- **硬编码密码**：环境变量通过 `${VAR}` 引用 .env 文件
- **迁移缺少 downgrade**：`downgrade()` 不能留空或写 `pass`
- **volume 数据丢失**：postgres 和 qdrant 数据必须挂载到 named volume
- **环境变量前缀**：后端用 `READER_`，AI Agent 用 `READER_AI_`

## 禁止事项

- 绝不硬编码数据库密码、API Key
- 绝不提交 .env 文件
- 绝不手动修改数据库表结构
- 所有依赖下载必须使用国内镜像源
