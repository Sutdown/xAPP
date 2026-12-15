import 'package:material_ui/material_ui.dart';

import '../exporter.dart';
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
  const JournalPage({super.key, required this.store});

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();

  /// 当前查看的分类：null = 全部
  String? _filter;

  /// 新记录写进哪个分类。切到「全部」时这里保留上一次的真实分类
  String _tag = '日常';

  /// 标签可能被删掉，回退到第一个可用标签
  String get _activeTag => widget.store.tags.contains(_tag) ? _tag : widget.store.tags.first;

  /// 分类被改名或删掉时，筛选自动退回「全部」
  String? get _activeFilter =>
      (_filter != null && widget.store.tags.contains(_filter)) ? _filter : null;

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _save() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    widget.store.addEntry(text, _activeTag);
    _ctrl.clear();
    FocusScope.of(context).unfocus();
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
    if (saved == true) _ctrl.clear();
  }

  Future<void> _export() async {
    final count = widget.store.entries.length;
    if (count == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('还没有日记可以导出'), duration: Duration(seconds: 2)),
      );
      return;
    }

    final md = widget.store.exportMarkdown();
    final name = 'trace-journal-${fmtDate(DateTime.now())}.md';
    final r = await exportTextFile(md, name, subject: 'Trace 日记');
    if (!mounted) return;

    final msg = r.fileWritten
        ? '已生成 $name（$count 条），在分享面板里选「保存到文件」'
        : r.shared
            ? '已开始下载 $name（$count 条）'
            : '导出失败，全部日记已复制到剪贴板';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 3)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final all = [...widget.store.entries]..sort((a, b) => b.ts.compareTo(a.ts));
        final f = _activeFilter;
        final items = f == null ? all : all.where((e) => e.tag == f).toList();

        final list = <Widget>[_head(), _compose()];

        if (items.isEmpty) {
          list.add(all.isEmpty ? _empty() : _tagEmpty());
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
              list.add(_dayHeader(day, count));
              for (var k = i; k < j; k++) {
                list.add(_entryRow(items[k], withDate: false));
              }
            } else {
              list.add(_entryRow(items[i], withDate: true));
            }
            i = j;
          }
        }
        list.add(_exportRow());

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: list,
        );
      },
    );
  }

  // ---------- 页头：一整幅水彩 + 时间 ----------

  Widget _head() {
    final now = DateTime.now();
    final today = widget.store.entries
        .where((e) => e.ts.year == now.year && e.ts.month == now.month && e.ts.day == now.day)
        .length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: PrincePageHead(
        asset: PrinceArt.hero,
        height: 168,
        footer: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${now.hour.toString().padLeft(2, '0')} : ${now.minute.toString().padLeft(2, '0')}',
                style: T.h1,
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('${_weekName(now)} · 已记 $today 条', style: T.note),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _weekName(DateTime d) {
    const names = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    return names[(d.weekday - 1).clamp(0, 6)];
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// 左列日期：今天 / 昨天说人话，再往前才用 m/d
  String _dateText(DateTime t) {
    final now = DateTime.now();
    if (_sameDay(t, now)) return '今天';
    if (_sameDay(t, now.subtract(const Duration(days: 1)))) return '昨天';
    return '${t.month}/${t.day}';
  }

  // ---------- 输入卡 ----------

  Widget _compose() {
    final tags = widget.store.tags;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 一条药丸输入框，参考图里就是"一行写完"——不摊开成方块
          Container(
            height: 46,
            padding: const EdgeInsets.only(left: 18, right: 6),
            decoration: BoxDecoration(
              color: P.card,
              borderRadius: princeRadiusPill,
              border: Border.all(color: P.creamLine, width: 1),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    focusNode: _focus,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _save(),
                    style: const TextStyle(fontSize: 14, color: P.ink),
                    decoration: InputDecoration(
                      hintText: '记到「$_activeTag」· 想说点什么…',
                      hintStyle: const TextStyle(fontSize: 13.5, color: P.hint),
                      border: InputBorder.none,
                      isCollapsed: true,
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                // 展开：进整页写，药丸里的草稿会一起带过去
                GestureDetector(
                  onTap: _openCompose,
                  behavior: HitTestBehavior.opaque,
                  child: const SizedBox(
                    width: 32,
                    height: 34,
                    child: Center(
                      child: Icon(Icons.open_in_full_rounded, size: 15, color: P.ink2),
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                GestureDetector(
                  onTap: _save,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(color: P.brown, shape: BoxShape.circle),
                    child: const Icon(Icons.arrow_upward_rounded, size: 17, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // 分类行：第一颗「全部」看全部，后面每颗点一下只看这一类；
          // 长按任意分类进编辑（改名 / 删除 / 新增）
          Wrap(
            spacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _tagChip(null),
              for (final t in tags) _tagChip(t),
              GestureDetector(
                onTap: _manageTags,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: P.line2, width: 1),
                  ),
                  child: const Center(
                    child: PrinceIcon(PrinceGlyph.plus, size: 12, color: P.ink2),
                  ),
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

  /// 分类胶囊：null 表示「全部」。点一下切到这类查看，
  /// 长按进编辑（「全部」不是真分类，不给编辑）
  Widget _tagChip(String? t) {
    final on = _activeFilter == t;
    return GestureDetector(
      onTap: () => setState(() {
        _filter = t;
        if (t != null) _tag = t;
      }),
      onLongPress: t == null ? null : _manageTags,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: on ? P.brown : Colors.transparent,
          borderRadius: princeRadiusPill,
        ),
        child: Text(
          t ?? '全部',
          style: TextStyle(
            fontSize: 12,
            letterSpacing: 0.4,
            color: on ? Colors.white : P.ink2,
            fontWeight: on ? FontWeight.w500 : FontWeight.w400,
          ),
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
  /// 轴上用金环 + 竖线把相邻行连起来，右列是「分类点 + 正文」。
  /// 竖线放在轴列里用 Expanded 撑满整行（含底部留白），
  /// 相邻两条的线因此是接着的，不会断成一截一截。
  Widget _entryRow(Entry e, {bool withDate = false}) {
    return GestureDetector(
      onTap: () => _entryDetail(e),
      behavior: HitTestBehavior.opaque,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      Text(
                        _dateText(e.ts),
                        style: const TextStyle(
                          fontSize: 10,
                          color: P.hint,
                          letterSpacing: 0.2,
                        ),
                      ),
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
            // 轴列：空心圆点 + 竖线
            SizedBox(
              width: 10,
              child: Column(
                children: [
                  const SizedBox(height: 5),
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: P.paper,
                      border: Border.all(color: P.gold, width: 1.4),
                    ),
                  ),
                  Expanded(child: Container(width: 1, color: P.line)),
                ],
              ),
            ),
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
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
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(15, 13, 15, 13),
                decoration: BoxDecoration(
                  color: P.creamCard,
                  borderRadius: princeRadius,
                  border: Border.all(color: P.creamLine, width: 1),
                ),
                child: Text(
                  e.text,
                  style: const TextStyle(fontSize: 14, color: P.ink, height: 1.85),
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
                        height: 46,
                        decoration: const BoxDecoration(
                          color: P.brownSoft,
                          borderRadius: princeRadiusPill,
                        ),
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
                        height: 46,
                        decoration: const BoxDecoration(
                          color: P.roseSoft,
                          borderRadius: princeRadiusPill,
                        ),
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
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
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: const BoxDecoration(color: P.blueSoft, borderRadius: cardRadius),
                  child: TextField(
                    controller: textC,
                    autofocus: true,
                    minLines: 3,
                    maxLines: 8,
                    style: const TextStyle(fontSize: 14, color: C.ink, height: 1.8),
                    decoration: const InputDecoration(
                      hintText: '写点什么',
                      hintStyle: TextStyle(fontSize: 13, color: C.hint),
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
        const SnackBar(content: Text('内容不能为空'), duration: Duration(seconds: 2)),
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
        content: const Text('删除后无法恢复。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('删除')),
        ],
      ),
    );
    return ok == true;
  }

  Widget _empty() {
    return PrinceEmpty(
      art: PrinceArt.hero,
      artHeight: 190,
      title: '还没有记录',
      subtitle: '“请给我画一只羊。”\n写下第一句，就从这里开始。',
      action: '写下此刻',
      onAction: () {
        _focus.requestFocus();
        FocusScope.of(context).requestFocus(_focus);
      },
    );
  }

  /// 分类下没有记录（别处还有）：一句提示，不摆大插画
  Widget _tagEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 34),
      child: Column(
        children: [
          const Text(
            '这一类还没有记录',
            style: TextStyle(fontSize: 13, color: C.hint, letterSpacing: 0.4),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => setState(() => _filter = null),
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text('看全部', style: TextStyle(fontSize: 12.5, color: C.accent)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _exportRow() {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: GestureDetector(
        onTap: _export,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 44,
          child: Center(
            child: Text(
              '导出全部日记',
              style: const TextStyle(fontSize: 12, color: C.ink2, letterSpacing: 0.5),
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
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
                  '编辑标签',
                  style: TextStyle(fontSize: 16, color: C.ink, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                const Text(
                  '改名会同步更新已有记录上的标签。',
                  style: TextStyle(fontSize: 11, color: C.hint, height: 1.6),
                ),
                const SizedBox(height: 10),
                for (final t in widget.store.tags) _tagRow(ctx, t),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 13),
                        decoration: const BoxDecoration(color: C.accentSoft, borderRadius: cardRadius),
                        child: TextField(
                          controller: addC,
                          style: const TextStyle(fontSize: 14, color: C.ink),
                          decoration: const InputDecoration(
                            hintText: '新标签名',
                            hintStyle: TextStyle(color: C.hint, fontSize: 13),
                            border: InputBorder.none,
                            isCollapsed: true,
                            contentPadding: EdgeInsets.symmetric(vertical: 13),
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
        title: const Text('修改标签名'),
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
    return Container(
      width: 36,
      height: 4,
      decoration: BoxDecoration(color: C.line2, borderRadius: BorderRadius.circular(2)),
    );
  }
}
