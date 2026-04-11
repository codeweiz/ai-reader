/// 连续阅读天数计算器测试
///
/// 验证 calculateStreak 的各种边界情况。
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/core/utils/streak_calculator.dart';

void main() {
  // 使用固定的参考日期，避免测试因运行日期不同而失败
  final referenceDate = DateTime(2026, 4, 11, 14, 30); // 2026-04-11 下午

  group('calculateStreak', () {
    test('空列表返回 0', () {
      expect(calculateStreak([], referenceDate: referenceDate), 0);
    });

    test('今天没有阅读记录返回 0', () {
      // 只有昨天的记录
      final dates = [DateTime(2026, 4, 10, 8, 0)];
      expect(calculateStreak(dates, referenceDate: referenceDate), 0);
    });

    test('只有今天的记录返回 1', () {
      final dates = [DateTime(2026, 4, 11, 9, 0)];
      expect(calculateStreak(dates, referenceDate: referenceDate), 1);
    });

    test('今天和昨天连续返回 2', () {
      final dates = [
        DateTime(2026, 4, 11, 10, 0),
        DateTime(2026, 4, 10, 15, 0),
      ];
      expect(calculateStreak(dates, referenceDate: referenceDate), 2);
    });

    test('连续 5 天返回 5', () {
      final dates = [
        DateTime(2026, 4, 11, 10, 0),
        DateTime(2026, 4, 10, 10, 0),
        DateTime(2026, 4, 9, 10, 0),
        DateTime(2026, 4, 8, 10, 0),
        DateTime(2026, 4, 7, 10, 0),
      ];
      expect(calculateStreak(dates, referenceDate: referenceDate), 5);
    });

    test('中间有断档只计算到断档', () {
      // 今天、昨天有记录，前天没有，大前天有
      final dates = [
        DateTime(2026, 4, 11, 10, 0),
        DateTime(2026, 4, 10, 10, 0),
        // 4月9日缺失
        DateTime(2026, 4, 8, 10, 0),
      ];
      expect(calculateStreak(dates, referenceDate: referenceDate), 2);
    });

    test('同一天多条记录只算一天', () {
      final dates = [
        DateTime(2026, 4, 11, 8, 0),
        DateTime(2026, 4, 11, 12, 0),
        DateTime(2026, 4, 11, 20, 0),
        DateTime(2026, 4, 10, 15, 0),
      ];
      expect(calculateStreak(dates, referenceDate: referenceDate), 2);
    });

    test('很久以前的单条记录，今天有读则只计 1', () {
      final dates = [
        DateTime(2026, 4, 11, 10, 0),
        DateTime(2025, 1, 1, 10, 0), // 很久以前
      ];
      expect(calculateStreak(dates, referenceDate: referenceDate), 1);
    });

    test('连续 7 天返回 7', () {
      final dates = List.generate(7, (i) => DateTime(2026, 4, 11 - i, 10, 0));
      expect(calculateStreak(dates, referenceDate: referenceDate), 7);
    });

    test('日期顺序不影响结果', () {
      // 乱序输入
      final dates = [
        DateTime(2026, 4, 9, 10, 0),
        DateTime(2026, 4, 11, 10, 0),
        DateTime(2026, 4, 10, 10, 0),
      ];
      expect(calculateStreak(dates, referenceDate: referenceDate), 3);
    });
  });
}
