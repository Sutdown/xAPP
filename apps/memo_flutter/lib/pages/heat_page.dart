import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../prince/art.dart';
import '../prince/card.dart';
import '../prince/heat.dart';
import '../prince/icon.dart';
import '../prince/tag.dart';
import '../prince/theme.dart';
import '../store.dart';
import '../theme.dart';

/// 足迹 · 统计
///
/// 从侧栏「近半年」格子区点进来的子页。两种时间尺度：
/// - 按月：一整月的日期热力格（一列一周、一行一天），点某一天看当天写了什么；
/// - 按年：年度汇总（条数 / 天数 / 最长连续）+ 每月条数的横向条形图。
///
/// 配色沿用 [heatColor] 四档暖棕，和侧栏 mini 月历同一套含义。
/// 未来日期不画格、未来月份不出条 —— 没有发生的时间不该占版面。
class HeatPage extends StatefulWidget {
  final Store store;
  const HeatPage({super.key, required this.store});

  @override
  State<HeatPage> createState() => _HeatPageState();
}

class _HeatPageState extends State<HeatPage> {
  bool _byYear = false;
  late DateTime _month;
  late int _year;
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month, 1);
    _year = now.year;
    _selectedDay = DateTime(now.year, now.month, now.day);
  }

  DateTime get _currentMonth {
    final now = DateTime.now();
    return DateTime(now.year, now.month, 1);
  }

  DateTime get _minMonth {
    final first = widget.store.firstEntryDay;
    final cur = _currentMonth;
    if (first == null) return cur;
    final f = DateTime(first.year, first.month, 1);
    return f.isAfter(cur) ? cur : f;
  }

  int get _minYear {
    final first = widget.store.firstEntryDay;
    final now = DateTime.now().year;
    if (first == null) return now;
    return first.year > now ? now : first.year;
  }

  void _moveMonth(int delta) {
    final next = DateTime(_month.year, _month.month + delta, 1);
    if (next.isAfter(_currentMonth) || next.isBefore(_minMonth)) return;
    final counts = widget.store.dayCounts;
    setState(() {
      _month = next;
      _selectedDay = _defaultSelection(next, counts);
    });
  }

  DateTime? _defaultSelection(DateTime month, Map<DateTime, int> counts) {
    final now = DateTime.now();
    if (month.year == now.year && month.month == now.month) {
      return DateTime(now.year, now.month, now.day);
    }
    final total = DateTime(month.year, month.month + 1, 0).day;
    for (var d = total; d >= 1; d--) {
      if ((counts[DateTime(month.year, month.month, d)] ?? 0) > 0) {
        return DateTime(month.year, month.month, d);
      }
    }
    return null;
  }

  void _moveYear(int delta) {
    final next = _year + delta;
    if (next > DateTime.now().year || next < _minYear) return;
    setState(() => _year = next);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final counts = widget.store.dayCounts;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _head(),
            Center(child: _segmented()),
            const SizedBox(height: 18),
            if (_byYear) ..._yearView(counts) else ..._monthView(counts),
          ],
        );
      },
    );
  }

  // ---------- 页头 ----------

  /// 「足迹」这个名字本身没有画面，让玫瑰来承担：
  /// 每一格都是浇过水的日子，玫瑰是浇灌的结果 ——
  /// 那颗星球上唯一需要每天照顾的东西。
  Widget _head() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('足迹', style: T.h2),
                SizedBox(height: 7),
                Text(
                  '每次落笔，都在这里留一格',
                  style: TextStyle(fontSize: 12, color: P.ink2, letterSpacing: 0.3),
                ),
              ],
            ),
          ),
          const PrinceArt(PrinceArt.rose, height: 66),
        ],
      ),
    );
  }

  // ---------- 顶部切换：按月 / 按年 ----------

  Widget _segmented() {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: P.card,
        borderRadius: princeRadiusPill,
        border: Border.all(color: P.cardLine, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _segItem('按月', !_byYear, () => setState(() => _byYear = false)),
          _segItem('按年', _byYear, () => setState(() => _byYear = true)),
        ],
      ),
    );
  }

  Widget _segItem(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
        decoration: BoxDecoration(
          color: active ? P.brown : Colors.transparent,
          borderRadius: princeRadiusPill,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            letterSpacing: 0.4,
            color: active ? Colors.white : P.ink2,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  // ---------- 翻页头（月份 / 年份共用） ----------

  Widget _stepper({
    required String label,
    required VoidCallback? onPrev,
    required VoidCallback? onNext,
  }) {
    return Row(
      children: [
        _arrow(PrinceGlyph.back, onPrev),
        Expanded(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              color: P.ink,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.3,
            ),
          ),
        ),
        _arrow(PrinceGlyph.chevron, onNext),
      ],
    );
  }

  Widget _arrow(PrinceGlyph glyph, VoidCallback? onTap) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 40,
        height: 40,
        child: Center(
          child: PrinceIcon(glyph, size: 17, color: enabled ? P.brown : P.faint, stroke: 1.6),
        ),
      ),
    );
  }

  // ---------- 按月视图 ----------

  List<Widget> _monthView(Map<DateTime, int> counts) {
    final now = DateTime.now();
    final total = DateTime(_month.year, _month.month + 1, 0).day;
    final isThisMonth = _month.year == now.year && _month.month == now.month;
    final lastVisible = isThisMonth ? now.day : total;

    // 本月有记录的天数 / 总条数（只数已发生的日子）
    var activeDays = 0;
    var entriesTotal = 0;
    for (var d = 1; d <= lastVisible; d++) {
      final n = counts[DateTime(_month.year, _month.month, d)] ?? 0;
      if (n > 0) {
        activeDays++;
        entriesTotal += n;
      }
    }

    final canPrev = _month.isAfter(_minMonth);
    final canNext = _month.isBefore(_currentMonth);

    return [
      _stepper(
        label: '${_month.year} 年 ${_month.month} 月',
        onPrev: canPrev ? () => _moveMonth(-1) : null,
        onNext: canNext ? () => _moveMonth(1) : null,
      ),
      const SizedBox(height: 14),
      _monthPaper(counts, lastVisible, isThisMonth ? now.day : -1),
      const SizedBox(height: 14),
      Row(
        children: [
          Text(
            activeDays == 0 ? '这个月还没浇过水' : '浇灌了 $activeDays 天 · 共 $entriesTotal 条',
            style: const TextStyle(fontSize: 11.5, color: P.ink2, letterSpacing: 0.2),
          ),
          const Spacer(),
          const PrinceHeatLegend(cell: 8, gap: 3, denseLabels: true),
        ],
      ),
      const SizedBox(height: 18),
      _dayDetail(counts),
    ];
  }

  /// 一整月的日历纸：周表头和格子装进同一张米黄卡。
  /// 分开摆的时候，表头和格子在纸面上是两片，读之前得先自己对齐；
  /// 装进一张纸，它才是一张月历，而不是一堆色块。
  Widget _monthPaper(Map<DateTime, int> counts, int lastVisible, int today) {
    return PrinceCard(
      color: P.creamCard,
      borderColor: P.creamLine,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _weekHeader(),
          const SizedBox(height: 10),
          ..._monthGrid(counts, lastVisible, today),
        ],
      ),
    );
  }

  Widget _weekHeader() {
    const names = ['一', '二', '三', '四', '五', '六', '日'];
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i == 6 ? 0 : 6),
              child: Center(
                child: Text(
                  names[i],
                  style: const TextStyle(fontSize: 10.5, color: P.hint, letterSpacing: 0.4),
                ),
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _monthGrid(Map<DateTime, int> counts, int lastVisible, int today) {
    final offset = _month.weekday - 1; // 1 号是周几（0 = 周一）
    final rows = ((lastVisible + offset) / 7).ceil();
    final out = <Widget>[];

    for (var r = 0; r < rows; r++) {
      if (r > 0) out.add(const SizedBox(height: 8));
      out.add(
        Row(
          children: [
            for (var c = 0; c < 7; c++)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: c == 6 ? 0 : 6),
                  child: _dayCell(r * 7 + c - offset + 1, lastVisible, today, counts),
                ),
              ),
          ],
        ),
      );
    }
    return out;
  }

  Widget _dayCell(int day, int lastVisible, int today, Map<DateTime, int> counts) {
    // 月初空格、以及当月还没到的日子：不画，不占视觉位置
    if (day < 1 || day > lastVisible) return const SizedBox.shrink();

    final n = counts[DateTime(_month.year, _month.month, day)] ?? 0;
    final sel = _selectedDay;
    final isSelected = sel != null &&
        sel.year == _month.year &&
        sel.month == _month.month &&
        sel.day == day;
    final isToday = day == today;

    final Color borderColor;
    if (isSelected) {
      // 选中是「你正在看这一天」，和记了几条无关 —— 统一暖棕
      borderColor = P.brown;
    } else if (isToday) {
      borderColor = P.gold;
    } else {
      borderColor = Colors.transparent;
    }

    return AspectRatio(
      aspectRatio: 1,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _selectedDay = DateTime(_month.year, _month.month, day)),
        child: Container(
          decoration: BoxDecoration(
            color: heatColor(n),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor, width: isSelected ? 1.8 : 1.2),
          ),
          alignment: Alignment.center,
          child: Text(
            '$day',
            style: TextStyle(
              fontSize: 12.5,
              height: 1,
              fontWeight: isSelected || isToday ? FontWeight.w600 : FontWeight.w500,
              color: n >= 3 ? Colors.white : (n == 0 ? P.ink2 : P.ink),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dayDetail(Map<DateTime, int> counts) {
    final sel = _selectedDay;
    if (sel == null) {
      return const PrinceCard(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Text(
          '点日历上的一天，看看那天写了什么',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: P.ink2, letterSpacing: 0.2),
        ),
      );
    }

    final dayEntries = widget.store.entries
        .where((e) => e.ts.year == sel.year && e.ts.month == sel.month && e.ts.day == sel.day)
        .toList()
      ..sort((a, b) => b.ts.compareTo(a.ts));

    return PrinceCard(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                '${sel.month} 月 ${sel.day} 日 · ${_weekName(sel)}',
                style: const TextStyle(
                  fontSize: 14,
                  color: P.ink,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
              const Spacer(),
              Text(
                dayEntries.isEmpty ? '没有记录' : '${dayEntries.length} 条',
                style: const TextStyle(fontSize: 11, color: P.ink2),
              ),
            ],
          ),
          if (dayEntries.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 14, bottom: 12),
              child: Text(
                '这天没有写下什么。',
                style: TextStyle(fontSize: 12.5, color: P.hint, height: 1.5),
              ),
            )
          else
            for (final e in dayEntries) _detailRow(e),
        ],
      ),
    );
  }

  Widget _detailRow(Entry e) {
    final hm =
        '${e.ts.hour.toString().padLeft(2, '0')}:${e.ts.minute.toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 40,
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                hm,
                style: const TextStyle(fontSize: 11.5, color: P.brown, letterSpacing: 0.3),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.text,
                  style: const TextStyle(fontSize: 13.5, color: P.ink, height: 1.65),
                ),
                const SizedBox(height: 5),
                PrinceTag(e.tag, tone: _toneOf(e.tag), dense: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 标签色跟着名字走，不按顺序轮 —— 和记录页同一张表，
  /// 同一个分类在哪个页面都是同一个颜色。
  PrinceTone _toneOf(String tag) {
    const fixed = {
      '日常': PrinceTone.blue,
      '学习': PrinceTone.lilac,
      '想法': PrinceTone.gold,
      '工作': PrinceTone.rose,
    };
    return fixed[tag] ??
        const [PrinceTone.blue, PrinceTone.lilac, PrinceTone.gold, PrinceTone.rose]
            [tag.hashCode.abs() % 4];
  }

  String _weekName(DateTime d) {
    const names = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    return names[(d.weekday - 1).clamp(0, 6)];
  }

  // ---------- 按年视图 ----------

  List<Widget> _yearView(Map<DateTime, int> counts) {
    final now = DateTime.now();
    final months = widget.store.yearMonthCounts(_year);
    final total = months.skip(1).fold<int>(0, (a, b) => a + b);
    final activeDays = widget.store.activeDaysInYear(_year);
    final streak = widget.store.longestStreak(_year);
    final maxMonth = _year == now.year ? now.month : 12;

    final canPrev = _year > _minYear;
    final canNext = _year < now.year;

    var peak = 0;
    for (var m = 1; m <= maxMonth; m++) {
      if (months[m] > peak) peak = months[m];
    }

    return [
      _stepper(
        label: '$_year 年',
        onPrev: canPrev ? () => _moveYear(-1) : null,
        onNext: canNext ? () => _moveYear(1) : null,
      ),
      const SizedBox(height: 14),
      PrinceCard(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
        child: Row(
          children: [
            _statCell('$total', '条记录'),
            _vDivider(),
            _statCell('$activeDays', '天有记录'),
            _vDivider(),
            _statCell('$streak', '最长连续'),
          ],
        ),
      ),
      const SizedBox(height: 14),
      PrinceCard(
        padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text(
                  '每月记录',
                  style: TextStyle(
                    fontSize: 12,
                    color: P.ink2,
                    letterSpacing: 0.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                Text(
                  maxMonth < 12 ? '1–$maxMonth 月' : '全年',
                  style: const TextStyle(fontSize: 10.5, color: P.hint, letterSpacing: 0.3),
                ),
              ],
            ),
            const SizedBox(height: 14),
            for (var m = 1; m <= maxMonth; m++) _monthBar(m, months[m], peak, m == now.month && _year == now.year),
          ],
        ),
      ),
    ];
  }

  Widget _statCell(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              color: P.ink,
              fontWeight: FontWeight.w400,
              letterSpacing: -0.3,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 5),
          Text(label, style: const TextStyle(fontSize: 10.5, color: P.ink2, letterSpacing: 0.2)),
        ],
      ),
    );
  }

  Widget _vDivider() => Container(width: 1, height: 26, color: P.line);

  Widget _monthBar(int month, int count, int peak, bool isCurrentMonth) {
    final ratio = peak == 0 ? 0.0 : count / peak;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '$month 月',
              style: TextStyle(
                fontSize: 11,
                color: isCurrentMonth ? P.brown : P.ink2,
                fontWeight: isCurrentMonth ? FontWeight.w600 : FontWeight.w400,
                letterSpacing: 0.2,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Container(
              height: 8,
              decoration: BoxDecoration(
                color: P.track,
                borderRadius: BorderRadius.circular(4),
              ),
              child: count == 0
                  ? null
                  : FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: ratio,
                      heightFactor: 1,
                      child: Container(
                        decoration: BoxDecoration(
                          color: isCurrentMonth ? P.gold : P.brown,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 26,
            child: Text(
              '$count',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 11.5,
                color: count == 0 ? P.hint : P.ink,
                fontWeight: count == 0 ? FontWeight.w400 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
