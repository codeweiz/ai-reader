/// 生词本 Provider 测试
///
/// 验证 allVocabularyProvider 和 reviewQueueProvider 正确连接数据库。
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/vocabulary_dao.dart';
import 'package:ai_reader/providers/database_provider.dart';
import 'package:ai_reader/providers/vocabulary_provider.dart';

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

  group('allVocabularyProvider', () {
    test('无生词时应返回空列表', () async {
      final vocab = await container.read(allVocabularyProvider.future);
      expect(vocab, isEmpty);
    });

    test('有生词时应返回全部数据', () async {
      final dao = VocabularyDao(db);
      await dao.upsert(testVocabulary(id: 'v-1', bookId: 'book-1'));
      await dao.upsert(testVocabulary(id: 'v-2', bookId: 'book-2'));

      final vocab = await container.read(allVocabularyProvider.future);

      expect(vocab, hasLength(2));
    });
  });

  group('reviewQueueProvider', () {
    test('无到期复习词时应返回空列表', () async {
      final queue = await container.read(reviewQueueProvider.future);
      expect(queue, isEmpty);
    });

    test('有到期复习词时应返回', () async {
      final dao = VocabularyDao(db);
      await dao.upsert(testVocabulary(id: 'v-1'));

      final past = DateTime.now().subtract(const Duration(hours: 1));
      await dao.updateMastery('v-1', 'learning', 1, past);

      final queue = await container.read(reviewQueueProvider.future);

      expect(queue, hasLength(1));
    });
  });
}
