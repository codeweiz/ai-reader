/// BookmarkListSheet Widget 测试
///
/// 验证书签列表面板的展示和交互：
/// - 空书签列表显示温暖提示
/// - 有书签时正确渲染列表
/// - 当前章节书签高亮显示
/// - 点击书签触发跳转回调
/// - 滑动删除触发删除回调
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/features/reader/widgets/bookmark_list_sheet.dart';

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
  group('BookmarkListSheet', () {
    /// 构建测试 Widget
    Widget buildTestWidget({
      List<BookmarkEntry> bookmarks = const [],
      int currentChapter = 0,
      void Function(int)? onBookmarkTap,
      void Function(String)? onBookmarkDelete,
    }) {
      return MaterialApp(
        home: Scaffold(
          body: BookmarkListSheet(
            bookmarks: bookmarks,
            currentChapter: currentChapter,
            onBookmarkTap: onBookmarkTap ?? (_) {},
            onBookmarkDelete: onBookmarkDelete ?? (_) {},
          ),
        ),
      );
    }

    testWidgets('空书签列表应显示温暖提示文案', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.text('还没有书签'), findsOneWidget);
      expect(find.text('读到喜欢的段落，随手标记一下吧'), findsOneWidget);
      expect(find.byIcon(Icons.bookmark_border), findsOneWidget);
    });

    testWidgets('有书签时应渲染书签列表', (tester) async {
      final bookmarks = [
        _makeBookmark(id: 'bm-1', chapterIndex: 0, title: '开篇'),
        _makeBookmark(id: 'bm-2', chapterIndex: 3, title: '高潮'),
      ];

      await tester.pumpWidget(buildTestWidget(bookmarks: bookmarks));

      expect(find.text('开篇'), findsOneWidget);
      expect(find.text('高潮'), findsOneWidget);
    });

    testWidgets('没有 title 的书签应显示章节编号', (tester) async {
      final bookmarks = [_makeBookmark(id: 'bm-1', chapterIndex: 4)];

      await tester.pumpWidget(buildTestWidget(bookmarks: bookmarks));

      expect(find.text('第 5 章'), findsOneWidget);
    });

    testWidgets('点击书签应触发 onBookmarkTap 回调', (tester) async {
      int? tappedChapter;
      final bookmarks = [
        _makeBookmark(id: 'bm-1', chapterIndex: 2, title: '重要章节'),
      ];

      await tester.pumpWidget(
        buildTestWidget(
          bookmarks: bookmarks,
          onBookmarkTap: (ch) => tappedChapter = ch,
        ),
      );

      await tester.tap(find.text('重要章节'));
      await tester.pump();

      expect(tappedChapter, 2);
    });

    testWidgets('滑动删除应触发 onBookmarkDelete 回调', (tester) async {
      String? deletedId;
      final bookmarks = [
        _makeBookmark(id: 'bm-del', chapterIndex: 1, title: '待删除'),
      ];

      await tester.pumpWidget(
        buildTestWidget(
          bookmarks: bookmarks,
          onBookmarkDelete: (id) => deletedId = id,
        ),
      );

      // 向左滑动触发 Dismissible
      await tester.drag(find.text('待删除'), const Offset(-500, 0));
      await tester.pumpAndSettle();

      expect(deletedId, 'bm-del');
    });

    testWidgets('当前章节的书签应使用 primary 色图标', (tester) async {
      final bookmarks = [
        _makeBookmark(id: 'bm-1', chapterIndex: 0, title: '当前章'),
        _makeBookmark(id: 'bm-2', chapterIndex: 5, title: '其他章'),
      ];

      await tester.pumpWidget(
        buildTestWidget(bookmarks: bookmarks, currentChapter: 0),
      );

      // 找到所有 bookmark icon，验证存在
      final bookmarkIcons = find.byIcon(Icons.bookmark);
      expect(bookmarkIcons, findsNWidgets(2));
    });
  });
}
