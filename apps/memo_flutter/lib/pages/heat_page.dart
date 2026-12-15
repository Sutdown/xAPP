import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../prince/art.dart';
import '../prince/heat.dart';
import '../prince/icon.dart';
import '../prince/paper.dart';
import '../prince/tag.dart';
import '../prince/theme.dart';
import '../store.dart';
import '../theme.dart';

/// 足迹 · 统计
///
/// 从侧栏「近三个月」格子区点进来的子页。两种时间尺度：
/// - 按月：一整月的日期热力格（一列一周、一行一天），点某一天看当天写了什么；
/// - 按年：年度汇总（条数 / 天数 / 最长连续）+ 每月条数的横向条形图。
///
/// 纸面排版：不加圆角卡片外壳，分组靠暖棕眉题 + 细线；
/// 切换用文字页签（和底栏同一套短横线）；月历格子压成小圆角方印，
/// 不再是一块块圆角 App 磁贴。配色沿用 [heatColor] 四档暖棕。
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
            const SizedBox(height: 2),
            PrinceTextTabs(
              const ['按月', '按年'],
              index: _byYear ? 1 : 0,
              center: true,
              onTap: (i) => setState(() => _byYear = i == 1),
            ),
            const SizedBox(height: 14),
            if (_byYear) ..._yearView(counts) else ..._monthView(counts),
          ],
        );
      },
    );
  }

  // ---------- 页头 ----------

  /// 页脚的月亮 + 小星：每一个亮起的格子，都是一天走过留下的光点
  Widget _head() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('足迹', style: T.h2),
                SizedBox(height: 7),
                Text(
                  '落过的每一笔，都在这儿亮着一小格',
                  style: TextStyle(fontSize: 12, color: P.ink2, letterSpacing: 0.3),
                ),
              ],
            ),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: const [
              PrinceArt(PrinceArt.moon, height: 60),
              Positioned(
                top: 2,
                left: -8,
                child: PrinceStar(size: 7, color: Color(0xFFEBCB93)),
              ),
            ],
          ),
        ],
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
      const SizedBox(height: 10),
      const PrinceHairline(),
      const SizedBox(height: 9),
      _weekHeader(),
      const SizedBox(height: 7),
      ..._monthGrid(counts, lastVisible, isThisMonth ? now.day : -1),
      const SizedBox(height: 11),
      const PrinceHairline(),
      const SizedBox(height: 10),
      Row(
        children: [
          if (activeDays > 0) ...[
            // 有浇过水的月份，旁边放一只小浇水壶
            const PrinceArt(PrinceArt.wateringCan, height: 16),
            const SizedBox(width: 6),
          ],
          Text(
            activeDays == 0 ? '这个月还没浇过水' : '这个月浇了 $activeDays 天水 · 收下 $entriesTotal 条',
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

  Widget _weekHeader() {
    const names = ['一', '二', '三', '四', '五', '六', '日'];
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i == 6 ? 0 : 5),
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
      if (r > 0) out.add(const SizedBox(height: 5));
      out.add(
        Row(
          children: [
            for (var c = 0; c < 7; c++)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: c == 6 ? 0 : 5),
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

    // 选中：暖棕细框（深色格上换金，保证看得见）；今天：金框。
    // 边框细、圆角小 —— 像日历上圈出来的一天，不是圆角磁贴。
    final Color borderColor;
    final double borderWidth;
    if (isSelected) {
      borderColor = n >= 3 ? P.gold : P.brown;
      borderWidth = 1.5;
    } else if (isToday) {
      borderColor = P.gold;
      borderWidth = 1.2;
    } else {
      borderColor = Colors.transparent;
      borderWidth = 1;
    }

    return AspectRatio(
      aspectRatio: 1,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _selectedDay = DateTime(_month.year, _month.month, day)),
        child: Container(
          decoration: BoxDecoration(
            color: heatColor(n),
            border: Border.all(color: borderColor, width: borderWidth),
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
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 14),
        child: Text(
          '点一格日子，看看那天藏了什么话',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: P.ink2, letterSpacing: 0.2),
        ),
      );
    }

    final dayEntries = widget.store.entries
        .where((e) => e.ts.year == sel.year && e.ts.month == sel.month && e.ts.day == sel.day)
        .toList()
      ..sort((a, b) => b.ts.compareTo(a.ts));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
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
              dayEntries.isEmpty ? '安安静静' : '${dayEntries.length} 条小记',
              style: const TextStyle(fontSize: 11, color: P.ink2),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (dayEntries.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 10, bottom: 8),
            child: Column(
              children: [
                // 没写下什么的日子，一只小绵羊在打盹
                PrinceArt(PrinceArt.sheepSleep, height: 44),
                SizedBox(height: 10),
                Text(
                  '这一天安安静静的，什么也没留下。',
                  style: TextStyle(fontSize: 12.5, color: P.hint, height: 1.5),
                ),
              ],
            ),
          )
        else
          for (final e in dayEntries) _detailRow(e),
      ],
    );
  }

  Widget _detailRow(Entry e) {
    final hm =
        '${e.ts.hour.toString().padLeft(2, '0')}:${e.ts.minute.toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.only(top: 11, bottom: 9),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: P.line)),
      ),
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
      const SizedBox(height: 12),
      _statsStrip(total, activeDays, streak),
      const SizedBox(height: 24),
      PrinceOverline(maxMonth < 12 ? '每月收成 · 1–$maxMonth 月' : '每月收成 · 全年'),
      const SizedBox(height: 8),
      for (var m = 1; m <= maxMonth; m++)
        _monthBar(m, months[m], peak, m == now.month && _year == now.year),
    ];
  }

  /// 年度三个数：上下各一条细线，直接坐在纸上，不套白卡
  Widget _statsStrip(int total, int activeDays, int streak) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: P.line), bottom: BorderSide(color: P.line)),
      ),
      child: Row(
        children: [
          _statCell('$total', '条小记'),
          _vDivider(),
          _statCell('$activeDays', '天落了笔'),
          _vDivider(),
          _statCell('$streak', '最长连写'),
        ],
      ),
    );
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
            // 没记录的月份只留一条极细的纸痕，不铺 4px 空轨道 ——
            // 十一个月的空条并排时会变成一排灰条，压过真正有数据的那一行
            child: count == 0
                ? const PrinceHairline(color: P.line)
                : Container(
                    height: 4,
                    decoration: const BoxDecoration(color: P.track),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: ratio,
                      heightFactor: 1,
                      child: Container(
                        decoration: BoxDecoration(
                          color: isCurrentMonth ? P.gold : P.brown,
                        ),
                      ),
                    ),
                  ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 36,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // 全年最多的那个月，数字前落一颗小星
                if (count == peak && peak > 0) ...[
                  const PrinceStar(size: 6, color: Color(0xFFE2C48D)),
                  const SizedBox(width: 3),
                ],
                Text(
                  '$count',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: count == 0 ? P.hint : P.ink,
                    fontWeight: count == 0 ? FontWeight.w400 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
