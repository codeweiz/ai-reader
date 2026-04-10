# Glob: app/frontend/mobile/**/*.dart

## Flutter UI 设计规范

### 设计基座：Material 3

采用 Material 3 作为全局设计系统，阅读器区域叠加自定义主题层。

```dart
// 全局启用 M3
ThemeData(
  useMaterial3: true,
  colorSchemeSeed: primaryColor,  // 或使用 ColorScheme.fromSeed()
)
```

**为什么是 M3**：
- Flutter 原生一等支持，零额外依赖
- 15 档排版 Token（Display/Headline/Title/Body/Label × L/M/S）覆盖阅读场景
- Dynamic Color 动态取色，支持 Material You 个性化
- 深色/浅色/E-Ink 三套主题开箱即用
- 跨 Android、iOS、macOS、Windows、Linux、E-Ink 六平台一致性

### 三套主题模式

| 模式 | 适用场景 | 特征 |
|------|---------|------|
| **Light** | 日间阅读 | M3 默认浅色方案，柔和对比度 |
| **Dark** | 夜间阅读 | M3 深色方案，OLED 友好，降低蓝光 |
| **E-Ink** | 墨水屏设备 | 纯黑白高对比、禁用所有动画、无圆角阴影 |

```dart
// 主题定义结构
class AppTheme {
  static ThemeData light(Color seed) => ThemeData(
    useMaterial3: true,
    colorSchemeSeed: seed,
    brightness: Brightness.light,
    extensions: [ReaderTheme.light()],
  );
  static ThemeData dark(Color seed) => ThemeData(
    useMaterial3: true,
    colorSchemeSeed: seed,
    brightness: Brightness.dark,
    extensions: [ReaderTheme.dark()],
  );
  static ThemeData eink() => ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.light(
      primary: Colors.black,
      surface: Colors.white,
    ),
    extensions: [ReaderTheme.eink()],
  );
}
```

### 阅读器自定义主题层（ReaderTheme）

阅读器是核心体验，需要独立于 M3 的精细控制：

```dart
// ThemeExtension 扩展 M3
class ReaderTheme extends ThemeExtension<ReaderTheme> {
  final TextStyle bodyStyle;        // 正文样式（字体、字号、行高、字距）
  final TextStyle headingStyle;     // 标题样式
  final Color backgroundColor;     // 阅读背景色（支持护眼色温）
  final Color textColor;           // 正文颜色
  final double lineSpacing;        // 行距（1.5 ~ 2.5 可调）
  final double paragraphSpacing;   // 段距
  final EdgeInsets contentPadding; // 内容边距
  final bool enableAnimation;     // 是否启用动画（E-Ink 关闭）
}
```

**阅读器字体规范**：
- 中文正文：系统默认（思源宋体 > 思源黑体 > 系统默认）
- 英文正文：Literata / Bookerly / Georgia（衬线体优先，提升长文阅读体验）
- 代码块：JetBrains Mono / Fira Code
- 字号范围：14sp ~ 28sp，用户可调
- 行高：1.6 ~ 2.2，默认 1.8
- 正文最大宽度：限制在 640dp 以内（大屏居中，避免视线过长）

### 色彩体系

基于 M3 ColorScheme，扩展阅读专属语义色：

```dart
// 语义色定义（通过 ThemeExtension）
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  final Color highlight;       // 用户标注高亮色（默认：amber）
  final Color noteIndicator;   // 笔记标记色（默认：sage/green）
  final Color aiAccent;        // AI 对话/发现强调色（默认：primary）
  final Color progressTrack;   // 阅读进度条色
  final Color vocabularyMark;  // 生词标记色（默认：blue）
  final Color linkColor;       // 知识关联色（默认：tertiary）
}
```

**配色原则**：
- App Shell 使用 M3 `ColorScheme.fromSeed()` 动态生成
- 阅读器背景支持多种护眼色温（纯白、暖白、米黄、浅绿、深灰、纯黑）
- 高亮/标注色使用半透明叠加，不遮挡原文
- AI 相关元素使用 primary 色系，与内容区域形成层次区分

### 排版层次

利用 M3 的 15 档 TextTheme Token 映射 App 功能区：

| M3 Token | AI-Reader 用途 |
|----------|---------------|
| displayLarge | 主页每日哲句 |
| displayMedium | 书籍详情页书名 |
| headlineLarge | 页面标题（书库、AI 对话） |
| headlineMedium | 卡片标题（主题卡片、AI 发现） |
| titleLarge | 章节标题 |
| titleMedium | 列表项标题（书籍名、笔记标题） |
| titleSmall | 辅助标题（作者名、分类标签） |
| bodyLarge | 阅读器正文（默认可调） |
| bodyMedium | 通用正文（对话、笔记内容） |
| bodySmall | 辅助文本（时间戳、统计数据） |
| labelLarge | 按钮文本、Tab 标签 |
| labelMedium | 标签/Badge |
| labelSmall | 极小辅助文本（版权、提示） |

### 组件设计规范

#### 即时释义卡片
- 底部弹出 BottomSheet，M3 圆角（28dp）
- 300ms 内出现（动画 200ms + 数据加载 100ms）
- 高度自适应内容，最大不超过屏幕 40%
- 包含：释义、音标、词性、本书语境义、发音按钮、加入生词本
- 点击外部或"知道了"关闭，不打断阅读

#### 深度解读面板
- 右侧 SideSheet（M3 标准组件），宽度 85% 屏幕
- 支持流式 AI 文本输出（打字机效果）
- 底部输入框可继续追问
- 发现跨书关联时显示关联卡片（可点击跳转）

#### 书籍卡片
- M3 Card 组件，带封面图 + 进度条
- 长按显示快捷操作菜单（继续阅读、问 AI、删除）
- 书架视图：Grid（3 列）/ List 可切换

#### AI 对话气泡
- 用户消息：M3 primary container 色，右对齐
- AI 消息：M3 surface variant 色，左对齐
- AI 消息支持富文本（加粗、引用、代码块、书籍引用链接）

#### 知识图谱节点
- 节点大小表示关联密度
- 颜色映射书籍/主题分类
- 连线粗细表示关联强度
- 支持缩放、拖拽、点击展开详情

### 动画与交互

- **标准过渡**：页面切换使用 M3 SharedAxis / FadeThrough
- **微交互**：按钮点击使用 M3 ripple，卡片使用 M3 elevation 变化
- **阅读器翻页**：左右滑动，支持模拟翻页 / 平滑滚动 两种模式
- **E-Ink 模式**：禁用所有动画，直接切换，避免残影
- **进度反馈**：加载使用 M3 LinearProgressIndicator / CircularProgressIndicator

### 响应式布局

| 屏幕宽度 | 布局策略 |
|----------|---------|
| < 600dp（手机） | 单列，底部 Tab 导航 |
| 600~840dp（平板竖屏） | 双栏（书库列表 + 详情），底部 Tab |
| 840~1200dp（平板横屏） | 双栏 + 侧边面板，M3 NavigationRail |
| > 1200dp（桌面） | 三栏布局，M3 NavigationDrawer |

### 无障碍

- 所有可交互元素提供 Semantics 标注
- 最小触控目标 48×48dp（M3 标准）
- 支持系统字体缩放（不硬编码 sp）
- 颜色对比度 ≥ 4.5:1（WCAG AA 标准）
- 阅读器支持 TalkBack / VoiceOver 朗读

### 禁止的反模式

- 禁止硬编码颜色值，必须通过 `Theme.of(context).colorScheme` 或 ThemeExtension
- 禁止硬编码字号，必须通过 `Theme.of(context).textTheme` 或 ReaderTheme
- 禁止在阅读器中使用 M3 组件的默认阴影/圆角（阅读器追求极简沉浸）
- 禁止跳过 E-Ink 适配（所有新组件必须在三种主题下测试）
- 禁止使用 Image.network 不带缓存和 placeholder
- 禁止忽略大屏适配（平板/桌面必须有响应式布局）
