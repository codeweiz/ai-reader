# Glob: **/tests/**/*.py, **/test/**/*.dart

## 测试规范

<important>
**本项目第一原则：任何代码的新增或修改，都必须覆盖单元测试。没有执行完整单元测试并全部通过，绝对不允许提交任何代码。这条规则适用于后端、AI Agent 和客户端，没有例外。**
</important>

---

## 一、后端测试（Python / pytest）

### 核心原则：禁止 Mock
- 严禁使用 mock、patch、MagicMock、fake 等任何替代机制
- 所有测试必须进行真实调用（真实数据库、真实 API、真实服务）
- 缺少 API Key、数据库连接等依赖时，测试必须立即失败并输出清晰的错误信息
- 绝不用 mock 绕过依赖缺失，这会产生虚假的通过结果

### 目录结构
- `app/backend/server/tests/unit/` — 后端单元测试（需要真实数据库和 Redis）
- `app/backend/server/tests/integration/` — 后端集成测试（需要完整 Docker 服务栈）
- `app/backend/ai-agent/tests/` — AI Agent 工具和中间件测试
- 测试目录结构镜像 src/ 目录（如 `src/app/modules/book/` → `tests/unit/modules/book/`）

### 文件命名
- 测试文件：`test_{被测模块名}.py`（如 `test_book_service.py`）
- 测试类：`Test{被测类名}`（如 `TestBookService`）
- 测试方法：`test_{场景描述}`（如 `test_import_book_returns_book_object`）
- Fixture 文件：`conftest.py`，按目录层级就近放置

### pytest 配置
- asyncio_mode = "auto"（异步测试自动识别）
- pythonpath = ["src"]
- 运行命令：`make test-unit`（单元）、`make test-integration`（集成）、`make test`（全部）

### 测试编写规范
- 每个测试只验证一个行为
- 测试方法名清晰描述预期行为，不使用 test_1、test_2 等编号
- 使用 pytest fixture 管理测试数据和前置条件
- 集成测试使用事务回滚保持数据库清洁

---

## 二、客户端测试（Dart / flutter test）

### 核心原则：客户端不豁免
- 客户端代码同样必须覆盖单元测试，不因是客户端就豁免
- Drift DAO 测试使用内存数据库（`NativeDatabase.memory()`），不需要真实 SQLite 文件
- 网络请求测试可以使用 dio 的 `MockAdapter`（这是客户端测试中唯一允许的 mock 场景）

### 目录结构
- `app/frontend/mobile/test/` — 客户端测试根目录
- 测试目录结构镜像 lib/（如 `lib/services/book_service.dart` → `test/services/book_service_test.dart`）

### 文件命名
- 测试文件：`{被测文件名}_test.dart`（如 `book_service_test.dart`）
- 测试组：`group('BookService', () { ... })`
- 测试方法：`test('应该在导入后返回书籍对象', () { ... })`

### 测试类型与要求

| 层 | 测试方式 | 示例 |
|----|---------|------|
| Drift DAO | `NativeDatabase.memory()` + 直接调用 DAO 方法 | 验证 CRUD、查询条件、排序 |
| Service | 注入内存 DB 的 DAO + MockAdapter 的 dio | 验证本地操作 + 远程同步逻辑 |
| Provider | `ProviderContainer()` + `overrides` | 验证状态变化、异步加载 |
| Widget | `testWidgets` + `pumpWidget` | 验证渲染、交互、空状态文案 |

### 运行命令
- `cd app/frontend/mobile && flutter test`（全部）
- `flutter test test/services/`（指定目录）
- `flutter test test/services/book_service_test.dart`（指定文件）

---

## 三、代码变更与测试配套（通用）

**任何代码变更必须同步更新测试，后端和客户端一视同仁：**

| 变更类型 | 测试要求 |
|---------|---------|
| 新增 Service / DAO / Tool 方法 | 必须新增对应测试方法 |
| 新增 API 路由 | 必须新增路由测试 |
| 新增 Provider | 必须新增 Provider 测试 |
| 修改业务逻辑 | 必须更新对应测试断言 |
| 修复 Bug | 必须新增回归测试（防止复发） |
| 重构（无行为变更） | 确保现有测试仍通过 |

**提交前检查清单：**
- [ ] 每个变更的代码文件是否有对应的测试文件
- [ ] 新增的方法是否有对应的测试方法
- [ ] 测试是否覆盖正常路径和异常路径
- [ ] 后端：运行 `make test` 确保全部通过
- [ ] 客户端：运行 `flutter test` 确保全部通过
- [ ] 提交前检查测试覆盖率是否下降

**禁止行为：**
- **禁止提交没有测试覆盖的新增代码**
- **禁止修改代码后不更新对应的测试**
- **禁止用"稍后补测试"作为借口（代码和测试必须在同一个 commit 中）**
- **禁止不执行测试就提交代码**
- 禁止跳过失败的测试来"解决"问题

---

## 四、测试失败时的处理原则

<important>
**绝不允许为了让测试通过而草率修改源码或测试。测试失败意味着某处存在问题，必须先定位根因，不确定时必须询问用户。**
</important>

### 测试失败的处理流程

```
测试失败
  ↓
仔细阅读错误信息和堆栈
  ↓
判断根因 ──────────────────────────────────────┐
  ├── 源码有 bug → 修复源码，保持测试不变          │
  ├── 测试写错了 → 修复测试，保持源码不变          │
  └── 不确定 → 停下来，询问用户，说明分析和判断  ←─┘
```

### 源码的问题（修源码，不改测试）
- 测试发现了真正的 bug — 这正是测试的价值
- 修复源码后重新运行测试，验证修复是否正确
- 示例：测试期望 `import_book()` 返回 `Book` 对象，但返回了 `None` → 修复 `import_book()` 的实现

### 测试的问题（修测试，不改源码）
- 测试的断言值过期（如接口返回字段更名）
- 测试前置条件有误（如 fixture 数据不完整）
- 接口签名变更后测试未同步更新
- 示例：重构后 `BookService.list_books()` 返回 `PaginatedResult` 而非 `list` → 更新测试断言

### 不确定是哪边的问题
- **必须询问用户**，清晰说明：
  1. 哪个测试失败了
  2. 错误信息是什么
  3. 你认为可能的原因（源码 or 测试）
  4. 你倾向的修复方案
- **等待用户确认后再行动**，不要自行决定

### 绝对禁止的做法
- **禁止删除或注释掉失败的测试**
- **禁止通过放宽断言来"通过"测试**（如 `assertEqual(x, ANY)` 替代精确匹配）
- **禁止在不理解原因的情况下同时修改源码和测试**（这掩盖了到底是谁的问题）
- **禁止为了赶进度跳过测试**（`@pytest.mark.skip`、`skip:`、`xfail`）
- **禁止为了测试通过而降低代码质量**（如把异常改为静默返回 None）
