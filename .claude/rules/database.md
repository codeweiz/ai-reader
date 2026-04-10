# Glob: app/backend/server/**/migrations/**/*.py

## 数据库与迁移规范

### Alembic 迁移
- 生成迁移：`make migrate-gen msg="描述"`
- 执行迁移：`make migrate`
- 禁止手动修改数据库表结构，所有变更通过迁移文件
- 迁移文件必须包含 upgrade() 和 downgrade()
- downgrade() 必须能完整回退对应的 upgrade()

### 数据库约定
- 使用 SQLAlchemy 2.0 async + asyncpg
- 主键使用 UUID（`uuid4`）
- 配置前缀 `READER_`（如 `READER_DATABASE_URL`）
- 向量搜索使用 pgvector 扩展（书籍 embedding、笔记 embedding）
- 全文搜索使用 PostgreSQL tsvector（书籍元数据、笔记内容）

### 核心表设计

| 领域 | 表 | 说明 |
|------|-----|------|
| 用户 | users | 用户基本信息 |
| 用户 | user_profiles | AI 画像（阅读偏好、认知水平、英文水平） |
| 用户 | subscriptions | 订阅状态（免费/标准/专业） |
| 书籍 | books | 书籍元数据（书名、作者、分类、封面、格式） |
| 书籍 | book_chapters | 章节目录结构 |
| 书籍 | book_embeddings | 全书向量化索引（关联 Qdrant） |
| 阅读 | reading_progress | 阅读进度（每本书每个用户） |
| 阅读 | bookmarks | 书签 |
| 阅读 | reading_stats | 阅读统计（时长、速度、完读率） |
| 笔记 | notes | 笔记/标注（关联到书籍 + 位置） |
| 笔记 | vocabulary | 生词本 |
| 知识 | knowledge_links | 跨书关联记录 |
| 知识 | theme_cards | 主题卡片（自动聚合） |
| 创作 | creations | 创作草稿 |
| 创作 | creation_materials | 创作素材（关联笔记/标注） |
| 插件 | plugins | 书源插件注册信息 |
| 对话 | conversations | AI 对话记录 |
| 对话 | messages | 对话消息 |

### 命名规范
- 表名：复数 `snake_case`（如 `users`、`books`、`reading_progress`）
- 列名：`snake_case`（如 `created_at`、`book_id`、`chapter_index`）
- 外键列：`{关联表单数}_id`（如 `user_id`、`book_id`）
- 索引名：`ix_{表名}_{列名}`
- 迁移文件描述：中文，简洁说明变更内容（如 `msg="添加知识关联表"`）
- Model 类：单数 `PascalCase` + `Entity` 后缀（如 `UserEntity`、`BookEntity`）
