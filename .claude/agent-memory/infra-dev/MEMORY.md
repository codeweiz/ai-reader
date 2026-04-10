# Infra Dev 记忆

## 端口分配

| 服务 | 端口 | 说明 |
|------|------|------|
| ai-reader-app | 8000 | FastAPI 后端 + Celery Worker |
| ai-reader-agent | 8001 | AI Agent 服务 |
| postgres | 5432 | PostgreSQL 16 + pgvector |
| redis | 6379 | 缓存 + 消息代理 |
| qdrant | 6333 | 向量数据库 |
| minio | 9000/9001 | S3 存储（API/Console） |

## 环境变量

- 前缀：`READER_`（后端）/ `READER_AI_`（AI Agent）
- 数据库：`READER_DATABASE_URL`
- Redis：`READER_REDIS_URL`
- Qdrant：`READER_AI_QDRANT_URL`
- MinIO：`READER_STORAGE_ENDPOINT`、`READER_STORAGE_ACCESS_KEY`、`READER_STORAGE_SECRET_KEY`

## 镜像源配置

- PyPI：`https://mirrors.aliyun.com/pypi/simple/`
- pub：`PUB_HOSTED_URL=https://pub.flutter-io.cn`
- Flutter SDK：`FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn`
- HuggingFace：`HF_ENDPOINT=https://hf-mirror.com`
