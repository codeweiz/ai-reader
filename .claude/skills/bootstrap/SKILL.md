---
name: bootstrap
description: 启动并行团队搭建 AI-Reader 项目的基础代码骨架
user-invocable: true
---

# 项目初始化编排

启动并行团队搭建 AI-Reader 项目的基础代码骨架。

## 使用场景

- 项目从零开始初始化
- 搭建基础代码结构

## 用法

```
/bootstrap
```

## 团队组成

- **Orchestrator**（你，主会话）：协调任务、定义契约、审查代码
- **backend-dev**：后端 Server 骨架
- **mobile-dev**：Flutter 客户端骨架
- **infra-dev**：基础设施配置

## 工作流

### 第 1 步：创建并行任务

通过 TaskCreate 创建以下 3 个并行任务：

**任务 1 — Backend 骨架**：
- 创建 `app/backend/server/` 项目结构：pyproject.toml（uv 管理，阿里云镜像源）、FastAPI 应用入口、Pydantic Settings 配置（READER_ 前缀）、健康检查端点
- 创建 core/（配置、异常基类）、common/（db 连接、缓存）目录结构
- 创建 sync 模块骨架（push/pull 接口）
- 创建首个 Alembic 迁移配置

**任务 2 — Flutter 客户端骨架**：
- 创建 `app/frontend/mobile/` 项目结构：pubspec.yaml（Riverpod、go_router、dio、drift、hive、connectivity_plus）
- 创建 Drift 数据库骨架（database.dart + 首个表定义）
- 创建 dio 统一实例（拦截器 + 离线队列）
- 创建 M3 主题配置（AppTheme：Light/Dark/E-Ink 三套）
- 创建路由骨架（底部 3 Tab：Home/Library/AI Chat）
- pub 使用国内镜像

**任务 3 — 基础设施**：
- 创建 `app/deploy/docker-compose.yml`（5 个服务完整定义，含 healthcheck）
- 创建 `.env.example` 模板（不含真实密码）
- 创建 Makefile（docker、migrate、test、lint 目标）

### 第 2 步：启动 teammates 并行开发

使用 Agent tool 同时启动 3 个 teammates。

**重要**：三个 Agent 调用必须在同一条消息中发出，以实现并行执行。

### 第 3 步：审查产出

每个 teammate 完成后：
1. 使用 review agent 审查产出代码
2. 检查是否遵循 `.claude/rules/` 规范
3. 检查客户端是否配置了离线优先数据层
4. 检查 M3 主题是否包含三套模式
5. 如有问题，通过 SendMessage 发送修改意见
6. 所有审查通过后，提交最终代码
