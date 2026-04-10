---
name: review
description: 对当前分支的变更进行系统化代码审查
user-invocable: true
---

# 代码审查

对当前分支的变更进行系统化代码审查。

## 使用场景

- 开发完成后审查代码质量
- 发现潜在问题和规范违规
- 确保符合项目架构约定

## 用法

```
/review
```

## 审查流程

### 第 1 步：收集变更信息

1. 运行 `git diff master...HEAD --stat` 查看变更文件列表
2. 运行 `git diff master...HEAD` 查看完整 diff
3. 运行 `git log master..HEAD --oneline` 查看 commit 历史
4. 如果没有和 master 的差异，则审查最近一次 commit：`git diff HEAD~1`

### 第 2 步：分类审查

根据变更文件类型，使用对应的 code-reviewer agent 进行分类审查：

**后端代码**（`app/backend/server/**/*.py`）：
- 是否遵循 Repository Pattern（Protocol + Sql 实现）
- 是否存在跨模块导入 entity/repository
- Service 层是否直接操作 ORM session
- 是否有类型注解缺失
- 文件是否超过 400 行
- 是否有阻塞调用在 async 函数中

**AI Agent 代码**（`app/backend/ai-agent/**/*.py`）：
- Prompt 是否硬编码在代码中（应使用模板）
- LLM 调用是否使用 async（ainvoke / astream）
- Agent 是否直接操作数据库（应通过工具）
- 输入/输出是否定义了 Pydantic Schema
- 是否处理了 LLM 调用超时和错误

**Flutter 客户端代码**（`app/frontend/mobile/**/*.dart`）：
- 是否遵循离线优先原则（数据先写本地 Drift，再同步）
- 是否在 build 方法中发起网络请求
- Widget 嵌套是否超过 4 层
- 是否硬编码颜色/字号（应使用 M3 Theme）
- 是否使用 dynamic 类型
- Screen 是否超过 300 行
- 空状态/错误提示是否符合情感化设计

**基础设施**（`Makefile`、`docker-compose.yml`、`Dockerfile`）：
- 是否硬编码密码/Key
- 是否使用国内镜像源
- 迁移文件是否有 downgrade()

### 第 3 步：输出审查报告

```
## 代码审查报告

### 概要
- 变更文件数: N
- 新增行数 / 删除行数: +X / -Y

### 问题（按严重程度排序）

#### 严重（必须修复）
- [ ] 文件:行号 — 问题描述

#### 警告（建议修复）
- [ ] 文件:行号 — 问题描述

#### 建议（可选优化）
- [ ] 文件:行号 — 问题描述

### 亮点
- 做得好的地方
```

如果没有发现问题，明确说明"审查通过，未发现问题"。
