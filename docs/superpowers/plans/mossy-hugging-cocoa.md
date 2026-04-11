# 实体与实体关系设计

## Context

项目骨架已搭建完成，当前状态：
- **后端已有**：UserEntity（users）、BookEntity（books）— 含 UUIDMixin + TimestampMixin
- **客户端已有**：Books、ReadingProgressEntries、Notes 三张 Drift 表（含 needsSync 同步标记）
- **Alembic 迁移**：基础设施就绪但尚未生成任何迁移文件
- **缺失**：PRD 中定义的大部分实体（17 张表中只完成了 2 张），实体间关系未定义

本次任务目标：基于 CLAUDE.md 中的 PRD，设计完整的实体模型和关系，为后续业务开发奠定数据基础。

---

## 设计原则

1. **离线优先**：客户端是用户数据权威源（books, notes, progress），服务端是备份 + AI 计算
2. **双数据库对称**：可同步实体在 PostgreSQL 和 Drift/SQLite 两侧都有定义，字段对齐
3. **软删除**：所有可同步实体增加 `deleted_at` 时间戳，支持同步删除传播
4. **UUID 主键**：全局唯一，天然支持多端生成不冲突
5. **多态引用**：知识关联、主题卡片等 AI 生成的关系使用 `source_type + source_id` 模式（非核心用户数据，接受无 FK 约束）

---

## 实体总览

共 **8 个领域、19 张表**（含 2 张已有）：

| 领域 | 表名 | 状态 | 数据权威方 |
|------|------|------|-----------|
| **用户** | users | 已有，需更新 | 服务端 |
| | user_profiles | 新建 | 服务端 |
| | subscriptions | 新建 | 服务端 |
| **书籍** | books | 已有，需更新 | 客户端 |
| | book_chapters | 新建 | 客户端 |
| | book_embeddings | 新建 | 服务端 |
| **阅读** | reading_progress | 新建(服务端) | 客户端 |
| | bookmarks | 新建 | 客户端 |
| | reading_stats | 新建 | 客户端 |
| **笔记** | notes | 新建(服务端) | 客户端 |
| | vocabulary | 新建 | 客户端 |
| **知识** | knowledge_links | 新建 | 服务端 |
| | theme_cards | 新建 | 服务端 |
| | theme_card_items | 新建 | 服务端 |
| **创作** | creations | 新建 | 客户端 |
| | creation_materials | 新建 | 服务端 |
| **插件** | plugins | 新建 | 客户端 |
| **对话** | conversations | 新建 | 服务端 |
| | messages | 新建 | 服务端 |

---

## 实体详细设计

### 1. 用户领域（User Domain）— 服务端主存储

#### users（已有，需更新）

移除 `subscription_tier` 字段，订阅状态改由独立的 subscriptions 表管理。

```
users
├── id: UUID PK
├── email: varchar(255) UNIQUE NOT NULL, indexed
├── hashed_password: varchar(255) NOT NULL
├── nickname: varchar(100)?
├── avatar_url: varchar(500)?
├── created_at: timestamptz NOT NULL
└── updated_at: timestamptz NOT NULL
```

#### user_profiles（新建）— 1:1 关联 users

AI 生成的用户阅读画像，由 AI Agent 服务渐进式构建。

```
user_profiles
├── id: UUID PK
├── user_id: UUID FK → users, UNIQUE, indexed
├── reading_preference: text?        # JSON — 偏好类型、语言、难度
├── cognitive_level: varchar(20)?    # beginner / intermediate / advanced
├── english_level: varchar(20)?      # A1 ~ C2
├── interests: text?                 # JSON array — 兴趣主题
├── personality_traits: text?        # JSON — 性格偏好
├── ai_summary: text?                # AI 生成的画像摘要
├── created_at: timestamptz NOT NULL
└── updated_at: timestamptz NOT NULL
```

#### subscriptions（新建）— N:1 关联 users

```
subscriptions
├── id: UUID PK
├── user_id: UUID FK → users, indexed
├── tier: varchar(20) NOT NULL       # free / standard / professional
├── status: varchar(20) NOT NULL     # active / expired / cancelled
├── started_at: timestamptz NOT NULL
├── expires_at: timestamptz?
├── created_at: timestamptz NOT NULL
└── updated_at: timestamptz NOT NULL
```

---

### 2. 书籍领域（Book Domain）— 客户端主存储

#### books（已有，需更新）

增加 `deleted_at` 字段支持软删除同步；增加 `description` 和 `publisher` 丰富元数据。

```
books（更新字段）
├── ... 现有字段保持不变 ...
├── description: text?               # 书籍简介（新增）
├── publisher: varchar(255)?         # 出版社（新增）
├── isbn: varchar(20)?               # ISBN（新增）
├── published_date: varchar(20)?     # 出版日期（新增）
└── deleted_at: timestamptz?         # 软删除（新增）
```

#### book_chapters（新建）— N:1 关联 books

支持嵌套章节结构（Part > Chapter > Section），通过 `parent_id` 自引用。

```
book_chapters
├── id: UUID PK
├── book_id: UUID FK → books, indexed
├── parent_id: UUID? FK → book_chapters  # 自引用，支持嵌套
├── chapter_index: int NOT NULL      # 同层排序
├── depth: int NOT NULL DEFAULT 0    # 嵌套层级（0=顶级）
├── title: varchar(500) NOT NULL
├── word_count: int DEFAULT 0
├── content_ref: varchar(1000)?      # EPUB 内容引用（如 chapter1.xhtml）
├── created_at: timestamptz NOT NULL
└── updated_at: timestamptz NOT NULL
```

#### book_embeddings（新建，仅服务端）— 1:1 关联 books

全书向量化索引的元数据（向量数据存储在 Qdrant）。

```
book_embeddings
├── id: UUID PK
├── book_id: UUID FK → books, UNIQUE, indexed
├── qdrant_collection: varchar(255) NOT NULL  # Qdrant 集合名
├── model_name: varchar(100) NOT NULL         # embedding 模型
├── chunk_count: int DEFAULT 0
├── status: varchar(20) DEFAULT 'pending'     # pending / processing / completed / failed
├── error_message: text?
├── created_at: timestamptz NOT NULL
└── updated_at: timestamptz NOT NULL
```

---

### 3. 阅读领域（Reading Domain）— 客户端主存储

#### reading_progress（服务端新建，客户端已有）

每个用户每本书一条记录。客户端不需要 `user_id`（单用户本地库）。

```
reading_progress
├── id: UUID PK
├── user_id: UUID FK → users, indexed         # 仅服务端
├── book_id: UUID FK → books, indexed
├── current_chapter: int DEFAULT 0
├── current_position: float DEFAULT 0.0       # 0.0 ~ 1.0
├── total_reading_seconds: int DEFAULT 0      # 累计阅读秒数
├── last_read_at: timestamptz NOT NULL
├── deleted_at: timestamptz?
├── created_at: timestamptz NOT NULL
└── updated_at: timestamptz NOT NULL
UNIQUE (user_id, book_id)                     # 仅服务端
```

#### bookmarks（新建）— N:1 关联 books

从当前 Notes 表的 `noteType=bookmark` 独立出来。书签是轻量级位置标记，与内容型的笔记/标注分离。

```
bookmarks
├── id: UUID PK
├── user_id: UUID FK → users, indexed         # 仅服务端
├── book_id: UUID FK → books, indexed
├── chapter_index: int?
├── position: float NOT NULL                  # 0.0 ~ 1.0
├── title: varchar(255)?                      # 可选标签名
├── color: varchar(20)?                       # 书签颜色
├── deleted_at: timestamptz?
├── created_at: timestamptz NOT NULL
├── updated_at: timestamptz NOT NULL
└── needs_sync: bool DEFAULT true             # 仅客户端
```

#### reading_stats（新建）— N:1 关联 books

阅读统计（与 reading_progress 分离：progress = 当前位置，stats = 累计统计）。

```
reading_stats
├── id: UUID PK
├── user_id: UUID FK → users, indexed         # 仅服务端
├── book_id: UUID FK → books, indexed
├── sessions_count: int DEFAULT 0             # 阅读会话次数
├── average_speed: int DEFAULT 0              # 平均阅读速度（字/分）
├── completion_rate: float DEFAULT 0.0        # 完成率 0.0 ~ 1.0
├── started_at: timestamptz?                  # 首次阅读时间
├── completed_at: timestamptz?                # 完读时间
├── deleted_at: timestamptz?
├── created_at: timestamptz NOT NULL
└── updated_at: timestamptz NOT NULL
UNIQUE (user_id, book_id)                     # 仅服务端
```

---

### 4. 笔记领域（Note Domain）— 客户端主存储

#### notes（服务端新建，客户端已有需更新）

保留 highlight 和 note 两种类型，bookmark 独立到 bookmarks 表。

```
notes
├── id: UUID PK
├── user_id: UUID FK → users, indexed         # 仅服务端
├── book_id: UUID FK → books, indexed
├── chapter_index: int?
├── content: text NOT NULL                    # 笔记内容
├── highlight: text?                          # 标注的原文
├── position_start: float?                    # 0.0 ~ 1.0
├── position_end: float?                      # 0.0 ~ 1.0
├── note_type: varchar(20) NOT NULL           # highlight / note（移除 bookmark）
├── color: varchar(20)?                       # 标注颜色（新增）
├── deleted_at: timestamptz?                  # 软删除（新增）
├── created_at: timestamptz NOT NULL
├── updated_at: timestamptz NOT NULL
└── needs_sync: bool DEFAULT true             # 仅客户端
```

#### vocabulary（新建）— N:1 关联 books

```
vocabulary
├── id: UUID PK
├── user_id: UUID FK → users, indexed         # 仅服务端
├── book_id: UUID FK → books, indexed
├── word: varchar(255) NOT NULL               # 生词/短语
├── context_sentence: text?                   # 出现的句子
├── chapter_index: int?
├── position: float?                          # 0.0 ~ 1.0
├── definition: text?                         # AI 翻译/释义
├── phonetic: varchar(255)?                   # 音标
├── part_of_speech: varchar(50)?              # 词性
├── mastery_level: varchar(20) DEFAULT 'new'  # new / learning / mastered
├── review_count: int DEFAULT 0
├── next_review_at: timestamptz?              # 间隔重复
├── deleted_at: timestamptz?
├── created_at: timestamptz NOT NULL
├── updated_at: timestamptz NOT NULL
└── needs_sync: bool DEFAULT true             # 仅客户端
```

---

### 5. 知识领域（Knowledge Domain）— 服务端主存储

#### knowledge_links（新建）

跨书语义关联，由 AI 自动发现。使用多态引用（source_type + source_id）。

```
knowledge_links
├── id: UUID PK
├── user_id: UUID FK → users, indexed
├── source_type: varchar(20) NOT NULL         # note / book
├── source_id: UUID NOT NULL                  # 多态引用
├── target_type: varchar(20) NOT NULL         # note / book
├── target_id: UUID NOT NULL                  # 多态引用
├── relationship_type: varchar(50) NOT NULL   # semantic_similarity / cross_reference / contrast
├── similarity_score: float?                  # 0.0 ~ 1.0
├── description: text?                        # AI 生成的关联描述
├── created_at: timestamptz NOT NULL
└── updated_at: timestamptz NOT NULL
```

#### theme_cards（新建）

AI 自动聚合的主题卡片。

```
theme_cards
├── id: UUID PK
├── user_id: UUID FK → users, indexed
├── title: varchar(255) NOT NULL
├── description: text?
├── topic: varchar(255)?                      # 主题关键词
├── cover_image_url: varchar(500)?
├── ai_summary: text?                         # AI 生成的主题总结
├── item_count: int DEFAULT 0                 # 冗余计数
├── created_at: timestamptz NOT NULL
└── updated_at: timestamptz NOT NULL
```

#### theme_card_items（新建）— N:1 关联 theme_cards

主题卡片与内容的关联（多态引用）。

```
theme_card_items
├── id: UUID PK
├── theme_card_id: UUID FK → theme_cards, indexed
├── source_type: varchar(20) NOT NULL         # note / knowledge_link
├── source_id: UUID NOT NULL                  # 多态引用
├── sort_order: int DEFAULT 0
└── created_at: timestamptz NOT NULL
```

---

### 6. 创作领域（Creation Domain）— 客户端主存储

#### creations（新建）

```
creations
├── id: UUID PK
├── user_id: UUID FK → users, indexed         # 仅服务端
├── title: varchar(500) NOT NULL
├── content: text?                            # 草稿内容
├── status: varchar(20) DEFAULT 'draft'       # draft / in_progress / published
├── platform: varchar(50)?                    # 目标平台：blog / wechat / xiaohongshu
├── word_count: int DEFAULT 0
├── deleted_at: timestamptz?
├── created_at: timestamptz NOT NULL
├── updated_at: timestamptz NOT NULL
└── needs_sync: bool DEFAULT true             # 仅客户端
```

#### creation_materials（新建）— N:1 关联 creations

```
creation_materials
├── id: UUID PK
├── creation_id: UUID FK → creations, indexed
├── source_type: varchar(20) NOT NULL         # note / vocabulary / book
├── source_id: UUID NOT NULL                  # 多态引用
├── excerpt: text?                            # 摘录内容
├── sort_order: int DEFAULT 0
├── created_at: timestamptz NOT NULL
└── updated_at: timestamptz NOT NULL
```

---

### 7. 插件领域（Plugin Domain）— 客户端主存储

#### plugins（新建）

```
plugins
├── id: UUID PK
├── user_id: UUID FK → users, indexed         # 仅服务端
├── name: varchar(255) NOT NULL
├── version: varchar(50) NOT NULL
├── description: text?
├── author: varchar(255)?
├── source_url: varchar(1000)?                # 插件包地址
├── config: text?                             # JSON — 插件配置
├── is_enabled: bool DEFAULT true
├── installed_at: timestamptz NOT NULL
├── deleted_at: timestamptz?
├── created_at: timestamptz NOT NULL
├── updated_at: timestamptz NOT NULL
└── needs_sync: bool DEFAULT true             # 仅客户端
```

---

### 8. 对话领域（Conversation Domain）— 服务端主存储

#### conversations（新建）

```
conversations
├── id: UUID PK
├── user_id: UUID FK → users, indexed
├── book_id: UUID? FK → books                 # 可选，关联特定书籍
├── title: varchar(255)?
├── conversation_type: varchar(30) NOT NULL   # translate / explain / post_reading / knowledge / creation / general
├── context_data: text?                       # JSON — 附加上下文
├── message_count: int DEFAULT 0
├── last_message_at: timestamptz?
├── created_at: timestamptz NOT NULL
└── updated_at: timestamptz NOT NULL
```

#### messages（新建）— N:1 关联 conversations

```
messages
├── id: UUID PK
├── conversation_id: UUID FK → conversations, indexed
├── role: varchar(20) NOT NULL                # user / assistant / system
├── content: text NOT NULL
├── metadata: text?                           # JSON — 工具调用、引用等
└── created_at: timestamptz NOT NULL
```

---

## 实体关系图（ER Diagram）

```
用户领域:
  users ──1:1── user_profiles
  users ──1:N── subscriptions

书籍领域:
  users ──1:N── books
  books ──1:N── book_chapters
  book_chapters ──1:N── book_chapters (self-ref: parent)
  books ──1:1── book_embeddings

阅读领域:
  users + books ──1:1── reading_progress
  users + books ──1:1── reading_stats
  users + books ──1:N── bookmarks

笔记领域:
  users + books ──1:N── notes
  users + books ──1:N── vocabulary

知识领域:
  users ──1:N── knowledge_links
  knowledge_links ──多态── notes / books (source & target)
  users ──1:N── theme_cards
  theme_cards ──1:N── theme_card_items
  theme_card_items ──多态── notes / knowledge_links

创作领域:
  users ──1:N── creations
  creations ──1:N── creation_materials
  creation_materials ──多态── notes / vocabulary / books

插件领域:
  users ──1:N── plugins

对话领域:
  users ──1:N── conversations
  books ──1:N── conversations (optional)
  conversations ──1:N── messages
```

### 关系矩阵

```
              users  books  chapters  notes  vocab  k_links  t_cards  creations  convos
users           -     1:N      -       1:N    1:N     1:N      1:N      1:N       1:N
books          N:1     -      1:N      1:N    1:N      -        -        -        1:N?
chapters        -     N:1    self       -      -       -        -        -         -
notes          N:1    N:1      -        -      -     多态      多态       多态       -
vocabulary     N:1    N:1      -        -      -       -        -       多态        -
k_links        N:1     -       -      多态      -       -      多态       -         -
theme_cards    N:1     -       -        -      -       -        -        -         -
creations      N:1     -       -        -      -       -        -        -         -
conversations  N:1    N:1?     -        -      -       -        -        -         -
messages        -      -       -        -      -       -        -        -        N:1
```

---

## 数据分布与同步策略

| 实体 | 客户端 (Drift) | 服务端 (PG) | 同步方向 | 冲突策略 |
|------|:---:|:---:|------|------|
| users | - | 主 | 登录拉取 | - |
| user_profiles | 缓存 | 主 | 服务端 → 客户端 | - |
| subscriptions | 缓存 | 主 | 服务端 → 客户端 | - |
| books | **主** | 备份 | 双向同步 | 时间戳优先 |
| book_chapters | **主** | 备份 | 双向同步 | 时间戳优先 |
| book_embeddings | - | 主 | - | - |
| reading_progress | **主** | 备份 | 双向同步 | 时间戳优先 |
| bookmarks | **主** | 备份 | 双向同步 | 时间戳优先 |
| reading_stats | **主** | 备份 | 双向同步 | 时间戳优先 |
| notes | **主** | 备份 | 双向同步 | 冲突保留双版本 |
| vocabulary | **主** | 备份 | 双向同步 | 冲突保留双版本 |
| knowledge_links | 缓存 | **主** | 服务端 → 客户端 | - |
| theme_cards + items | 缓存 | **主** | 服务端 → 客户端 | - |
| creations | **主** | 备份 | 双向同步 | 冲突保留双版本 |
| creation_materials | 备份 | **主** | 服务端 → 客户端 | - |
| plugins | **主** | 备份 | 双向同步 | 时间戳优先 |
| conversations | 缓存 | **主** | 服务端 → 客户端 | - |
| messages | 缓存 | **主** | 服务端 → 客户端 | - |

---

## 需确认的设计决策

### 决策 1：书签独立 vs 合并笔记

**推荐**：独立为 bookmarks 表（与 PRD 一致）
- 书签 = 轻量位置标记（阅读领域）
- 笔记/标注 = 内容型知识（笔记领域）
- **代价**：客户端需要 Drift 迁移（将 `noteType=bookmark` 的记录迁移到新 bookmarks 表）

### 决策 2：subscription_tier 处理

**推荐**：从 users 表移除 `subscription_tier`，新建 subscriptions 表
- 支持订阅历史追踪、过期管理
- 查询当前订阅：`WHERE user_id = X AND status = 'active'`
- **代价**：UserEntity 需要修改，已有测试需同步更新

### 决策 3：reading_stats 独立 vs 合并 reading_progress

**推荐**：独立为 reading_stats 表（与 PRD 一致）
- reading_progress = 实时位置（高频更新），保留 `total_reading_seconds` 方便 UI 展示
- reading_stats = 累计统计（会话结束时更新），包含 sessions_count、average_speed、completion_rate
- **代价**：客户端需新增 ReadingStats Drift 表

### 决策 4：多态引用 vs 强类型 FK

**推荐**：知识领域使用多态引用（source_type + source_id）
- 涉及表：knowledge_links、theme_card_items、creation_materials
- 这些是 AI 生成的关联数据，非用户直接创建的核心数据
- 简化 schema，避免每种 source 类型一个 FK 列
- **代价**：无数据库级 FK 约束，需应用层保证一致性

---

## 实现计划

### Phase 1：基础 Mixin 扩展 + 已有实体更新
1. 在 `common/db.py` 新增 `SoftDeleteMixin`（提供 `deleted_at` 字段）
2. 更新 `UserEntity`：移除 `subscription_tier`
3. 更新 `BookEntity`：新增 `description`、`publisher`、`isbn`、`published_date`、`deleted_at`
4. 更新客户端 Books Drift 表：同步新增字段
5. 编写测试，确保已有测试适配更新

### Phase 2：各领域实体创建（后端）
按领域依次创建 entity.py → models.py → schemas.py：
1. 用户领域：UserProfileEntity、SubscriptionEntity
2. 书籍领域：BookChapterEntity、BookEmbeddingEntity
3. 阅读领域：ReadingProgressEntity、BookmarkEntity、ReadingStatsEntity
4. 笔记领域：NoteEntity、VocabularyEntity
5. 知识领域：KnowledgeLinkEntity、ThemeCardEntity、ThemeCardItemEntity
6. 创作领域：CreationEntity、CreationMaterialEntity
7. 插件领域：PluginEntity
8. 对话领域：ConversationEntity、MessageEntity

### Phase 3：客户端 Drift 表创建
1. 新增表：BookChapters、Bookmarks、ReadingStats、Vocabulary、Plugins、Creations
2. Notes 表更新：新增 `color`、`deleted_at` 字段
3. 数据库版本升至 v2，编写迁移逻辑（bookmark 数据迁移）
4. 客户端所有已有 Drift 表新增 `deletedAt` 字段

### Phase 4：生成首个 Alembic 迁移
1. 确保所有 Entity 在 `env.py` 中正确导入
2. `make migrate-gen msg="创建全部业务表"`
3. `make migrate` 验证迁移可执行

### Phase 5：测试
1. 后端：每个新 Entity 编写 CRUD 测试
2. 客户端：每个新 Drift 表编写 DAO 测试（内存数据库）
3. 验证 Alembic upgrade + downgrade 可逆

---

## 关键文件清单

**需修改**：
- `app/backend/server/src/app/common/db.py` — 新增 SoftDeleteMixin
- `app/backend/server/src/app/modules/user/entity.py` — 移除 subscription_tier
- `app/backend/server/src/app/modules/book/entity.py` — 新增字段
- `app/frontend/mobile/lib/database/tables/books.dart` — 同步新字段
- `app/frontend/mobile/lib/database/tables/notes.dart` — 新增 color、deletedAt
- `app/frontend/mobile/lib/database/database.dart` — 注册新表、升级版本

**需新建（后端 entity）**：
- `app/backend/server/src/app/modules/user/` — 新增 user_profile、subscription entity
- `app/backend/server/src/app/modules/book/` — 新增 book_chapter、book_embedding entity
- `app/backend/server/src/app/modules/reading/` — 新模块目录
- `app/backend/server/src/app/modules/note/` — 新模块目录
- `app/backend/server/src/app/modules/knowledge/` — 新模块目录
- `app/backend/server/src/app/modules/creation/` — 新模块目录
- `app/backend/server/src/app/modules/plugin/` — 新模块目录
- `app/backend/server/src/app/modules/conversation/` — 新模块目录

**需新建（客户端 Drift 表）**：
- `app/frontend/mobile/lib/database/tables/book_chapters.dart`
- `app/frontend/mobile/lib/database/tables/bookmarks.dart`
- `app/frontend/mobile/lib/database/tables/reading_stats.dart`
- `app/frontend/mobile/lib/database/tables/vocabulary.dart`
- `app/frontend/mobile/lib/database/tables/plugins.dart`
- `app/frontend/mobile/lib/database/tables/creations.dart`

---

## 验证方式

1. `make test` — 全部测试通过（后端 + 客户端）
2. `make migrate-gen && make migrate` — 迁移文件生成且可执行
3. 检查 Alembic downgrade 可回退
4. 客户端 `flutter test` — 所有 Drift DAO 测试通过
5. 核对每张表的字段与本文档一致
