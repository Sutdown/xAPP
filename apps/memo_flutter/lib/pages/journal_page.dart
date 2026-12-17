import 'package:material_ui/material_ui.dart';

import '../export_all.dart';
import '../fmt.dart';
import '../models.dart';
import '../prince/art.dart';
import '../prince/empty.dart';
import '../prince/icon.dart';
import '../prince/tag.dart';
import '../prince/theme.dart';
import '../store.dart';
import '../theme.dart';
import 'compose_page.dart';

class JournalPage extends StatefulWidget {
  final Store store;

  /// 点底部「更早的日记」时打开足迹页（侧栏统计也是同一页）
  final VoidCallback? onOpenStats;

  const JournalPage({super.key, required this.store, this.onOpenStats});

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();

  /// 当前查看的分类：null = 全部
  String? _filter;

  /// 新记录写进哪个分类。切到「全部」时这里保留上一次的真实分类
  String _tag = '日常';

  /// 记录页只摊开近一个月（含今天共 30 天）；
  /// 更早的日记收进「足迹」里按月翻，列表才不会越写越长。
  static const _recentDays = 30;

  /// 往下翻过一屏后，右下角浮出「今天」，点一下回到顶部
  bool _showTop = false;

  DateTime get _recentStart {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day).subtract(const Duration(days: _recentDays - 1));
  }

  /// 标签可能被删掉，回退到第一个可用标签
  String get _activeTag => widget.store.tags.contains(_tag) ? _tag : widget.store.tags.first;

  /// 分类被改名或删掉时，筛选自动退回「全部」
  String? get _activeFilter =>
      (_filter != null && widget.store.tags.contains(_filter)) ? _filter : null;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onScroll() {
    final show = _scroll.hasClients && _scroll.offset > 420;
    if (show != _showTop) setState(() => _showTop = show);
  }

  void _scrollToToday() {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(0, duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
  }

  void _openStats() => widget.onOpenStats?.call();

  void _save() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    widget.store.addEntry(text, _activeTag);
    _ctrl.clear();
    FocusScope.of(context).unfocus();
    _scrollToToday();
  }

  /// 进整页写：带上药丸里已经写的草稿，回来保存成功后清掉草稿
  Future<void> _openCompose() async {
    FocusScope.of(context).unfocus();
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ComposePage(
          store: widget.store,
          initialTag: _activeTag,
          initialText: _ctrl.text,
        ),
      ),
    );
    if (!mounted) return;
    if (saved == true) {
      _ctrl.clear();
      _scrollToToday();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final all = [...widget.store.entries]..sort((a, b) => b.ts.compareTo(a.ts));
        final start = _recentStart;
        final recent = all.where((e) => !e.ts.isBefore(start)).toList();
        final olderCount = all.length - recent.length;
        final f = _activeFilter;
        final items = f == null ? recent : recent.where((e) => e.tag == f).toList();

        // 拍平成一行一个的轻量模型：交给 ListView.builder 按需创建 widget，
        // 不再每次 build 都把整月每条都实例化一遍。
        final rows = <_JItem>[_JHead(recent.length), const _JCompose()];
        if (items.isEmpty) {
          if (all.isEmpty) {
            rows.add(const _JEmptyAll());
          } else if (recent.isEmpty) {
            rows.add(_JEmptyRecent(olderCount));
          } else {
            rows.add(const _JEmptyTag());
          }
        } else {
          // 按天分组：一天多条 → 天头承担日期；一天只有一条 → 日期并进行内，
          // 不让天头比正文还重（疏的日子越分越散）
          var i = 0;
          while (i < items.length) {
            final day = items[i].ts;
            var j = i + 1;
            while (j < items.length && _sameDay(items[j].ts, day)) {
              j++;
            }
            final count = j - i;
            if (count > 1) {
              rows.add(_JDay(day, count));
              for (var k = i; k < j; k++) {
                rows.add(_JEntry(items[k], withDate: false));
              }
            } else {
              rows.add(_JEntry(items[i], withDate: true));
            }
            i = j;
          }
        }
        if (olderCount > 0 && !(items.isEmpty && recent.isEmpty)) {
          rows.add(_JOlder(olderCount));
        }
        rows.add(const _JExport());

        return Stack(
          children: [
            ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              itemCount: rows.length,
              itemBuilder: (context, i) {
                final row = rows[i];
                return switch (row) {
                  _JHead(:final count) => _head(count),
                  _JCompose() => _compose(),
                  _JDay(:final day, :final count) => _dayHeader(day, count),
                  _JEntry(:final entry, :final withDate) =>
                    _entryRow(entry, withDate: withDate),
                  _JEmptyAll() => _empty(),
                  _JEmptyRecent(:final older) => _recentEmpty(older),
                  _JEmptyTag() => _tagEmpty(),
                  _JOlder(:final count) => _olderHint(count),
                  _JExport() => _exportRow(),
                };
              },
            ),
            // 翻远了右下角浮出的直角小纸片「今天」
            if (_showTop)
              Positioned(
                right: 16,
                bottom: 14,
                child: GestureDetector(
                  onTap: _scrollToToday,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: P.card,
                      border: Border.all(color: P.line2),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.arrow_upward_rounded, size: 13, color: P.brown),
                        SizedBox(width: 4),
                        Text(
                          '今天',
                          style: TextStyle(
                            fontSize: 11,
                            color: P.brown,
                            letterSpacing: 0.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  // ---------- 页头：一整幅水彩 + 时间 ----------

  Widget _head(int recentCount) {
    final now = DateTime.now();

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: PrincePageHead(
        asset: PrinceArt.princeFox,
        height: 176,
        cloud: true,
        footer: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // 时刻旁的小记号：入夜挂一弯月牙，白天落一颗小星
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _momentMark(now.hour),
              ),
              const SizedBox(width: 8),
              Text(
                '${now.hour.toString().padLeft(2, '0')} : ${now.minute.toString().padLeft(2, '0')}',
                style: T.h1,
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('${_weekName(now)} · 近一月 $recentCount 条', style: T.note),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 时间旁的时辰记号：19 点到次日 6 点是一弯月牙，其余时候是一颗小星
  Widget _momentMark(int hour) {
    final night = hour >= 19 || hour < 6;
    return night
        ? const PrinceArt(PrinceArt.moon, height: 15)
        : const PrinceStar(size: 9, color: Color(0xFFE2C48D));
  }

  String _weekName(DateTime d) {
    const names = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    return names[(d.weekday - 1).clamp(0, 6)];
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// 左列日期：今天 / 昨天说人话，再往前才用 m/d；跨年的条目补上年份，
  /// 免得同一列里出现两个「12/16」分不清
  String _dateText(DateTime t) {
    final now = DateTime.now();
    if (_sameDay(t, now)) return '今天';
    if (_sameDay(t, now.subtract(const Duration(days: 1)))) return '昨天';
    if (t.year == now.year) return '${t.month}/${t.day}';
    return '${t.year}/${t.month}/${t.day}';
  }

  static const _rowDateStyle = TextStyle(fontSize: 10, color: P.hint, letterSpacing: 0.2);

  /// 时间列只有 40 宽，放不下「2026/12/16」这样的整串（约 50px，会折行）；
  /// 跨年条目拆成上下两行：小字年份 + m/d，既分得清年份又不挤
  List<Widget> _dateColumn(DateTime t) {
    final now = DateTime.now();
    if (_sameDay(t, now)) {
      return const [Text('今天', maxLines: 1, softWrap: false, style: _rowDateStyle)];
    }
    if (_sameDay(t, now.subtract(const Duration(days: 1)))) {
      return const [Text('昨天', maxLines: 1, softWrap: false, style: _rowDateStyle)];
    }
    if (t.year == now.year) {
      return [
        Text('${t.month}/${t.day}', maxLines: 1, softWrap: false, style: _rowDateStyle),
      ];
    }
    return [
      Text(
        '${t.year}',
        maxLines: 1,
        softWrap: false,
        style: _rowDateStyle.copyWith(fontSize: 9, color: P.faint, height: 1.2),
      ),
      Text(
        '${t.month}/${t.day}',
        maxLines: 1,
        softWrap: false,
        style: _rowDateStyle,
      ),
    ];
  }

  // ---------- 输入卡 ----------

  Widget _compose() {
    final tags = widget.store.tags;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 纸面输入行：底下一道细线，不再给输入框套圆角药丸
          Container(
            padding: const EdgeInsets.only(left: 2),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: P.line2)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    focusNode: _focus,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _save(),
                    style: const TextStyle(fontSize: 14, color: P.ink, height: 1.5),
                    decoration: InputDecoration(
                      hintText: '记进「$_activeTag」… 此刻在想什么？',
                      hintStyle: const TextStyle(fontSize: 13.5, color: P.hint),
                      border: InputBorder.none,
                      isCollapsed: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                // 展开：进整页写，输入行里的草稿会一起带过去
                GestureDetector(
                  onTap: _openCompose,
                  behavior: HitTestBehavior.opaque,
                  child: const SizedBox(
                    width: 32,
                    height: 36,
                    child: Center(
                      child: Icon(Icons.open_in_full_rounded, size: 15, color: P.ink2),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: _save,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    width: 34,
                    height: 34,
                    color: P.brown,
                    child: const Icon(Icons.arrow_upward_rounded, size: 17, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // 分类行：文字页签的语法，选中暖棕 + 短横线，不套胶囊框；
          // 长按任意分类进编辑（改名 / 删除 / 新增）
          Wrap(
            spacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _tagChip(null),
              for (final t in tags) _tagChip(t),
              GestureDetector(
                onTap: _manageTags,
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                  child: PrinceIcon(PrinceGlyph.plus, size: 14, color: P.ink2),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 分类色固定跟着名字走，不按顺序轮 ——
  /// 以前是按 index 奇偶分配，删掉一个标签整列颜色全体错位，
  /// 颜色和含义再也对不上（同色不同义、异色无规律，眼睛会一直找规律）
  PrinceTone _toneOf(String tag) {
    const fixed = {
      '日常': PrinceTone.blue,
      '学习': PrinceTone.lilac,
      '想法': PrinceTone.gold,
      '工作': PrinceTone.rose,
    };
    // 自建标签名字不固定，用名字哈希取稳定色：改名才换，不随顺序跳
    return fixed[tag] ??
        const [PrinceTone.blue, PrinceTone.lilac, PrinceTone.gold, PrinceTone.rose]
            [tag.hashCode.abs() % 4];
  }

  /// 行内只需要「一点颜色」，不要整块淡底 —— 色块盖过正文，标签就变成了主体
  Color _toneDot(PrinceTone t) => switch (t) {
        PrinceTone.brown => P.brown,
        PrinceTone.blue => P.blue,
        PrinceTone.lilac => P.lilac,
        PrinceTone.gold => P.gold,
        PrinceTone.rose => P.rose,
        PrinceTone.plain => P.faint,
      };

  /// 分类页签：纸面上的字，选中暖棕 + 一条短横线，
  /// 不再用实心胶囊 —— 一个筛选不值得在纸上压一块色块。
  Widget _tagChip(String? t) {
    final on = _activeFilter == t;
    return GestureDetector(
      onTap: () => setState(() {
        _filter = t;
        if (t != null) _tag = t;
      }),
      onLongPress: t == null ? null : _manageTags,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              t ?? '全部',
              style: TextStyle(
                fontSize: 12.5,
                letterSpacing: 0.4,
                color: on ? P.brown : P.ink2,
                fontWeight: on ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            const SizedBox(height: 4),
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              width: on ? 14 : 0,
              height: 2,
              color: P.brown,
            ),
          ],
        ),
      ),
    );
  }

  // ---------- 列表 ----------

  /// 天头：「今天 · 周二 ————— 3 条」。
  ///
  /// 引导线是这段唯一的分段手段 —— 行与行之间不再画线。
  /// 线的深浅分两级：天头用 line2（略深），轴线用 line（极淡），
  /// 两种同色的话，分组和分隔就分不出来了。
  Widget _dayHeader(DateTime day, int count) {
    final today = _sameDay(day, DateTime.now());
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 9),
      child: Row(
        children: [
          Text(
            '${_dateText(day)} · ${_weekName(day)}',
            style: TextStyle(
              fontSize: 11.5,
              letterSpacing: 0.5,
              color: today ? C.accent : P.ink2,
              fontWeight: today ? FontWeight.w500 : FontWeight.w400,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Container(height: 1, color: P.line2)),
          const SizedBox(width: 12),
          Text(
            '$count 条',
            style: const TextStyle(fontSize: 10.5, color: P.hint, letterSpacing: 0.2),
          ),
        ],
      ),
    );
  }

  /// 分类在行内的样子：一个 5px 色点 + 一行淡字，不是胶囊。
  ///
  /// 胶囊是"按钮"的语义，每条正文前面都摆一个实心淡色块，整列就成了一排
  /// 在抢正文的标签。缩成一个点，类别还认得出，正文重新当主角。
  Widget _tagLine(String tag) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            color: _toneDot(_toneOf(tag)),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          tag,
          style: const TextStyle(fontSize: 11, color: P.ink2, letterSpacing: 0.4),
        ),
      ],
    );
  }

  /// 一条记录 = 时间轴上的一个节点。
  ///
  /// 左列只在「一天一条」的疏日带日期（多条日由天头承担，不再重复），
  /// 右列是「分类点 + 正文」。轴上的金环和竖线交给 [_AxisPainter] 按整行
  /// 实际高度直接画 —— 不用 IntrinsicHeight 先量一遍高度，每行只布局一次。
  Widget _entryRow(Entry e, {bool withDate = false}) {
    return GestureDetector(
      onTap: () => _entryDetail(e),
      behavior: HitTestBehavior.opaque,
      child: CustomPaint(
        painter: const _AxisPainter(),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 时间列
            SizedBox(
              width: 40,
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (withDate) ...[
                      ..._dateColumn(e.ts),
                      const SizedBox(height: 2),
                    ],
                    Text(
                      fmtTime(e.ts),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: P.ink2,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 11),
            // 轴列只占位，圆点和竖线由 CustomPaint 画在这 10px 的中线上
            const SizedBox(width: 10),
            const SizedBox(width: 12),
            // 内容列
            Expanded(
              child: Padding(
                // 每条底部固定留 28px（比正文一行 22px 还宽）：正文不管占一行、
                // 两行还是三行，下一条的分类点都不会贴上来，行间永远有呼吸
                padding: const EdgeInsets.only(bottom: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _tagLine(e.tag),
                    const SizedBox(height: 5),
                    Text(
                      e.text.replaceAll('\n', ' '),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, height: 1.6, color: P.ink),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 点开一条：看全文和完整时刻，底部并排「编辑 / 删除」。
  /// 比原来靠左滑露按钮更明确 —— 左滑是隐藏手势，多数人第一次不会去试。
  Future<void> _entryDetail(Entry e) async {
    final act = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: P.card,
      shape: sheetShape,
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.8),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: _handleBar()),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${e.ts.year} 年 ${e.ts.month} 月 ${e.ts.day} 日',
                          style: const TextStyle(
                            fontSize: 11,
                            color: P.hint,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          fmtTime(e.ts),
                          style: const TextStyle(
                            fontSize: 22,
                            color: C.ink,
                            fontWeight: FontWeight.w300,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PrinceTag(e.tag, tone: _toneOf(e.tag), dense: true),
                ],
              ),
              const SizedBox(height: 16),
              // 正文直接印在纸上，上下两条细线定界，不再套米黄圆角卡
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: P.line),
                    bottom: BorderSide(color: P.line),
                  ),
                ),
                child: Text(
                  e.text,
                  style: const TextStyle(fontSize: 14.5, color: P.ink, height: 1.85),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx, 'edit'),
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        height: 44,
                        decoration: const BoxDecoration(color: P.brownSoft),
                        child: const Center(
                          child: Text(
                            '编辑',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: P.brown,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx, 'del'),
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        height: 44,
                        decoration: const BoxDecoration(color: P.roseSoft),
                        child: const Center(
                          child: Text(
                            '删除',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: C.danger,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (act == 'del') await _deleteEntry(e);
    if (act == 'edit') await _editEntry(e);
  }

  /// 左滑「删除」
  Future<void> _deleteEntry(Entry e) async {
    final ok = await _confirmDelete();
    if (ok) widget.store.removeEntry(e.id);
  }

  /// 左滑「编辑」：正文和分类都能改，时间戳和 id 保持原样
  /// （时间戳要是能改，这条就从"当时写的"变成"后来改的"了，不算同一条记录）
  Future<void> _editEntry(Entry e) async {
    final textC = TextEditingController(text: e.text);
    var tag = e.tag;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: P.card,
      shape: sheetShape,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: _handleBar()),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      '编辑记录',
                      style: TextStyle(fontSize: 15, color: C.ink, fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        '${e.ts.month}/${e.ts.day} ${fmtTime(e.ts)}',
                        style: const TextStyle(fontSize: 11, color: C.hint),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: P.line2)),
                  ),
                  child: TextField(
                    controller: textC,
                    autofocus: true,
                    minLines: 3,
                    maxLines: 8,
                    style: const TextStyle(fontSize: 14, color: C.ink, height: 1.8),
                    decoration: const InputDecoration(
                      hintText: '想补点什么…',
                      hintStyle: TextStyle(fontSize: 13, color: P.hint),
                      border: InputBorder.none,
                      isCollapsed: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  '分类',
                  style: TextStyle(fontSize: 11, color: C.hint, letterSpacing: 0.4),
                ),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in widget.store.tags)
                      PrinceTag(
                        t,
                        tone: PrinceTone.brown,
                        selected: t == tag,
                        onTap: () => setSheet(() => tag = t),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () => Navigator.pop(ctx, true),
                  child: Container(
                    height: 48,
                    decoration: inkBlock(),
                    child: const Center(
                      child: Text(
                        '保存',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: Colors.white,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final text = textC.text.trim();
    textC.dispose();
    if (saved != true) return;
    if (text.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('纸还是白的，写一句再存吧'), duration: Duration(seconds: 2)),
      );
      return;
    }
    widget.store.updateEntry(e.id, text: text, tag: tag);
  }

  Future<bool> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除这条记录'),
        content: const Text('删掉就找不回来啦。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('再想想')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('删除')),
        ],
      ),
    );
    return ok == true;
  }

  Widget _empty() {
    return PrinceEmpty(
      // 空状态正好对上书里那句「请给我画一只羊」：让绵羊来接第一句话
      art: PrinceArt.sheep,
      artHeight: 158,
      title: '还没有记录',
      subtitle: '“请给我画一只羊。”\n小绵羊先坐这儿，等你写下第一句。',
      action: '写下此刻',
      onAction: () {
        _focus.requestFocus();
        FocusScope.of(context).requestFocus(_focus);
      },
    );
  }

  /// 分类下没有记录（别处还有）：摊开一本空本子，一句提示，不摆大插画
  Widget _tagEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          const PrinceArt(PrinceArt.bookOpen, height: 46),
          const SizedBox(height: 12),
          const Text(
            '这一格还空着，没留下笔迹',
            style: TextStyle(fontSize: 13, color: P.hint, letterSpacing: 0.4),
          ),
          const SizedBox(height: 4),
          GestureDetector(
            onTap: () => setState(() => _filter = null),
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text('翻翻全部', style: TextStyle(fontSize: 12.5, color: C.accent)),
            ),
          ),
        ],
      ),
    );
  }

  /// 近一个月还没落笔，但更早的日记还在：一弯月亮 + 去足迹的入口
  Widget _recentEmpty(int older) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 30),
      child: Column(
        children: [
          const PrinceArt(PrinceArt.moon, height: 58),
          const SizedBox(height: 12),
          const Text(
            '这一个月还没落笔',
            style: TextStyle(fontSize: 13.5, color: P.ink2, letterSpacing: 0.3),
          ),
          const SizedBox(height: 6),
          const Text(
            '更早的日记都收好了，去「足迹」里按月翻看',
            style: TextStyle(fontSize: 11.5, color: P.hint),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: _openStats,
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: const BoxDecoration(color: P.brownSoft),
              child: Text(
                '去足迹翻翻 · $older 条',
                style: const TextStyle(fontSize: 12, color: P.brown, letterSpacing: 0.8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 列表末尾：更早的日记不在这一页往下堆，引到侧栏「足迹」里按月看
  Widget _olderHint(int count) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: GestureDetector(
        onTap: _openStats,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: P.line), bottom: BorderSide(color: P.line)),
          ),
          child: Row(
            children: [
              const PrinceArt(PrinceArt.moon, height: 28),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '更早的 $count 条日记，收在「足迹」里',
                      style: const TextStyle(fontSize: 12, color: P.ink2, letterSpacing: 0.3),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      '点这里，或左上角 TRACE → 足迹，可以按月份慢慢翻',
                      style: TextStyle(fontSize: 10.5, color: P.hint, height: 1.4),
                    ),
                  ],
                ),
              ),
              const PrinceIcon(PrinceGlyph.chevron, size: 13, color: P.brown, stroke: 1.4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _exportRow() {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: GestureDetector(
        onTap: () => exportAllContent(context, widget.store),
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 44,
          child: Center(
            // 一枚邮票：把整本小本子（种下 / 记录 / 生长）一起打包寄走
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                PrinceArt(PrinceArt.stamp, height: 18),
                SizedBox(width: 7),
                Text(
                  '把小本子打包寄走 · 种下 / 记录 / 生长',
                  style: TextStyle(fontSize: 12, color: C.ink2, letterSpacing: 0.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------- 标签管理 ----------

  Future<void> _manageTags() async {
    final addC = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.paper2,
      shape: sheetShape,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: ListenableBuilder(
          listenable: widget.store,
          builder: (ctx, _) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: _handleBar()),
                const SizedBox(height: 18),
                const Text(
                  '整理分类',
                  style: TextStyle(fontSize: 16, color: C.ink, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                const Text(
                  '改个名字，以前记下的也会跟着换。',
                  style: TextStyle(fontSize: 11, color: C.hint, height: 1.6),
                ),
                const SizedBox(height: 10),
                for (final t in widget.store.tags) _tagRow(ctx, t),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: const BoxDecoration(
                          border: Border(bottom: BorderSide(color: P.line2)),
                        ),
                        child: TextField(
                          controller: addC,
                          style: const TextStyle(fontSize: 14, color: C.ink),
                          decoration: const InputDecoration(
                            hintText: '给新分类起个名字',
                            hintStyle: TextStyle(color: C.hint, fontSize: 13),
                            border: InputBorder.none,
                            isCollapsed: true,
                            contentPadding: EdgeInsets.symmetric(vertical: 11),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: () {
                        widget.store.addTag(addC.text);
                        addC.clear();
                      },
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        decoration: inkBlock(),
                        child: const Center(
                          child: Text(
                            '添加',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.white,
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    addC.dispose();
  }

  Widget _tagRow(BuildContext ctx, String t) {
    final only = widget.store.tags.length <= 1;
    final used = widget.store.entries.where((e) => e.tag == t).length;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
      child: Row(
        children: [
          Expanded(
            child: Text(
              t,
              style: const TextStyle(fontSize: 13.5, color: C.ink, letterSpacing: 0.3),
            ),
          ),
          Text(
            '$used 条',
            style: const TextStyle(fontSize: 11, color: C.faint),
          ),
          const SizedBox(width: 16),
          GestureDetector(
            onTap: () => _renameTag(ctx, t),
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Text('改名', style: TextStyle(fontSize: 11.5, color: C.ink2)),
            ),
          ),
          GestureDetector(
            onTap: only ? null : () => widget.store.removeTag(t),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.only(left: 8, top: 8, bottom: 8, right: 6),
              child: Text(
                '删除',
                style: TextStyle(fontSize: 11.5, color: only ? C.line2 : C.ink2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _renameTag(BuildContext ctx, String from) async {
    final c = TextEditingController(text: from);
    final v = await showDialog<String>(
      context: ctx,
      builder: (dctx) => AlertDialog(
        title: const Text('换个分类名'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(hintText: '新名字'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dctx), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(dctx, c.text.trim()), child: const Text('确定')),
        ],
      ),
    );
    if (v != null && v.isNotEmpty) {
      widget.store.renameTag(from, v);
      // 改名成功才跟着切，重名被拒时保持原样
      if (widget.store.tags.contains(v)) {
        setState(() {
          if (_tag == from) _tag = v;
          if (_filter == from) _filter = v;
        });
      }
    }
  }

  Widget _handleBar() {
    return Container(width: 36, height: 3, color: C.line2);
  }
}

/// 时间轴：金环 + 竖线，直接按整行高度画。
/// 不再用 IntrinsicHeight 先量一遍高度 —— 每行只做一次布局。
class _AxisPainter extends CustomPainter {
  const _AxisPainter();

  /// 时间列 40 + 间隔 11 + 轴列 10 的一半 = 轴线中心
  static const _x = 56.0;

  @override
  void paint(Canvas canvas, Size size) {
    // 竖线：从圆点下方一路到行底，相邻两条接得上
    canvas.drawLine(
      const Offset(_x, 15),
      Offset(_x, size.height),
      Paint()
        ..color = P.line
        ..strokeWidth = 1,
    );
    // 金环：先铺纸色底再描边，像印在纸上的空心圆
    canvas.drawCircle(const Offset(_x, 8.5), 3.5, Paint()..color = P.paper);
    canvas.drawCircle(
      const Offset(_x, 8.5),
      3.5,
      Paint()
        ..color = P.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(covariant _AxisPainter old) => false;
}

/// 记录页列表的一行：先把结构拍平成这些轻量模型，
/// 再交给 ListView.builder 在需要时创建 widget，屏幕外的行不构造。
sealed class _JItem {
  const _JItem();
}

class _JHead extends _JItem {
  final int count;
  const _JHead(this.count);
}

class _JCompose extends _JItem {
  const _JCompose();
}

class _JDay extends _JItem {
  final DateTime day;
  final int count;
  const _JDay(this.day, this.count);
}

class _JEntry extends _JItem {
  final Entry entry;
  final bool withDate;
  const _JEntry(this.entry, {required this.withDate});
}

class _JEmptyAll extends _JItem {
  const _JEmptyAll();
}

class _JEmptyRecent extends _JItem {
  final int older;
  const _JEmptyRecent(this.older);
}

class _JEmptyTag extends _JItem {
  const _JEmptyTag();
}

class _JOlder extends _JItem {
  final int count;
  const _JOlder(this.count);
}

class _JExport extends _JItem {
  const _JExport();
}
