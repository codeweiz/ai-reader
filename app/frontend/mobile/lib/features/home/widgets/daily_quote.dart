/// 每日哲句卡片
///
/// 在主页展示一句温暖的名言，displayMedium 排版，
/// 底部标注出处。内容随日期变化，给阅读之旅注入灵感。
library;

import 'package:flutter/material.dart';

/// 名言数据结构
class Quote {
  const Quote({required this.text, required this.source});

  /// 名言正文
  final String text;

  /// 出处（作者/书名）
  final String source;
}

/// 每日哲句卡片 — 主页灵感区
///
/// 从预设名言列表中按日期取值，确保同一天显示同一句。
/// 使用 displayMedium 字号，衬线体气质，传递文学温度。
class DailyQuote extends StatelessWidget {
  const DailyQuote({super.key});

  /// 预设名言列表
  static const List<Quote> _quotes = [
    Quote(text: '一个人知道自己为什么而活，就可以忍受任何一种生活。', source: '尼采'),
    Quote(text: '我们读书，因为我们孤独。我们读书，然后就不孤独了。', source: '约翰·格林'),
    Quote(text: '书必须是用来凿破人们心中冰封海洋的一把斧子。', source: '卡夫卡'),
    Quote(text: '读一本好书，就是和许多高尚的人谈话。', source: '笛卡尔'),
    Quote(text: '世界上任何书籍都不能带给你好运，但它们能让你悄悄成为你自己。', source: '赫尔曼·黑塞'),
    Quote(text: '阅读是一座随身携带的避难所。', source: '毛姆'),
    Quote(text: '你读过的书，走过的路，会在不知不觉中帮你打开一扇窗。', source: '三毛'),
    Quote(text: '在我的后园，可以看见墙外有两株树，一株是枣树，还有一株也是枣树。', source: '鲁迅《秋夜》'),
    Quote(text: '生活不能等待别人来安排，要自己去争取和奋斗。', source: '路遥《平凡的世界》'),
    Quote(text: '从来如此，便对么？', source: '鲁迅《狂人日记》'),
    Quote(text: '人生海海，各有解答。', source: '麦家'),
    Quote(text: '细水长流的日子里，藏着最深的欢喜。', source: '汪曾祺'),
  ];

  /// 根据日期选择名言（同一天返回同一句）
  static Quote quoteForDate(DateTime date) {
    final dayIndex =
        (date.year * 366 + date.month * 31 + date.day) % _quotes.length;
    return _quotes[dayIndex];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final quote = quoteForDate(DateTime.now());

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 装饰引号
          Icon(
            Icons.format_quote_rounded,
            size: 32,
            color: colorScheme.primary.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 8),
          // 名言正文
          Text(
            quote.text,
            style: theme.textTheme.titleLarge?.copyWith(
              height: 1.6,
              fontWeight: FontWeight.w400,
              color: colorScheme.onSurface.withValues(alpha: 0.85),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),
          // 出处
          Text(
            '—— ${quote.source}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.45),
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}
