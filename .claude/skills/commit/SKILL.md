---
name: commit
description: 分析未提交代码，按职责聚类拆分为多个原子 commit，执行规范检查后提交，可选合并到主分支和推送
user-invocable: true
---

# 智能提交

分析所有未提交的代码变更，按职责聚类拆分为多个原子 commit，在提交前执行项目规范检查，最后按需合并和推送。

## 使用场景

- 开发了一段时间积累了多个变更，需要整理成清晰的 commit 历史
- 希望自动按规范检查代码再提交
- 想一站式完成 commit → merge → push 流程

## 用法

```
/commit
```

## 工作流

### 第 1 步：收集变更

1. 运行 `git status` 查看所有已修改、新增、删除的文件
2. 运行 `git diff`（未暂存）和 `git diff --cached`（已暂存）查看具体变更内容
3. 记录当前所在分支名和主分支（master）的关系

如果没有任何变更，直接告知用户"工作区干净，没有需要提交的变更"并结束。

### 第 2 步：按职责聚类

将所有变更文件按**功能职责**分组，每组将成为一个独立的 commit。聚类规则：

**按目录/模块聚类**：
- `app/frontend/mobile/lib/database/` → 本地数据库变更
- `app/frontend/mobile/lib/features/{模块}/` → 该功能模块的客户端变更
- `app/frontend/mobile/lib/core/` → 主题/配置等基础设施变更
- `app/backend/server/src/app/modules/{模块}/` → 该模块的后端变更
- `app/backend/ai-agent/src/skills/` → AI Skill 变更
- `app/backend/ai-agent/src/agent/tools/` → AI 工具变更
- `app/backend/ai-agent/config.yaml` → AI 配置变更
- `app/deploy/` / `Makefile` / `docker-compose.yml` → 基础设施变更
- `tests/` → 测试变更（跟随对应的代码变更合入同一 commit）
- `.claude/` → Claude 配置变更
- `docs/` → 文档变更

**聚类原则**：
- 测试文件**必须**和对应的代码文件归入同一个 commit（禁止代码与测试分离提交）
- 一个 commit 只做一件事：一个功能、一个修复、或一个重构
- 如果单个文件涉及多个不相关的变更，按文件归入最相关的组
- 迁移文件和对应的 entity 变更归入同一 commit

向用户展示聚类结果：

```
## 变更聚类

### Commit 1: feat: 添加书籍导入的 Drift 本地表
- app/frontend/mobile/lib/database/tables/books.dart (新增)
- app/frontend/mobile/lib/database/daos/book_dao.dart (新增)

### Commit 2: feat: 添加书籍导入服务和 UI
- app/frontend/mobile/lib/services/book_service.dart (修改)
- app/frontend/mobile/lib/features/library/screens/import_screen.dart (新增)
- app/frontend/mobile/lib/features/library/widgets/import_button.dart (新增)

### Commit 3: feat: 添加书籍导入后端 API
- app/backend/server/src/app/modules/book/routes.py (修改)
- app/backend/server/src/app/modules/book/service.py (修改)
- app/backend/server/src/app/modules/book/schemas.py (修改)
- tests/unit/modules/book/test_book_service.py (修改)

确认这个聚类方案？(可调整)
```

等待用户确认或调整后继续。

### 第 3 步：测试覆盖检查（硬性门禁，不可跳过）

**本项目第一原则：任何代码新增或修改都必须覆盖单元测试。没有通过完整测试，绝不允许提交。**

1. **检查测试配套**：
   - 扫描所有变更的代码文件（排除 tests/、test/、docs/、.claude/、配置文件）
   - 对每个变更的代码文件，检查是否存在对应的测试文件：
     - `app/backend/server/src/app/modules/book/service.py` → `tests/unit/modules/book/test_book_service.py`
     - `app/frontend/mobile/lib/services/book_service.dart` → `test/services/book_service_test.dart`
     - `app/backend/ai-agent/src/agent/tools/rag.py` → `tests/test_rag.py`
   - 如果代码文件是新增的，对应测试文件也**必须存在于本次变更中**
   - 如果代码文件是修改的，对应测试文件应该也被修改（至少检查是否存在）

2. **测试覆盖不通过则拒绝提交**：
   - 列出缺失测试的文件清单
   - **停止流程**，要求用户先补齐测试再重新执行 `/commit`
   - 不提供"跳过"选项——这是硬性门禁

3. **执行完整测试套件**：
   - 如果变更包含 Python 文件：执行 `make test`（后端 + AI Agent pytest）
   - 如果变更包含 Dart 文件：执行 `cd app/frontend/mobile && flutter test`
   - 如果两者都有：两个都执行
   - **任何测试失败 → 停止提交**，输出失败详情，要求用户修复后重新执行

### 第 4 步：代码规范检查

对**每组即将提交的文件**执行对应的规范检查：

**Python 文件**（`.py`）：
- 语法检查：`python3 -c "import ast; ast.parse(open('{file}').read())"`
- 格式化：`ruff format {file}` + `ruff check --fix {file}`
- 导入边界：common/ 不可导入 modules/；modules/ 不可跨模块导入 entity/repository

**Dart 文件**（`.dart`）：
- 格式化：`dart format {file}`
- 分析：`dart analyze {涉及的目录}`（仅检查 error 级别）

**通用检查**：
- 确认不包含敏感文件（.env、credentials、API Key 硬编码）
- 确认不包含生成产物（__pycache__/、.dart_tool/、node_modules/）
- 确认文件行数未超限（Python 400 行、Service 300 行、Screen 300 行、Widget 200 行）

如果检查发现问题：
1. 自动修复可修复的（格式化、简单 lint）
2. 不可自动修复的列出清单，**暂停提交**，请用户决定是否继续

### 第 5 步：逐组提交

按聚类顺序逐个 commit：

1. `git add {该组的文件列表}`（精确添加，不用 `-A`）
2. 生成 commit message，格式 `类型: 中文描述`：
   - 类型：feat（新功能）/ fix（修复）/ refactor（重构）/ test（测试）/ docs（文档）/ chore（杂务）
   - 描述：祈使语气，50 字以内，描述"做了什么"而非"改了哪个文件"
   - 如果该组包含测试，commit message 中标注（含测试）
3. `git commit -m "类型: 中文描述"`
4. 确认 commit 成功

### 第 6 步：分支处理

检查当前分支：

**如果在主分支（master）上**：
- 直接进入第 7 步

**如果在 feature 分支上**：
- 询问用户："当前在 `{分支名}` 分支上，是否要合并到 master？(y/n)"
- 如果是：
  1. `git checkout master`
  2. `git merge {分支名}`（如果有冲突，停下来让用户解决）
  3. 合并成功后提示用户
- 如果否：跳过合并

### 第 7 步：推送

询问用户："是否推送到远程？(y/n)"

- 如果是：`git push`（如果是新分支，用 `git push -u origin {分支名}`）
- 如果否：结束

### 第 8 步：输出总结

```
## 提交总结

### Commits (N 个)
1. `abc1234` feat: 添加书籍导入的 Drift 本地表 (2 files)
2. `def5678` feat: 添加书籍导入服务和 UI (3 files)
3. `ghi9012` feat: 添加书籍导入后端 API（含测试）(4 files)

### 规范检查
- Python 格式化: 3 文件自动修复
- Dart 分析: 0 错误
- 导入边界: 通过

### 分支状态
- 分支: feature/book-import → 已合并到 master
- 推送: 已推送到 origin/master
```

## 注意事项

- 绝不使用 `git add -A` 或 `git add .`，必须精确添加每组文件
- 绝不提交 .env、__pycache__/、.dart_tool/、node_modules/ 等
- 绝不跳过规范检查直接提交
- 如果 `git push --force` 被请求，必须拒绝并警告
- 合并冲突时不要自动解决，停下来让用户处理
- commit message 的 Co-Authored-By 不要加（这是 skill 生成的 commit，不是 Claude 的对话 commit）
