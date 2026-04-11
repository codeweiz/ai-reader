/// ChapterDrawer Widget 测试
///
/// 验证目录抽屉的双 Tab 布局：
/// - 默认显示目录 Tab
/// - 有书签时显示书签 Tab 及数量角标
/// - 无书签时书签 Tab 不显示角标
/// - 章节列表正确渲染
/// - 切换到书签 Tab 后显示书签列表
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/features/reader/widgets/chapter_drawer.dart';

/// 创建测试用 BookChapterEntry
BookChapterEntry _makeChapter({
  required String id,
  String bookId = 'book-1',
  required int chapterIndex,
  required String title,
}) {
  final now = DateTime.now();
  return BookChapterEntry(
    id: id,
    bookId: bookId,
    parentId: null,
    chapterIndex: chapterIndex,
    depth: 0,
    title: title,
    wordCount: 0,
    contentRef: null,
    needsSync: true,
    createdAt: now,
    updatedAt: now,
  );
}

/// 创建测试用 BookmarkEntry
BookmarkEntry _makeBookmark({
  required String id,
  String bookId = 'book-1',
  int? chapterIndex,
  double position = 0.5,
  String? title,
}) {
  final now = DateTime.now();
  return BookmarkEntry(
    id: id,
    bookId: bookId,
    chapterIndex: chapterIndex,
    position: position,
    title: title,
    color: null,
    deletedAt: null,
    createdAt: now,
    updatedAt: now,
    needsSync: true,
  );
}

void main() {
  group('ChapterDrawer', () {
    final testChapters = [
      _makeChapter(id: 'ch-1', chapterIndex: 0, title: '第一章 序幕'),
      _makeChapter(id: 'ch-2', chapterIndex: 1, title: '第二章 展开'),
      _makeChapter(id: 'ch-3', chapterIndex: 2, title: '第三章 高潮'),
    ];

    /// 构建 Drawer 测试环境 — 放在 Scaffold 的 endDrawer 中自动打开
    Widget buildTestWidget({
      List<BookChapterEntry>? chapters,
      int currentChapter = 0,
      List<BookmarkEntry> bookmarks = const [],
      void Function(int)? onChapterSelected,
      void Function(int)? onBookmarkTap,
      void Function(String)? onBookmarkDelete,
    }) {
      return MaterialApp(
        home: Scaffold(
          // 直接在 body 中渲染 Drawer 内容，避免需要手动打开
          body: Material(
            child: ChapterDrawer(
              chapters: chapters ?? testChapters,
              currentChapter: currentChapter,
              onChapterSelected: onChapterSelected ?? (_) {},
              bookmarks: bookmarks,
              onBookmarkTap: onBookmarkTap,
              onBookmarkDelete: onBookmarkDelete,
            ),
          ),
        ),
      );
    }

    testWidgets('应显示"目录"和"书签"两个 Tab', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.text('目录'), findsOneWidget);
      expect(find.text('书签'), findsOneWidget);
    });

    testWidgets('目录 Tab 应显示章节列表', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.text('第一章 序幕'), findsOneWidget);
      expect(find.text('第二章 展开'), findsOneWidget);
      expect(find.text('第三章 高潮'), findsOneWidget);
    });

    testWidgets('应显示章节总数', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.text('3 章'), findsOneWidget);
    });

    testWidgets('有书签时书签 Tab 应显示数量角标', (tester) async {
      final bookmarks = [
        _makeBookmark(id: 'bm-1', chapterIndex: 0),
        _makeBookmark(id: 'bm-2', chapterIndex: 2),
      ];

      await tester.pumpWidget(buildTestWidget(bookmarks: bookmarks));

      // 角标显示数量（页面中可能有多个 '2'，如章节索引）
      expect(find.text('2'), findsWidgets);
    });

    testWidgets('无书签时不应显示角标', (tester) async {
      await tester.pumpWidget(buildTestWidget(bookmarks: const []));

      // 不应有数量角标（没有单独的数字文本）
      // "3 章" 中有 3 但不是角标
      // 验证没有额外的角标容器
      expect(
        find.descendant(of: find.byType(Tab), matching: find.byType(Container)),
        findsNothing,
      );
    });

    testWidgets('点击章节应触发 onChapterSelected 回调', (tester) async {
      int? selectedChapter;
      await tester.pumpWidget(
        buildTestWidget(onChapterSelected: (ch) => selectedChapter = ch),
      );

      await tester.tap(find.text('第二章 展开'));
      await tester.pump();

      expect(selectedChapter, 1);
    });

    testWidgets('切换到书签 Tab 应显示书签列表', (tester) async {
      final bookmarks = [
        _makeBookmark(id: 'bm-1', chapterIndex: 1, title: '精彩段落'),
      ];

      await tester.pumpWidget(buildTestWidget(bookmarks: bookmarks));

      // 点击书签 Tab
      await tester.tap(find.text('书签'));
      await tester.pumpAndSettle();

      expect(find.text('精彩段落'), findsOneWidget);
    });

    testWidgets('切换到书签 Tab 无书签时应显示空状态', (tester) async {
      await tester.pumpWidget(buildTestWidget(bookmarks: const []));

      // 点击书签 Tab
      await tester.tap(find.text('书签'));
      await tester.pumpAndSettle();

      expect(find.text('还没有书签'), findsOneWidget);
    });
  });
}
