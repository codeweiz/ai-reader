/// 阅读位置编解码工具单元测试
///
/// 验证 encodeReadingPosition / decodeReadingPosition 的正确性，
/// 包括正常路径、边界情况和往返一致性。
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/core/reading_position.dart';

void main() {
  group('encodeReadingPosition', () {
    test('第一章开头应编码为 0.0', () {
      final result = encodeReadingPosition(
        chapterIndex: 0,
        scrollFraction: 0.0,
        totalChapters: 10,
      );
      expect(result, 0.0);
    });

    test('最后一章末尾应编码为接近 1.0', () {
      final result = encodeReadingPosition(
        chapterIndex: 9,
        scrollFraction: 1.0,
        totalChapters: 10,
      );
      expect(result, 1.0);
    });

    test('中间章节中间位置应编码正确', () {
      // 第 5 章（索引 4），滚动 50%，共 10 章
      // position = (4 + 0.5) / 10 = 0.45
      final result = encodeReadingPosition(
        chapterIndex: 4,
        scrollFraction: 0.5,
        totalChapters: 10,
      );
      expect(result, closeTo(0.45, 1e-10));
    });

    test('只有一章时，编码等于 scrollFraction', () {
      final result = encodeReadingPosition(
        chapterIndex: 0,
        scrollFraction: 0.7,
        totalChapters: 1,
      );
      expect(result, closeTo(0.7, 1e-10));
    });

    test('totalChapters 为 0 时应返回 0.0', () {
      final result = encodeReadingPosition(
        chapterIndex: 0,
        scrollFraction: 0.5,
        totalChapters: 0,
      );
      expect(result, 0.0);
    });

    test('负数 totalChapters 应返回 0.0', () {
      final result = encodeReadingPosition(
        chapterIndex: 0,
        scrollFraction: 0.5,
        totalChapters: -1,
      );
      expect(result, 0.0);
    });

    test('chapterIndex 超出范围应被 clamp', () {
      // chapterIndex = 15，totalChapters = 10 → clamp 到 9
      final result = encodeReadingPosition(
        chapterIndex: 15,
        scrollFraction: 0.0,
        totalChapters: 10,
      );
      expect(result, closeTo(0.9, 1e-10));
    });

    test('负数 chapterIndex 应被 clamp 到 0', () {
      final result = encodeReadingPosition(
        chapterIndex: -1,
        scrollFraction: 0.5,
        totalChapters: 10,
      );
      expect(result, closeTo(0.05, 1e-10));
    });

    test('scrollFraction 超出 0~1 范围应被 clamp', () {
      final overResult = encodeReadingPosition(
        chapterIndex: 0,
        scrollFraction: 1.5,
        totalChapters: 10,
      );
      expect(overResult, closeTo(0.1, 1e-10));

      final underResult = encodeReadingPosition(
        chapterIndex: 0,
        scrollFraction: -0.5,
        totalChapters: 10,
      );
      expect(underResult, closeTo(0.0, 1e-10));
    });

    test('返回值始终在 0.0 ~ 1.0 范围内', () {
      // 多种组合都应在范围内
      for (int ch = 0; ch < 20; ch++) {
        for (double frac = -0.5; frac <= 1.5; frac += 0.25) {
          final result = encodeReadingPosition(
            chapterIndex: ch,
            scrollFraction: frac,
            totalChapters: 10,
          );
          expect(result, greaterThanOrEqualTo(0.0));
          expect(result, lessThanOrEqualTo(1.0));
        }
      }
    });
  });

  group('decodeReadingPosition', () {
    test('position 0.0 应解码为第一章开头', () {
      final result = decodeReadingPosition(position: 0.0, totalChapters: 10);
      expect(result.chapterIndex, 0);
      expect(result.scrollFraction, 0.0);
    });

    test('position 1.0 应解码为最后一章末尾', () {
      final result = decodeReadingPosition(position: 1.0, totalChapters: 10);
      expect(result.chapterIndex, 9);
      expect(result.scrollFraction, closeTo(1.0, 1e-10));
    });

    test('中间位置应解码正确', () {
      // position = 0.45, totalChapters = 10
      // scaled = 4.5 → chapter = 4, fraction = 0.5
      final result = decodeReadingPosition(position: 0.45, totalChapters: 10);
      expect(result.chapterIndex, 4);
      expect(result.scrollFraction, closeTo(0.5, 1e-10));
    });

    test('只有一章时，scrollFraction 等于 position', () {
      final result = decodeReadingPosition(position: 0.7, totalChapters: 1);
      expect(result.chapterIndex, 0);
      expect(result.scrollFraction, closeTo(0.7, 1e-10));
    });

    test('totalChapters 为 0 时应返回默认值', () {
      final result = decodeReadingPosition(position: 0.5, totalChapters: 0);
      expect(result.chapterIndex, 0);
      expect(result.scrollFraction, 0.0);
    });

    test('负数 totalChapters 应返回默认值', () {
      final result = decodeReadingPosition(position: 0.5, totalChapters: -1);
      expect(result.chapterIndex, 0);
      expect(result.scrollFraction, 0.0);
    });

    test('position 超出 0~1 范围应被 clamp', () {
      final overResult = decodeReadingPosition(
        position: 1.5,
        totalChapters: 10,
      );
      expect(overResult.chapterIndex, 9);
      expect(overResult.scrollFraction, closeTo(1.0, 1e-10));

      final underResult = decodeReadingPosition(
        position: -0.5,
        totalChapters: 10,
      );
      expect(underResult.chapterIndex, 0);
      expect(underResult.scrollFraction, 0.0);
    });

    test('章节边界上的值应正确归属', () {
      // position = 0.3, totalChapters = 10
      // scaled = 3.0 → chapter = 3, fraction = 0.0（第 4 章开头）
      final result = decodeReadingPosition(position: 0.3, totalChapters: 10);
      expect(result.chapterIndex, 3);
      expect(result.scrollFraction, closeTo(0.0, 1e-10));
    });
  });

  group('编码 → 解码往返一致性', () {
    test('编码后解码应还原原始值', () {
      const totalChapters = 10;
      // 使用整数步进避免浮点累积误差（i/10.0 比 frac += 0.1 更精确）
      // 注意：scrollFraction = 1.0 对于非最后一章是边界情况，
      // "章节 N 末尾" 等价于 "章节 N+1 开头"，解码后 chapter 会变为 N+1。
      // 因此非最后一章只测试 [0, 0.9]，最后一章测试 [0, 1.0]。
      final fractions = [for (int i = 0; i <= 9; i++) i / 10.0];

      for (int ch = 0; ch < totalChapters; ch++) {
        final testFracs = ch == totalChapters - 1
            ? [...fractions, 1.0]
            : fractions;

        for (final frac in testFracs) {
          final encoded = encodeReadingPosition(
            chapterIndex: ch,
            scrollFraction: frac,
            totalChapters: totalChapters,
          );
          final decoded = decodeReadingPosition(
            position: encoded,
            totalChapters: totalChapters,
          );

          expect(decoded.chapterIndex, ch, reason: '章节 $ch, 滚动 $frac: 章节索引应还原');
          expect(
            decoded.scrollFraction,
            closeTo(frac, 1e-9),
            reason: '章节 $ch, 滚动 $frac: 滚动百分比应还原',
          );
        }
      }
    });

    test('非最后章节 scrollFraction=1.0 应解码为下一章开头', () {
      // "章节 3 末尾"编码后 = "章节 4 开头"，这是预期行为
      const totalChapters = 10;
      final encoded = encodeReadingPosition(
        chapterIndex: 3,
        scrollFraction: 1.0,
        totalChapters: totalChapters,
      );
      final decoded = decodeReadingPosition(
        position: encoded,
        totalChapters: totalChapters,
      );
      // (3 + 1.0) / 10 = 0.4 → 0.4 * 10 = 4.0 → chapter 4, fraction 0.0
      expect(decoded.chapterIndex, 4);
      expect(decoded.scrollFraction, closeTo(0.0, 1e-10));
    });

    test('大量章节数时往返仍一致', () {
      const totalChapters = 500;
      final testCases = [
        (0, 0.0),
        (0, 0.5),
        (249, 0.33),
        (499, 0.99),
        (499, 1.0),
        (100, 0.0),
      ];

      for (final (ch, frac) in testCases) {
        final encoded = encodeReadingPosition(
          chapterIndex: ch,
          scrollFraction: frac,
          totalChapters: totalChapters,
        );
        final decoded = decodeReadingPosition(
          position: encoded,
          totalChapters: totalChapters,
        );

        expect(decoded.chapterIndex, ch, reason: '500 章中第 $ch 章: 章节索引应还原');
        expect(
          decoded.scrollFraction,
          closeTo(frac, 1e-6),
          reason: '500 章中第 $ch 章 滚动 $frac: 滚动百分比应还原',
        );
      }
    });

    test('两章时往返一致', () {
      const totalChapters = 2;

      final encoded = encodeReadingPosition(
        chapterIndex: 1,
        scrollFraction: 0.5,
        totalChapters: totalChapters,
      );
      // (1 + 0.5) / 2 = 0.75
      expect(encoded, closeTo(0.75, 1e-10));

      final decoded = decodeReadingPosition(
        position: encoded,
        totalChapters: totalChapters,
      );
      expect(decoded.chapterIndex, 1);
      expect(decoded.scrollFraction, closeTo(0.5, 1e-10));
    });
  });

  group('DecodedPosition', () {
    test('相同值的 DecodedPosition 应相等', () {
      const a = DecodedPosition(chapterIndex: 3, scrollFraction: 0.5);
      const b = DecodedPosition(chapterIndex: 3, scrollFraction: 0.5);
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });

    test('不同值的 DecodedPosition 不应相等', () {
      const a = DecodedPosition(chapterIndex: 3, scrollFraction: 0.5);
      const b = DecodedPosition(chapterIndex: 4, scrollFraction: 0.5);
      const c = DecodedPosition(chapterIndex: 3, scrollFraction: 0.6);
      expect(a, isNot(equals(b)));
      expect(a, isNot(equals(c)));
    });

    test('toString 应包含关键信息', () {
      const pos = DecodedPosition(chapterIndex: 3, scrollFraction: 0.5);
      expect(pos.toString(), contains('3'));
      expect(pos.toString(), contains('0.5'));
    });
  });
}
