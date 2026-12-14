/// 12 小时制开关，由 [AppSettings] 在启动和切换时写入
///
/// 用进程内全局量而不是逐层传参：fmtTime 被十几个地方调用，
/// 为了一个显示细节给每个页面签名都加一个参数，得不偿失。
bool use12Hour = false;

String fmtTime(DateTime t) {
  final m = t.minute.toString().padLeft(2, '0');
  if (!use12Hour) return '${t.hour.toString().padLeft(2, '0')}:$m';
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '${t.hour < 12 ? '上午' : '下午'} $h:$m';
}

String fmtDate(DateTime t) => '${t.year}-${t.month.toString().padLeft(2, '0')}-'
    '${t.day.toString().padLeft(2, '0')}';

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// 周一为一周起点，归一到零时
DateTime weekStart(DateTime t) {
  final d = DateTime(t.year, t.month, t.day);
  return d.subtract(Duration(days: d.weekday - 1));
}

String dayLabel(DateTime t) {
  final now = DateTime.now();
  if (_sameDay(t, now)) return '今天';
  if (_sameDay(t, now.subtract(const Duration(days: 1)))) return '昨天';
  return '${t.month} 月 ${t.day} 日';
}

String weekLabel(DateTime t) {
  final start = weekStart(t);
  final end = start.add(const Duration(days: 6));
  final thisWeek = weekStart(DateTime.now());
  final prefix = _sameDay(start, thisWeek) ? '本周 · ' : '';
  if (start.year != end.year) {
    return '$prefix${start.month}/${start.day} – ${end.year}/${end.month}/${end.day}';
  }
  if (start.month == end.month) {
    return '$prefix${start.month} 月 ${start.day} – ${end.day} 日';
  }
  return '$prefix${start.month}/${start.day} – ${end.month}/${end.day}';
}

String monthLabel(DateTime t) => '${t.year} 年 ${t.month} 月';

/// mode: 0 = 按日，1 = 按周，2 = 按月
String groupLabel(DateTime t, int mode) {
  switch (mode) {
    case 1:
      return weekLabel(t);
    case 2:
      return monthLabel(t);
    default:
      return dayLabel(t);
  }
}
