---
name: feature
description: 功能开发编排，拆解为后端+客户端+AI 任务并行开发
user-invocable: true
---

# 功能开发编排

接收功能描述，拆解为后端 + 客户端 + AI Agent 任务并行开发。

## 使用场景

- 从零开发新功能模块
- 需要客户端与后端/AI 协作的功能
- 涉及 AI 能力的复杂功能

## 用法

```
/feature [功能描述]
```

## 团队组成

- **核心**：Orchestrator（你）+ mobile-dev + backend-dev
- **可选**：ai-dev（涉及 AI 能力时）、infra-dev（涉及新服务/迁移时）

### 可选 Agent 加入规则

分析用户提供的功能描述：
- 包含以下关键词时加入 **ai-dev**：释义、解读、对话、画像、知识图谱、关联、创作、AI、RAG、LLM、推荐
- 包含以下关键词或需要新数据库表时加入 **infra-dev**：Docker、部署、迁移、新服务、新数据库表

## 工作流

### 第 1 步：分析功能需求

1. 阅读现有代码（`app/backend/server/src/app/modules/`、`app/frontend/mobile/lib/`），理解当前状态
2. 判断是否需要 ai-dev 或 infra-dev
3. **判断离线/在线**：功能是否需要网络？纯本地操作（书籍管理、笔记、阅读）不需要后端参与
4. 定义数据契约：
   - 本地数据：Drift 表结构（字段名、类型）
   - API 契约（如需联网）：HTTP 方法、路径、请求/响应 Schema
   - 同步策略：哪些数据需要同步，冲突如何解决

### 第 2 步：发布任务和契约

通过 TaskCreate 创建任务：

1. **数据契约任务**（标记为已完成）：将 Drift 表定义 + API Schema 写入任务描述，供所有 teammates 参考
2. **Mobile 客户端任务**：实现本地数据层 + UI（Drift 表 → DAO → Service → Provider → Screen → Widget）
3. **Backend 任务**（如需联网功能）：实现云端 API（entity → models → schemas → repository → service → routes → deps）
4. **AI 任务**（可选）：实现 AI Agent（schemas → prompts → agent）
5. **Infra 任务**（可选）：数据库迁移 / Docker 配置更新

### 第 3 步：启动 teammates 并行开发

使用 Agent tool 同时启动所有需要的 teammates。每个 teammate 的 prompt 中包含：
1. 功能描述概要
2. 分配给它的具体任务
3. 提醒查看 TaskList 中的数据契约
4. 提醒遵循 CLAUDE.md 和 .claude/rules/ 中的规范

**重要**：所有 Agent 调用必须在同一条消息中发出，以实现并行执行。

### 第 4 步：审查产出

每个 teammate 完成后：
1. 使用 review agent 审查产出代码
2. 审查清单：
   - 客户端是否遵循离线优先原则（先写本地 Drift，再同步云端）
   - 是否遵循对应的 `.claude/rules/` 规范
   - 文件大小是否超限
   - 是否存在禁止的反模式
   - 客户端与后端的数据契约是否一致
   - AI Agent 的 Prompt 是否使用模板（非硬编码）
3. 如有问题，通过 SendMessage 发送修改意见
4. 所有审查通过后，进入第 5 步

### 第 5 步：编写测试（强制）

**代码与测试必须同时提交，禁止"稍后补测试"。**

1. **后端测试**：使用 backend-dev agent，遵循 `.claude/rules/testing.md`（严禁 mock）
2. **客户端测试**：Drift DAO 测试（使用内存数据库）、Provider 测试
3. 运行 `make test` 确保全部通过
4. 代码文件和测试文件在同一 commit 中
