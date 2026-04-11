/// 笔记 Provider 测试
///
/// 验证 bookNotesProvider 正确连接数据库。
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/note_dao.dart';
import 'package:ai_reader/providers/database_provider.dart';
import 'package:ai_reader/providers/note_provider.dart';

import '../database/engine/test_helpers.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  group('bookNotesProvider', () {
    test('无笔记时应返回空列表', () async {
      final notes = await container.read(bookNotesProvider('book-1').future);
      expect(notes, isEmpty);
    });

    test('有笔记时应返回对应数据', () async {
      final dao = NoteDao(db);
      await dao.upsert(testNote(id: 'n-1', bookId: 'book-1'));
      await dao.upsert(testNote(id: 'n-2', bookId: 'book-1'));
      await dao.upsert(testNote(id: 'n-3', bookId: 'book-2'));

      final notes = await container.read(bookNotesProvider('book-1').future);

      expect(notes, hasLength(2));
    });
  });
}
