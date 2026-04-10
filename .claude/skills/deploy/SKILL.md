---
name: deploy
description: 提交未提交代码并推送到远程，然后执行本地 Docker 部署
user-invocable: true
---

# 快速部署

将本地未提交的代码变更自动提交、推送，并重新构建部署 Docker 服务。

## 使用场景

- 修复 bug 后需要快速部署验证
- 功能开发完成部署到本地测试环境
- 任何代码变更后的一键部署

## 用法

```
/deploy [提交信息]
```

## 工作流程

1. **检查状态** — 执行 `git status` 查看是否有未提交变更
2. **提交代码** — 如有变更，执行 `git add -A` 和 `git commit`（使用提供的信息或默认信息）
3. **推送代码** — 执行 `git push` 推送到远程
4. **构建部署** — 执行 `cd app/deploy && docker compose up -d --build`

## 示例

```bash
/deploy
/deploy fix: 修复即时释义卡片响应超时
/deploy feat: 添加读后对话触发逻辑
```

## 注意事项

- 默认提交信息格式：`deploy: 更新部署 @2026-04-10 12:00`
- 如果工作区干净（无变更），会跳过提交步骤直接部署
- 部署使用无缓存构建，确保使用最新代码
- 端口分配：8000（后端）、8001（AI Agent）、5432（PostgreSQL）、6379（Redis）、6333（Qdrant）

## Gotchas

- 确保 Dockerfile 中配置了国内镜像源（apt/pip）
- 部署前检查 `.env` 文件是否正确配置
- 首次部署需确保 Qdrant 集合已创建
