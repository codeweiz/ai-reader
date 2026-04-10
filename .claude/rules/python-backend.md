# Glob: app/backend/server/**/*.py

## Python 后端规范

### 代码风格
- Python 3.12+，使用 `|` 语法替代 `Optional`（如 `str | None`）
- 所有函数参数和返回值必须有类型注解
- 模块首行必须有中文 docstring，描述文件用途
- 函数 docstring 采用 Google 风格（摘要 → 描述 → Returns/Raises）
- 导入顺序：标准库 → 第三方 → 本地（`app.*` 绝对导入）

### 架构分层
- core/ — 全局配置、类型、异常基类，所有层可访问
- common/ — 通用工具（db, cache, storage, auth, events），禁止导入 modules/ 和 worker/
- modules/ — 功能模块，每个模块包含 routes/service/schemas/models
- worker/ — Celery 异步任务定义（全书向量化、元数据提取、格式转换等）
- migrations/ — Alembic 数据库迁移
- 顶层文件 — main.py（应用入口）、middleware.py（中间件）、health.py（健康检查）

### 配置与安全
- 绝不硬编码数据库密码、API Key 等凭据
- 所有配置通过 Pydantic Settings 从环境变量读取，环境变量前缀 `READER_`
- 数据库结构变更必须通过 Alembic 迁移，禁止手动修改表结构

### 镜像源
- uv 安装依赖时使用国内镜像：`uv sync --index-url https://mirrors.aliyun.com/pypi/simple/`
- Dockerfile 中 pip/uv 同样配置阿里云或清华源

### 异步模式
- 所有 I/O 操作使用 async/await
- 并发任务使用 `asyncio.gather(..., return_exceptions=True)`
- 禁止在异步函数中使用阻塞调用（如 time.sleep、同步 HTTP 请求）

### 异常处理
- 自定义异常继承 `AppError`，设置 `status_code` 和 `error_code`
- 路由层捕获领域异常转换为 `HTTPException`
- 禁止裸 `except:`，至少捕获 `Exception` 并记录日志

### 依赖注入
- 路由层通过 `Depends()` 注入服务
- 服务层通过 `__init__` 构造器注入依赖
- 不在服务层直接实例化仓储或外部依赖

### 日志
- `logger = logging.getLogger(__name__)`
- 日志消息使用中文，包含关键 ID 信息
- debug（详细流程）/ info（状态变更）/ warning（可恢复问题）/ error（失败）

### API 设计
- 路由前缀按模块：`/api/{module}`
- 分页采用游标分页（`before` + `limit`）
- 响应必须声明 `response_model`
- WebSocket 用于阅读进度同步和 AI 对话流式输出

### 测试强制要求
- **任何代码新增或修改都必须覆盖单元测试，没有通过完整测试不允许提交**
- 新增 Service 方法 → 必须新增测试方法
- 新增 API 路由 → 必须新增路由测试
- 修改业务逻辑 → 必须更新测试断言
- 修复 Bug → 必须新增回归测试
- 严禁 mock/patch/MagicMock，所有测试真实调用
- 提交前执行 `make test`，全部通过才能提交
- 详见 `.claude/rules/testing.md`

### 命名规范
- 模块文件：`snake_case.py`（如 `book_service.py`、`reading_progress.py`）
- 功能模块目录：`app/modules/{模块名}/`（如 `modules/book/`、`modules/note/`）
- 模块内文件：`routes.py`、`service.py`、`schemas.py`、`models.py`、`dependencies.py`
- 类名：`PascalCase`（如 `BookService`、`NotFoundError`）
- 函数/方法：`snake_case`（如 `get_book_detail`、`import_book`）
- 常量：`UPPER_SNAKE_CASE`（如 `DEFAULT_PAGE_SIZE`、`MAX_UPLOAD_SIZE`）
- 私有成员：前缀 `_`（如 `self._repo`、`self._storage`）
- Schema 类：`{动作}{资源}{Request|Response}`（如 `ImportBookRequest`、`BookListResponse`）
- 路由前缀：`/api/{模块名}`（如 `/api/book`、`/api/note`）
- 环境变量：`READER_` 前缀（如 `READER_DATABASE_URL`）
- 日志器：`logger = logging.getLogger(__name__)`
