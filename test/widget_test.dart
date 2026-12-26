import 'package:flutter_test/flutter_test.dart';
import 'package:shiguangji/core/utils/date_formatter.dart';

void main() {
  group('DateFormatter', () {
    final now = DateTime(2026, 12, 26, 20, 0);

    test('formats today and yesterday relative times', () {
      expect(
        DateFormatter.relativeStreamTime(DateTime(2026, 12, 26, 15, 30), now: now),
        '今天 15:30',
      );
      expect(
        DateFormatter.relativeStreamTime(DateTime(2026, 12, 25, 19, 42), now: now),
        '昨天 19:42',
      );
    });

    test('formats timeline date header and on this day label', () {
      expect(
        DateFormatter.timelineDateHeader(DateTime(2024, 7, 18)),
        '7月18日 · 星期四',
      );
      expect(
        DateFormatter.onThisDayLabel(DateTime(2025, 12, 26), now: now),
        '时光回顾 · 1年前的今天',
      );
      expect(
        DateFormatter.onThisDayLabel(DateTime(2026, 12, 26), now: now),
        isNull,
      );
    });
  });
}
