import 'package:material_ui/material_ui.dart';

import '../fmt.dart';
import '../models.dart';
import '../prince/art.dart';
import '../prince/card.dart';
import '../prince/icon.dart';
import '../prince/progress.dart';
import '../prince/tag.dart';
import '../prince/theme.dart';
import '../store.dart';
import '../theme.dart';

class SkillsPage extends StatelessWidget {
  final Store store;
  const SkillsPage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final totalBreak = store.skills.fold<int>(0, (n, s) => n + s.breakthroughs);
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text('生长', style: T.h2),
                            const Spacer(),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4, right: 2),
                              child: Text('共 ${store.skills.length} 棵小苗', style: T.note),
                            ),
                          ],
                        ),
                        // 原来「慢慢长大」和「N 个里程碑」分两行，各占 15px 又各带一段间距；
                        // 两者都是副标题级的短句，并成一行省一整段高度。
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Text(
                              '和王子一起慢慢养 · ',
                              style: TextStyle(fontSize: 11.5, color: P.ink2, letterSpacing: 0.3),
                            ),
                            const PrinceArt(PrinceArt.crown, height: 12),
                            const SizedBox(width: 4),
                            Text(
                              '$totalBreak 个里程碑',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: P.ink2,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // 页头的星球：土里刚顶出两片叶子 ——「生长」这个词的字面图像。
                  // 全页只出现一次，所以它是插图，不是图标。
                  SizedBox(
                    height: 60,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: const [
                        PrinceArt(PrinceArt.planet, height: 60),
                        Positioned(
                          top: -2,
                          right: -3,
                          child: PrinceStar(size: 8, color: Color(0xFFEBCB93)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _MonthHero(store: store),
            const SizedBox(height: 16),
            for (final s in store.skills) _SkillCard(key: ValueKey(s.id), store: store, skill: s),
            const SizedBox(height: 4),
            _addEntry(context),
          ],
        );
      },
    );
  }

  /// 「新增一项」原样是一整条纯黑实心按钮（#26231E 底 + 白字），
  /// 米黄纸面上突然压一块黑，整页的呼吸都被它压断了。
  /// 换成米黄卡 + 暖棕圆底的小加号：和下面能力卡同一档重量，
  /// 一眼看得出是"添一件"而不是"提交一个表单"。
  Widget _addEntry(BuildContext context) {
    return GestureDetector(
      onTap: () => _addSkill(context),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 52,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(color: P.brownSoft, shape: BoxShape.circle),
              child: const Center(
                child: PrinceIcon(PrinceGlyph.plus, size: 12, color: P.brown, stroke: 1.8),
              ),
            ),
            const SizedBox(width: 9),
            const Text(
              '新增一项',
              style: TextStyle(
                fontSize: 12.5,
                color: P.brown,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w500,
              ),
            ),
            // 收尾处留一颗星：这一行不是列表的一行，是一件还没发生的事
            const SizedBox(width: 7),
            const PrinceStar(size: 6, color: Color(0xFFE8CB94)),
          ],
        ),
      ),
    );
  }

  /// 新增一项：底部弹层，和「编辑记录」同一套壳体。
  ///
  /// 原来是系统 [AlertDialog] + 两个带 label 的输入框，表单味很重，
  /// 而且「当前进度 0-100」要用户自己敲数字。换成一个大输入框加一条滑块：
  /// 命名是主要的，进度只是顺带估个位置，不该让打字成为第一个动作。
  Future<void> _addSkill(BuildContext context) async {
    final nameC = TextEditingController();
    var pct = 0.0;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: P.card,
      shape: sheetShape,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final canAdd = nameC.text.trim().isNotEmpty;
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 3,
                      color: C.line2,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        '新增一项',
                        style: TextStyle(fontSize: 15, color: P.ink, fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      const Padding(
                        padding: EdgeInsets.only(bottom: 2),
                        child: Text(
                          '想长成的样子',
                          style: TextStyle(fontSize: 11, color: P.hint, letterSpacing: 0.3),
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
                      controller: nameC,
                      autofocus: true,
                      style: const TextStyle(fontSize: 15, color: P.ink),
                      onChanged: (_) => setSheet(() {}),
                      decoration: const InputDecoration(
                        hintText: '比如 写作、英语口语、早睡早起',
                        hintStyle: TextStyle(fontSize: 13.5, color: P.hint),
                        border: InputBorder.none,
                        isCollapsed: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Text(
                        '当前进度',
                        style: TextStyle(fontSize: 11, color: P.hint, letterSpacing: 0.4),
                      ),
                      const Spacer(),
                      Text(
                        '${pct.round()} %',
                        style: const TextStyle(
                          fontSize: 13,
                          color: P.ink,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                  SliderTheme(
                    data: SliderTheme.of(ctx).copyWith(
                      trackHeight: 3,
                      activeTrackColor: P.brown,
                      inactiveTrackColor: P.track,
                      thumbColor: P.brown,
                      overlayColor: Colors.transparent,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                      // 轨道两端拉满，不内缩 —— 否则 0 和 100 看起来都到不了头
                      trackShape: const RoundedRectSliderTrackShape(),
                    ),
                    child: Slider(
                      value: pct,
                      max: 100,
                      divisions: 20,
                      onChanged: (v) => setSheet(() => pct = v),
                    ),
                  ),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: canAdd ? () => Navigator.pop(ctx, true) : null,
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: canAdd ? P.brown : P.track,
                      ),
                      child: Center(
                        child: Text(
                          '添加',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: canAdd ? Colors.white : P.hint,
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
          );
        },
      ),
    );

    final name = nameC.text.trim();
    nameC.dispose();
    if (ok == true && name.isNotEmpty) {
      store.addSkill(name, pct.round());
    }
  }
}

/// 米黄月进度条
///
/// 只报一个数：这个月记了几个节点。整页只在页头出现一次星球插画 ——
/// 这里不再放第二张图（玫瑰已挪到种下页页头），数字靠右对齐，
/// 像书页边上的页码，安静地报一个数。
class _MonthHero extends StatelessWidget {
  final Store store;
  const _MonthHero({required this.store});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final count = store.skills
        .expand((s) => s.nodes)
        .where((n) => n.date.year == now.year && n.date.month == now.month)
        .length;
    return PrinceCard(
      color: P.cream,
      borderColor: P.cream,
      padding: const EdgeInsets.fromLTRB(16, 11, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '这个月的小脚印',
                style: TextStyle(fontSize: 11.5, color: P.ink2, letterSpacing: 0.4),
              ),
              SizedBox(height: 5),
              Text(
                '一笔一笔，不赶路',
                style: TextStyle(fontSize: 10.5, color: P.hint, letterSpacing: 0.2),
              ),
            ],
          ),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('$count', style: T.number.copyWith(fontSize: 26)),
                  const SizedBox(width: 4),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 1),
                    child: Text(
                      '个节点',
                      style: TextStyle(fontSize: 11.5, color: P.ink2),
                    ),
                  ),
                ],
              ),
              // 数字旁落一颗小星：这个月每一个节点都算数
              const SizedBox(width: 6),
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: PrinceStar(size: 7, color: Color(0xFFE2C48D)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SkillCard extends StatelessWidget {
  final Store store;
  final Skill skill;
  const _SkillCard({super.key, required this.store, required this.skill});

  @override
  Widget build(BuildContext context) {
    final s = skill;
    final pct = s.percent.clamp(0, 100);
    final nodes = s.nodes;
    // 卡片只摊最近一次，完整记录点标题进总览
    final latest = nodes.isEmpty ? null : nodes.last;
    return GestureDetector(
      onLongPress: () => _skillMenu(context, s),
      behavior: HitTestBehavior.opaque,
      // 不再套白卡：一项能力是纸面上的一行，不是一张卡片。
      // 只有脚下一条 1px 纸痕分隔 —— 和记录页同一套语法，
      // 八项并排时不会再变成八个白方块在争注意力。
      child: Container(
        padding: const EdgeInsets.only(top: 11, bottom: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: P.line)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _nodeHistory(context),
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              s.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14, color: C.ink, letterSpacing: 0.3),
                            ),
                          ),
                          const SizedBox(width: 3),
                          // 一点点暗示：标题可以点开看节点记录
                          const Icon(Icons.chevron_right, size: 13, color: C.faint),
                        ],
                      ),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => _editPercent(context),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // 进度走满 100%，给数字戴一顶小王冠：这一项长成了
                      if (pct >= 100) ...[
                        const PrinceArt(PrinceArt.crown, height: 15),
                        const SizedBox(width: 5),
                      ],
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          // 28px 的数字把标题行撑到 31px 高，一屏少半张卡；
                          // 22px 仍然是一行里最重的字，但不再主导卡片高度
                          Text(
                            '$pct',
                            style: const TextStyle(
                              fontSize: 22,
                              color: C.ink,
                              fontWeight: FontWeight.w400,
                              height: 1,
                              letterSpacing: -0.8,
                            ),
                          ),
                          const SizedBox(width: 1),
                          const Text('%', style: TextStyle(fontSize: 10.5, color: C.hint)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            PrinceProgress(pct / 100, height: 4),
            const SizedBox(height: 7),
            if (latest != null)
              _recentRow(context, latest)
            else
              GestureDetector(
                onTap: () => _addNode(context),
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Row(
                    children: [
                      PrinceStar(size: 6, color: Color(0xFFE8CB94)),
                      SizedBox(width: 6),
                      Text(
                        '还没冒芽，记下第一个吧',
                        style: TextStyle(fontSize: 11, color: C.hint),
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

  /// 卡片第二行：类型徽标 + 最近一次记录，压成一行说完
  Widget _recentRow(BuildContext context, Node n) {
    // 节点备注是选填的，空了退回「最近动态」，否则这一行会一片空白
    final text = n.note.isNotEmpty ? n.note : skill.note;
    final empty = text.isEmpty;
    return GestureDetector(
      onTap: () => _nodeDetail(context, n),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 1),
        child: Row(
          children: [
            _typeBadge(n),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                empty ? '这一笔忘了写备注' : text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.35,
                  color: empty ? C.faint : C.ink2,
                ),
              ),
            ),
            if (skill.nodes.length > 1) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _nodeHistory(context),
                behavior: HitTestBehavior.opaque,
                child: Row(
                  children: [
                    Text(
                      '共 ${skill.nodes.length} 个',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: C.hint,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(width: 1),
                    const Icon(Icons.chevron_right, size: 12, color: C.faint),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// 「推进 / 里程碑」不再是一颗带边框的胶囊 —— 列表去掉卡片之后，
  /// 每行再挂一个描边小方块，等于把块状感挪到了徽标上。
  /// 改成和记录页一致的「一点 + 字」，宽度固定，右侧文字起点仍然对齐。
  Widget _typeBadge(Node n) {
    final big = n.isBig;
    return SizedBox(
      width: 44,
      child: Row(
        children: [
          if (big)
            const PrinceArt(PrinceArt.crown, height: 12)
          else
            Container(
              width: 5,
              height: 5,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: C.faint,
              ),
            ),
          const SizedBox(width: 5),
          Text(
            big ? '里程碑' : '推进',
            style: TextStyle(
              fontSize: 11,
              color: big ? C.rose : C.hint,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  /// 小节点：6px 淡点；里程碑：11px 玫瑰环
  Widget _dot(Node n) {
    if (n.isBig) {
      return Container(
        width: 11,
        height: 11,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: C.rose, width: 1.5),
          color: C.paper2,
        ),
      );
    }
    return Container(
      width: 6,
      height: 6,
      decoration: const BoxDecoration(color: C.faint, shape: BoxShape.circle),
    );
  }

  // ---------- 交互 ----------

  /// 点标题：把这项能力的全部节点按时间倒序列出来，大小节点分开标示
  Future<void> _nodeHistory(BuildContext context) async {
    final s = skill;
    final nodes = [...s.nodes]..sort((a, b) => b.date.compareTo(a.date));
    final bigCount = nodes.where((n) => n.isBig).length;
    var wantAdd = false;

    final picked = await showModalBottomSheet<Node>(
      context: context,
      isScrollControlled: true,
      backgroundColor: P.card,
      shape: sheetShape,
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.82),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: _handleBar()),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Text(
                          s.name,
                          style: const TextStyle(
                            fontSize: 18,
                            color: C.ink,
                            fontWeight: FontWeight.w300,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      Text(
                        '${s.percent.clamp(0, 100)}%',
                        style: const TextStyle(
                          fontSize: 13,
                          color: C.ink2,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    nodes.isEmpty
                        ? '还没冒芽'
                        : '共 ${nodes.length} 个脚印 · 其中 $bigCount 个是大日子',
                    style: const TextStyle(fontSize: 11, color: C.hint, letterSpacing: 0.4),
                  ),
                  if (s.note.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      '最近 · ${s.note}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, color: C.ink2, height: 1.6),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Container(height: 1, color: C.line),
                ],
              ),
            ),
            Flexible(
              child: nodes.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PrinceStar(size: 7, color: Color(0xFFE8CB94)),
                            SizedBox(height: 9),
                            Text(
                              '还没冒芽呢，点下面「添加节点」种下第一颗',
                              style: TextStyle(fontSize: 12, color: C.hint, letterSpacing: 0.4),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                      itemCount: nodes.length,
                      separatorBuilder: (_, _) => Container(height: 1, color: C.line),
                      itemBuilder: (_, i) => _historyRow(ctx, nodes[i], nodes.length - i, (n) {
                        Navigator.pop(ctx, n);
                      }),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              child: GestureDetector(
                onTap: () {
                  wantAdd = true;
                  Navigator.pop(ctx);
                },
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(color: P.brown),
                  child: const Center(
                    child: Text(
                      '添加节点',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.white,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (!context.mounted) return;
    if (wantAdd) {
      await _addNode(context);
    } else if (picked != null) {
      await _nodeDetail(context, picked);
    }
  }

  Widget _historyRow(BuildContext ctx, Node n, int ordinal, ValueChanged<Node> onTap) {
    return GestureDetector(
      onTap: () => onTap(n),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 16, height: 16, child: Center(child: _dot(n))),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '${n.date.year} / ${n.date.month} / ${n.date.day}',
                        style: const TextStyle(fontSize: 12.5, color: C.ink, letterSpacing: 0.5),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        _weekday(n.date),
                        style: const TextStyle(fontSize: 10.5, color: C.faint, letterSpacing: 0.3),
                      ),
                      const SizedBox(width: 8),
                      PrinceTag(
                        n.isBig ? '里程碑' : '推进',
                        tone: n.isBig ? PrinceTone.rose : PrinceTone.plain,
                        dense: true,
                      ),
                      const Spacer(),
                      Text(
                        '第 $ordinal 个',
                        style: const TextStyle(fontSize: 9.5, color: C.faint),
                      ),
                    ],
                  ),
                  if (n.note.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      n.note,
                      style: const TextStyle(fontSize: 12.5, color: C.ink2, height: 1.55),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _weekday(DateTime d) {
    const names = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    return names[(d.weekday - 1).clamp(0, 6)];
  }

  Future<void> _editPercent(BuildContext context) async {
    final ctrl = TextEditingController(text: '${skill.percent}');
    final v = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('当前进度'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            hintText: '0 - 100',
            suffixText: '%',
            suffixStyle: TextStyle(color: C.hint, fontSize: 13),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(ctrl.text.trim())),
            child: const Text('确定'),
          ),
        ],
      ),
    );
    if (v != null) store.setPercent(skill.id, v);
  }

  Future<void> _addNode(BuildContext context) async {
    var level = 1;
    var date = DateTime.now();
    final noteC = TextEditingController();

    await showModalBottomSheet<void>(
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
                Text(
                  '给「${skill.name}」再添一个脚印',
                  style: const TextStyle(fontSize: 15, color: C.ink, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _typeCard('推进', '每天一点', 1, level, (v) => setSheet(() => level = v)),
                    const SizedBox(width: 10),
                    _typeCard('里程碑', '值得记一笔的大日子', 2, level, (v) => setSheet(() => level = v)),
                  ],
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 1)),
                    );
                    if (picked != null) setSheet(() => date = picked);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: P.line2)),
                    ),
                    child: Row(
                      children: [
                        const Text('日期', style: TextStyle(fontSize: 12.5, color: C.ink2)),
                        const Spacer(),
                        Text(
                          fmtDate(date),
                          style: const TextStyle(fontSize: 13.5, color: C.ink, letterSpacing: 0.3),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.chevron_right, size: 16, color: C.hint),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: P.line2)),
                  ),
                  child: TextField(
                    controller: noteC,
                    maxLines: 3,
                    minLines: 1,
                    style: const TextStyle(fontSize: 14, color: C.ink),
                    decoration: const InputDecoration(
                      hintText: '给这个脚印写句话（可选）',
                      hintStyle: TextStyle(color: C.hint, fontSize: 13),
                      border: InputBorder.none,
                      isCollapsed: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                GestureDetector(
                  onTap: () {
                    store.addNode(skill.id, level: level, date: date, note: noteC.text.trim());
                    Navigator.pop(ctx);
                  },
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(color: P.brown),
                    child: const Center(
                      child: Text(
                        '添加',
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
    noteC.dispose();
  }

  Widget _typeCard(String title, String desc, int value, int current, ValueChanged<int> onTap) {
    final on = current == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(value),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: on ? C.accent : Colors.transparent,
            border: Border.all(color: on ? C.accent : C.line2, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  color: on ? Colors.white : C.ink,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                desc,
                style: TextStyle(
                  fontSize: 10,
                  color: on ? Colors.white.withValues(alpha: 0.62) : C.hint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _nodeDetail(BuildContext context, Node n) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: P.card,
      shape: sheetShape,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: _handleBar()),
            const SizedBox(height: 20),
            Row(
              children: [
                Text(
                  '${n.date.year} 年 ${n.date.month} 月 ${n.date.day} 日',
                  style: const TextStyle(
                    fontSize: 18,
                    color: C.ink,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 0.5,
                  ),
                ),
                const Spacer(),
                PrinceTag(
                  n.isBig ? '里程碑' : '推进',
                  tone: n.isBig ? PrinceTone.rose : PrinceTone.plain,
                  dense: true,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${skill.name} · 第 ${skill.nodes.indexOf(n) + 1} 个节点',
              style: const TextStyle(fontSize: 11.5, color: C.hint, letterSpacing: 0.3),
            ),
            const SizedBox(height: 16),
            if (n.note.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 13),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: P.line),
                    bottom: BorderSide(color: P.line),
                  ),
                ),
                child: Text(
                  n.note,
                  style: const TextStyle(fontSize: 14, color: P.ink, height: 1.8),
                ),
              )
            else
              const Text(
                '这个节点没留备注，悄悄走过去了。',
                style: TextStyle(fontSize: 12.5, color: C.hint),
              ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      final c = TextEditingController(text: n.note);
                      final v = await showDialog<String>(
                        context: ctx,
                        builder: (dctx) => AlertDialog(
                          title: const Text('节点备注'),
                          content: TextField(
                            controller: c,
                            autofocus: true,
                            maxLines: 4,
                            minLines: 1,
                            decoration: const InputDecoration(hintText: '补一句吧'),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dctx),
                              child: const Text('取消'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(dctx, c.text.trim()),
                              child: const Text('保存'),
                            ),
                          ],
                        ),
                      );
                      if (v != null) {
                        store.updateNode(skill.id, n.id, note: v);
                        if (ctx.mounted) Navigator.pop(ctx);
                      }
                    },
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        border: Border.all(color: C.line2, width: 1),
                      ),
                      child: const Center(
                        child: Text('编辑备注', style: TextStyle(fontSize: 12.5, color: C.ink)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () {
                    store.removeNode(skill.id, n.id);
                    Navigator.pop(ctx);
                  },
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: const BoxDecoration(
                      color: P.roseSoft,
                    ),
                    child: const Center(
                      child: Text('删除节点', style: TextStyle(fontSize: 12.5, color: C.danger)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _skillMenu(BuildContext context, Skill s) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: P.card,
      shape: sheetShape,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: _handleBar()),
            const SizedBox(height: 18),
            Text(
              s.name,
              style: const TextStyle(fontSize: 15, color: C.ink, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () async {
                Navigator.pop(ctx);
                final c = TextEditingController(text: s.note);
                final v = await showDialog<String>(
                  context: context,
                  builder: (dctx) => AlertDialog(
                    title: const Text('最近在忙什么'),
                    content: TextField(
                      controller: c,
                      autofocus: true,
                      decoration: const InputDecoration(hintText: '比如 第一次完整跑通了一遍'),
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(dctx), child: const Text('取消')),
                      TextButton(
                        onPressed: () => Navigator.pop(dctx, c.text.trim()),
                        child: const Text('确定'),
                      ),
                    ],
                  ),
                );
                if (v != null) store.setNote(s.id, v);
              },
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 15),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: C.line)),
                ),
                child: const Text('编辑最近动态', style: TextStyle(fontSize: 13.5, color: C.ink)),
              ),
            ),
            GestureDetector(
              onTap: () {
                store.removeSkill(s.id);
                Navigator.pop(ctx);
              },
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 15),
                child: const Text('删除这项能力', style: TextStyle(fontSize: 13.5, color: C.ink2)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _handleBar() {
    return Container(width: 36, height: 3, color: C.line2);
  }
}
