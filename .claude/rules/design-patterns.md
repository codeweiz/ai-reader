# Glob: app/**/*.py

## 设计模式与代码组织

### 文件大小限制
- 单个文件不超过 400 行，超过时必须拆分
- 服务类控制在 300 行以内
- 路由文件控制在 300 行以内，端点过多时拆分为多个 router
- 单个方法不超过 50 行，超过时提取子方法或独立类

### 模块内部结构
每个功能模块（modules/{模块名}/）遵循统一结构：
- `entity.py` — SQLAlchemy ORM 模型（100-200 行）
- `models.py` — Pydantic 领域模型（100-150 行）
- `schemas.py` — 请求/响应 DTO（50-100 行）
- `repository.py` — 数据持久化，定义 Protocol + SQL 实现（200-400 行）
- `service.py` — 业务逻辑编排（200-300 行）
- `routes.py` — HTTP 端点（200-300 行）
- `deps.py` — 依赖注入组装（20-30 行）
- `tasks.py`（可选）— Celery 异步任务（50-150 行）

### Repository 模式
- 先定义 Protocol 接口，再实现具体类（如 `BookRepository` → `SqlBookRepository`）
- Repository 负责 entity ↔ domain model 转换
- 服务层依赖 Protocol 而非具体实现

### 依赖注入
- 路由层通过 `Depends()` 注入服务
- 服务层通过 `__init__` 构造器注入依赖
- 昂贵资源（如 StorageClient、LLM 客户端）使用懒加载单例模式
- 数据库会话 per-request 生命周期，通过 `get_db` 依赖管理

### 复杂逻辑拆分
- **Pipeline 模式**：书籍导入处理定义为独立的 Step 类（格式检测 → 元数据提取 → 目录解析 → 入库 → 向量化），通过 PipelineContext 传递数据
- **算法提取**：纯算法逻辑提取为独立函数或类（如文本分块、语义匹配），与业务编排分离
- **组合优于继承**：通过组合多个小类实现功能，而非构建深层继承链

### 领域事件
- 事件定义为不可变值对象（`frozen=True`）
- 通过 `EventPublisher` Protocol 发布，Redis Streams 实现
- 模块间通过事件松耦合，不直接跨模块调用服务
- 典型事件：BookImported、ReadingCompleted、NoteCreated、KnowledgeLinkDiscovered

### 禁止的反模式
- 禁止上帝类（一个类承担过多职责）
- 禁止在服务层直接操作 ORM session
- 禁止跨模块直接导入其他模块的 entity 或 repository
- 禁止在路由层编写业务逻辑
- 禁止硬编码配置值，使用 Pydantic Settings
