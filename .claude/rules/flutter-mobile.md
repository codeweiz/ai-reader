# Glob: app/frontend/mobile/**/*.dart

## Flutter 跨平台客户端规范

### 技术栈
- Flutter 3.x + Dart 3.x
- UI 设计系统：Material 3（详见 `flutter-ui.md`）
- 状态管理：Riverpod
- 路由：go_router
- HTTP 客户端：dio（+ 离线队列）
- 本地数据库：Drift（SQLite）— 关系型数据主存储
- 本地缓存：Hive — 轻量 KV（配置、AI 响应缓存）
- EPUB 渲染：自定义阅读引擎

### 镜像源
- pub 使用国内镜像：`PUB_HOSTED_URL=https://pub.flutter-io.cn`
- Flutter SDK 镜像：`FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn`

### 目录结构
- lib/
  - core/ — 主题（M3 + ReaderTheme）、常量、工具类
  - models/ — 数据模型（freezed 生成不可变类）
  - database/ — Drift 本地数据库
    - tables/ — 表定义（books, notes, reading_progress 等）
    - daos/ — 数据访问对象（BookDao, NoteDao 等）
    - database.dart — 数据库实例（单例）
    - migrations/ — Schema 迁移
  - sync/ — 同步引擎
    - sync_engine.dart — 同步调度器（连接检测 → 队列消费 → 冲突解决）
    - change_queue.dart — 本地变更队列
    - conflict_resolver.dart — 冲突解决策略
  - services/ — 服务层（本地操作 + 远程 API）
  - providers/ — Riverpod provider 定义
  - features/ — 功能模块，每个模块包含 screens/ + widgets/
    - home/ — 主页（每日哲句、继续阅读、AI 发现、主题卡片）
    - library/ — 书库（多视图：书架/作者/分类/时间线/进度/关系）
    - reader/ — 阅读器（EPUB 渲染 + 即时释义 + 深度解读）
    - ai_chat/ — AI 对话（统一指令入口）
    - book_detail/ — 书籍详情
    - post_reading/ — 读后陪伴对话
    - knowledge/ — 知识图谱
    - creation/ — 创作工作台
    - profile/ — 我的（统计、画像、设置、插件管理）
  - widgets/ — 全局可复用组件
  - plugins/ — 书源插件运行时
  - router/ — go_router 路由配置

### 命名规范
- 文件名：`snake_case.dart`（如 `book_card.dart`、`reading_service.dart`）
- 类名：`PascalCase`（如 `BookCard`、`ReadingService`）
- 变量/方法：`camelCase`（如 `fetchBooks`、`isLoading`）
- 常量：`camelCase` 或 `kPrefixed`（如 `defaultPadding`、`kAnimationDuration`）
- Provider：`camelCase` + `Provider` 后缀（如 `bookListProvider`、`readingProgressProvider`）
- 私有成员：前缀 `_`（如 `_controller`、`_buildHeader`）

### 设计模式与代码组织

#### 文件大小限制
- Screen 页面不超过 300 行，超过时将子区块提取为独立 Widget
- Widget 不超过 200 行
- Provider 不超过 100 行
- Service/API 模块不超过 150 行

#### 状态管理分层
- **UI 状态**（导航、主题、选中态）→ StateProvider / StateNotifierProvider
- **服务端数据**（书籍列表、阅读进度）→ FutureProvider / AsyncNotifierProvider，自带 loading/error
- **认证状态** → NotifierProvider，持久化到本地存储
- **阅读状态**（当前页码、选中文本）→ StateNotifierProvider
- 禁止用 setState 管理从 API 获取的数据，必须用 Provider

#### Widget 模式
- 优先使用 StatelessWidget，仅需局部动画/控制器时用 StatefulWidget
- 页面 = Scaffold + 数据监听（ref.watch）+ 子 Widget 组合
- 可复用 Widget 通过构造函数参数接收数据和回调
- 列表项、卡片等提取为独立 Widget 文件
- 长列表使用 ListView.builder / SliverList（懒加载）

#### 阅读器特殊规范
- 即时释义卡片：底部弹出，300ms 内响应，点击外部关闭
- 深度解读面板：侧边滑出，支持流式 AI 回复
- 阅读进度：本地优先存储，后台异步同步到云端
- 手势交互：左右滑动翻页，长按选中文本

#### 离线优先数据模式
- **读写路径**：所有数据操作先写入 Drift 本地数据库，再通过同步引擎异步同步到云端
- **数据流**：UI → Provider → Service（本地 DAO 操作）→ Drift DB → 同步引擎 → 远程 API
- **连接感知**：通过 connectivity_plus 监听网络状态，自动切换在线/离线模式
- **变更队列**：离线时本地变更入队，恢复连接时按序消费
- **冲突解决**：时间戳优先，冲突时保留双版本让用户选择
- Service 类按模块拆分（`BookService`、`ReadingService`、`NoteService`），每个 Service 封装本地 + 远程操作
- Provider 封装 Service 调用，对外屏蔽在线/离线差异
- 错误统一通过 AsyncValue 的 .when() 处理（data/loading/error）
- AI 功能（释义、解读、对话）使用 dio + 离线降级（显示缓存结果或友好提示）

#### 路由模式
- 使用 go_router 声明式路由
- 底部 3 Tab：主页、书库、AI 对话
- 路由路径常量统一定义在 router/ 目录
- 详情页使用路径参数（如 `/books/:id`）
- 认证守卫通过 redirect 配置

#### 情感化空状态与离线提示
- 空书架："你的阅读之旅，从第一本书开始。告诉 AI 你想读什么"
- 搁置的书："搁置不代表放弃"
- 无笔记："好的想法值得被记录"
- AI 离线："安静地读，AI 回来后会跟上"
- 同步中："你的笔记在安全地飞往云端"
- 同步冲突："两个设备上都有修改，我帮你保留了两份"
- 网络恢复："AI 回来了，有什么想聊的吗？"
- 离线导入："书已经到你的书架了，联网后 AI 会帮你整理"

#### 测试强制要求
- **客户端代码同样必须覆盖单元测试，不因是客户端就豁免。没有通过完整测试不允许提交**
- 新增 Drift DAO → 必须新增 DAO 测试（使用 `NativeDatabase.memory()` 内存数据库）
- 新增 Service → 必须新增 Service 测试（本地操作用内存 DB，远程操作可 mock dio adapter）
- 新增 Provider → 必须新增 Provider 测试（使用 `ProviderContainer` 隔离测试）
- 新增 Widget → 建议新增 Widget 测试（使用 `testWidgets` + `pumpWidget`）
- 修改业务逻辑 → 必须更新对应测试断言
- 修复 Bug → 必须新增回归测试
- 测试目录：`test/` 镜像 `lib/`（如 `lib/services/book_service.dart` → `test/services/book_service_test.dart`）
- 提交前执行 `flutter test`，全部通过才能提交

#### 禁止的反模式
- 禁止在 Widget build 方法中直接写网络请求
- 禁止 Widget 嵌套超过 4 层，必须提取子 Widget
- 禁止硬编码颜色/字号，使用 Theme 和 TextTheme
- 禁止在 StatefulWidget 中手动管理 loading/error（Provider 已处理）
- 禁止使用 dynamic 类型，必须有明确类型声明
- **禁止提交没有测试覆盖的新增代码**
