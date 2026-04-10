# Backend Dev 记忆

## 项目结构约定

- 后端代码位于 `app/backend/server/src/app/`
- 功能模块目录：`modules/{模块名}/`，包含 entity, models, schemas, repository, service, routes, deps
- 配置前缀：`READER_`（如 `READER_DATABASE_URL`）
- 路由前缀：`/api/{模块名}`
- 游标分页参数：`before` + `limit`

## API 约定

- 主键类型：UUID（uuid4）
- 时间字段：DateTime(timezone=True)，字段名 created_at / updated_at
- 外键命名：`{关联表单数}_id`
- 响应必须声明 response_model
- 错误响应使用 AppError 子类
- WebSocket 用于 AI 对话流式输出和阅读进度同步
