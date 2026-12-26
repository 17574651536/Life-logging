/// 中文相对时间与手账日期格式化
abstract final class DateFormatter {
  static const _weekdays = [
    '星期一',
    '星期二',
    '星期三',
    '星期四',
    '星期五',
    '星期六',
    '星期日',
  ];

  static String twoDigits(int n) => n.toString().padLeft(2, '0');

  /// 如：今天 15:30 / 昨天 19:42 / 7月18日 09:15 / 2025年7月18日
  static String relativeStreamTime(DateTime dt, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diffDays = today.difference(target).inDays;
    final hm = '${twoDigits(dt.hour)}:${twoDigits(dt.minute)}';

    if (diffDays == 0) return '今天 $hm';
    if (diffDays == 1) return '昨天 $hm';
    if (diffDays == 2) return '前天 $hm';
    if (dt.year == current.year) {
      return '${dt.month}月${dt.day}日 $hm';
    }
    return '${dt.year}年${dt.month}月${dt.day}日';
  }

  /// 如：7月18日 · 星期四
  static String timelineDateHeader(DateTime dt) {
    final wd = _weekdays[dt.weekday - 1];
    return '${dt.month}月${dt.day}日 · $wd';
  }

  /// 如：1年前的今天 / 2年前的今天
  static String? onThisDayLabel(DateTime dt, {DateTime? now}) {
    final current = now ?? DateTime.now();
    if (dt.month == current.month &&
        dt.day == current.day &&
        dt.year < current.year) {
      final years = current.year - dt.year;
      return '时光回顾 · $years年前的今天';
    }
    return null;
  }

  static int monthDayKey(DateTime dt) => dt.month * 100 + dt.day;

  /// 如：2026年 12月
  static String yearMonthHeader(DateTime dt) => '${dt.year}年 ${dt.month}月';

  /// 如：2026年12月26日 · 星期六 15:30
  static String fullDetailTime(DateTime dt) {
    final wd = _weekdays[dt.weekday - 1];
    final hm = '${twoDigits(dt.hour)}:${twoDigits(dt.minute)}';
    return '${dt.year}年${dt.month}月${dt.day}日 · $wd $hm';
  }

  /// 是否同一自然日
  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
