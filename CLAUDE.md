# AI-Reader

AI 驱动的跨平台智能阅读器。核心理念：不只解决"怎么读"，更解决"读完之后做什么"——知识沉淀、跨书关联、内容再生产。

## 架构哲学：重客户端、轻后端

<important>
**离线优先（Offline-First）**：客户端是核心，没有网络连接时必须能完成绝大部分功能。后端的职责仅限于 AI 能力和云端数据备份/同步。

**客户端（重）**：
- 书籍存储、阅读、书签、笔记、标注、生词本 → 全部本地完成，无需网络
- 书架管理、分类、搜索 → 本地数据库驱动
- 阅读进度、统计 → 本地计算，后台择机同步
- 书籍导入（本地文件）、格式解析、目录提取 → 客户端本地处理
- 插件书源运行时 → 客户端沙盒执行
- 本地数据库为唯一数据权威源（Single Source of Truth），云端是副本

**后端（轻）**：
- AI 即时释义、深度解读、读后对话 → 需要 LLM，必须联网
- 全书 RAG 向量化索引 → 服务端完成，结果缓存到客户端
- AI 用户画像、知识图谱关联计算 → 服务端 AI 能力
- 内容生产（AI 辅助写作）→ 需要 LLM
- 书源在线搜索 → 服务端代理
- 多端云同步 + 数据备份 → 服务端存储

**离线降级策略**：
- 无网络时：阅读、笔记、书签、本地书籍管理正常使用，AI 功能显示"AI 回来后会跟上"
- 弱网络时：AI 功能降级（缓存最近的释义/解读结果），同步队列自动重试
- 恢复网络时：后台静默同步，不打断用户操作
</important>

## 技术栈

**客户端（Flutter 跨平台）**：
- **框架**: Flutter 3.x / Dart 3.x（全平台：Android, iOS, macOS, Windows, Linux, E-Ink）
- **UI 设计系统**: Material 3（M3）— Flutter 原生一等支持，三套主题（Light / Dark / E-Ink）
- **状态管理**: Riverpod
- **路由**: go_router
- **网络**: dio（统一实例 + 拦截器 + 离线队列）
- **本地数据库**: Drift（SQLite）— 关系型数据、类型安全、编译期校验、迁移管理
- **本地缓存**: Hive — 轻量 KV 存储（配置、临时缓存、AI 响应缓存）
- **同步引擎**: 自研 — 本地优先写入 → 变更队列 → 后台同步 → 冲突解决

**后端（API + 云同步）**：
- **API**: Python 3.12+ / FastAPI / SQLAlchemy 2.0 async / asyncpg
- **异步任务**: Celery / Redis
- **云数据库**: PostgreSQL 16 (pgvector) / Alembic 迁移
- **缓存**: Redis 7（会话 + 消息代理）
- **存储**: MinIO / S3（书籍文件 + 封面 + 云备份）

**AI Agent（基于 DeerFlow harness）**：
- **运行时**: [DeerFlow](https://github.com/nicepkg/deer-flow) — LangGraph 编排 + 中间件链 + MCP 工具生态
- **LLM**: Claude / DeepSeek / GPT（config.yaml 配置切换，支持 thinking/vision）
- **向量数据库**: Qdrant（全书 RAG 索引）
- **记忆**: DeerFlow Memory（用户画像渐进式构建）
- **Skills**: 领域能力定义（即时释义、深度解读、读后陪伴、知识沉淀、内容生产、书源搜索）
- **自定义工具**: RAG 检索、书源搜索、笔记查询、画像查询
- **自定义中间件**: 情感化语气注入、阅读上下文注入

**部署与工具**：
- **部署**: Docker Compose
- **包管理**: uv (Python) / pub (Flutter)

## 项目结构

```
app/
├── frontend/
│   └── mobile/                      # Flutter 跨平台客户端（核心，离线优先）
│       └── lib/
│           ├── core/                # 主题（M3 + ReaderTheme）、常量、工具类
│           ├── models/              # 数据模型（freezed 不可变类）
│           ├── database/            # Drift 本地数据库（表定义、DAO、迁移）
│           ├── sync/                # 同步引擎（变更队列、冲突解决、后台同步）
│           ├── services/            # 服务层（本地操作 + 远程 API 客户端）
│           ├── providers/           # Riverpod provider
│           ├── features/            # 功能模块（home, library, reader, ai_chat, creation, knowledge, profile）
│           ├── widgets/             # 全局可复用组件
│           ├── plugins/             # 书源插件运行时（沙盒执行）
│           ├── reader/              # 阅读引擎（EPUB 解析、渲染、手势、翻页）
│           └── router/              # go_router 路由配置
├── backend/
│   ├── server/                      # FastAPI 后端（AI + 云同步）
│   │   └── src/app/
│   │       ├── core/                # 全局配置、类型、异常
│   │       ├── common/              # 通用工具（db, cache, storage, auth, events）
│   │       ├── modules/             # 功能模块（user, book, sync, note, subscription 等）
│   │       ├── worker/              # Celery 异步任务（向量化、元数据提取等）
│   │       ├── migrations/          # Alembic 迁移
│   │       ├── main.py              # 应用入口
│   │       └── health.py            # 健康检查
│   └── ai-agent/                    # AI Agent 服务（基于 DeerFlow harness）
│       ├── config.yaml              # DeerFlow 主配置（模型、工具、记忆、沙盒）
│       ├── extensions_config.json   # MCP 服务器 + Skills 启停状态
│       ├── langgraph.json           # LangGraph Server 入口
│       └── src/
│           ├── agent/
│           │   ├── tools/           # 自定义工具（RAG 检索、书源搜索、笔记查询、画像查询）
│           │   ├── middlewares/     # 自定义中间件（情感化语气、阅读上下文注入）
│           │   └── memory/          # 记忆定制（阅读画像扩展）
│           └── skills/              # DeerFlow Skills（SKILL.md 领域能力定义）
│               ├── translate/       # 即时释义
│               ├── explain/         # 深度解读
│               ├── post-reading/    # 读后陪伴
│               ├── knowledge/       # 知识沉淀
│               ├── creation/        # 内容生产
│               └── source-search/   # 书源搜索
└── deploy/                          # Docker Compose 编排
    ├── docker-compose.yml
    └── .env.example
```

## 常用命令

```bash
make install-all        # 安装所有依赖（后端 + AI Agent + 客户端）
make dev                # 本地启动所有服务
make test               # 运行全部测试
make lint               # 代码检查
make docker-up          # Docker 启动所有服务
make docker-down        # Docker 停止所有服务
make migrate-gen msg="" # 生成数据库迁移
make migrate            # 执行数据库迁移
make help               # 查看所有可用命令
```

## 重要注意事项

<important>
### 第一原则：测试覆盖是提交的前置条件

**任何代码的新增或修改，都必须覆盖单元测试。没有通过完整单元测试，绝对不允许提交任何代码。**

这是本项目最高优先级的规则，没有例外：
1. **新增代码** → 必须同时新增对应的单元测试
2. **修改代码** → 必须同时更新对应的单元测试断言
3. **修复 Bug** → 必须新增回归测试（防止复发）
4. **重构代码** → 现有测试必须全部通过
5. **提交前** → 必须执行 `make test` 确保全部通过（后端 pytest + 客户端 flutter test）
6. **禁止"稍后补测试"** — 代码和测试必须在同一个 commit 中
7. **禁止 mock** — 所有测试必须真实调用（真实数据库、真实 API），严禁使用 mock、patch、MagicMock
8. **客户端也必须测试** — Drift DAO 测试（内存数据库）、Service 测试、Provider 测试，不因是客户端就豁免

### 第二原则：测试失败时先诊断，再行动

**绝不允许为了让测试通过而草率修改源码或测试。测试失败意味着某处存在问题，必须先定位根因。**

当测试失败时，严格按以下步骤处理：
1. **分析失败原因** — 仔细阅读错误信息和堆栈，判断是源码 bug 还是测试写错了
2. **源码的问题** → 修复源码，保持测试不变（测试发现了真正的 bug，这正是测试的价值）
3. **测试的问题** → 修复测试（如断言值过期、测试前置条件有误、接口签名变更未同步）
4. **不确定是哪边的问题** → **必须询问用户，说明你的分析和判断，等用户确认后再行动**
5. **禁止的做法**：
   - 禁止删除或注释掉失败的测试
   - 禁止通过放宽断言条件（如把精确匹配改成 `assertTrue(True)`）来"通过"测试
   - 禁止在不理解失败原因的情况下同时修改源码和测试
   - 禁止为了赶进度跳过失败测试（`@pytest.mark.skip`、`skip:`）

### 其他重要规则

- 绝不提交 .env 文件，敏感配置通过环境变量注入
- 绝不提交 uv.lock、node_modules/、__pycache__/ 等生成产物
- 绝不引入未经讨论的新依赖
- 所有依赖下载、镜像拉取、模型下载必须使用国内镜像源（阿里云、清华、hf-mirror 等）
- 禁止跨模块直接导入其他模块的 entity 或 repository，模块间通过事件松耦合
- **情感化设计原则**：所有用户可见文案必须传递温暖和理解，不冰冷、不说教
  - "搁置不代表放弃"（不是"你已 5 天没读书"）
  - "想聊的时候我都在"（不是"对话已保存"）
  - "别急，我在认真读"（不是"索引中...请等待"）
</important>

## 全局规则

- 所有沟通、注释、文档、commit message 使用中文
- 修改代码前先阅读现有实现，遵循已有模式
- 各技术栈详细规则见 .claude/rules/ 目录

### Git 规范

- commit message 格式：`类型: 中文描述`（类型：feat / fix / refactor / test / docs / chore）
- 描述使用祈使语气，50 字以内（示例：`feat: 添加即时释义卡片组件` / `fix: 修复读后对话未触发问题`）
- master 为主分支，功能开发使用 feature 分支，合并前需代码审查
- 禁止提交：.env 文件、__pycache__/、书籍文件（.epub, .pdf, .mobi）

### 部署架构

5 个容器：

- ai-reader-app — 主应用容器（FastAPI:8000 + Celery Worker）
- ai-reader-agent — AI Agent 服务（DeerFlow harness / LangGraph:8001）
- postgres — PostgreSQL 16 + pgvector（5432）
- redis — Redis 7（缓存 + 消息代理）（6379）
- qdrant — Qdrant 向量数据库（全书 RAG 索引）（6333）

### 核心业务流（标注联网需求）

1. **书籍导入** — 本地文件导入：客户端本地完成（格式检测 → 元数据提取 → 自动归类）｜AI 搜索：需联网（书源插件 → 下载）→ 向量化异步上传服务端
2. **阅读辅助** — 即时释义：需联网（LLM 翻译，缓存最近结果离线可用）｜深度解读：需联网（全书 RAG 语境）
3. **读后陪伴** — 需联网（完读检测本地触发 → AI 对话需 LLM）
4. **知识沉淀** — 笔记/标注创建：本地完成 ｜ 跨书语义关联 + 主题卡片生成：需联网（AI 计算，结果缓存到本地）
5. **内容生产** — 素材整理：本地完成 ｜ AI 结构建议 + 初稿生成：需联网
6. **插件书源** — 插件安装/管理：本地完成 ｜ 在线搜索：需联网
7. **用户画像** — 行为采集：本地静默记录 → 画像计算：联网时上传服务端 AI 分析
8. **多端同步** — 联网时后台静默同步，冲突解决采用时间戳优先 + 双版本保留

### 数据分层：本地 vs 云端

| 数据 | 本地（Drift/SQLite） | 云端（PostgreSQL） | 同步策略 |
|------|---------------------|-------------------|---------|
| 书籍文件 + 元数据 | 主存储 | 备份 | 上传备份，按需下载 |
| 阅读进度 + 书签 | 主存储 | 备份 | 双向同步，时间戳优先 |
| 笔记 + 标注 + 生词本 | 主存储 | 备份 | 双向同步，冲突保留双版本 |
| AI 对话记录 | 缓存最近 | 主存储 | 联网时拉取，本地缓存 |
| 知识关联 + 主题卡片 | 缓存结果 | 主存储（AI 计算） | 联网时拉取，本地缓存 |
| 用户画像 | 行为日志 | 主存储（AI 分析） | 行为上传，画像下拉 |
| 书架/分类/标签 | 主存储 | 备份 | 双向同步 |
| 插件配置 | 主存储 | 备份 | 双向同步 |
