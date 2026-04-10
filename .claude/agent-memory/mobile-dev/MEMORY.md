# Mobile Dev 记忆

## 项目结构约定

- 客户端代码位于 `app/frontend/mobile/`
- 功能模块：`lib/features/{模块名}/`，包含 screens/ + widgets/
- API 客户端：`lib/services/`，按模块拆分
- 状态管理：`lib/providers/`，Riverpod provider
- 数据模型：`lib/models/`，freezed 不可变类

## 页面架构

- 底部 3 Tab：主页（Home）、书库（Library）、AI 对话（AI Chat）
- 二级页面：阅读器、书籍详情、读后对话、知识图谱、创作工作台、我的

## 设计原则

- 情感化设计：所有文案传递温暖和理解
- 阅读沉浸：阅读器界面极简，辅助功能不打断阅读流
- 即时释义卡片 300ms 内响应
