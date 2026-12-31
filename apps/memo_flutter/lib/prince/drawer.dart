import 'package:material_ui/material_ui.dart';

import 'art.dart';
import 'heat.dart';
import 'icon.dart';
import 'theme.dart';
import '../store.dart';

/// 左侧栏（点左上角 TRACE 打开）
///
/// 宽度按 Material 3 的 drawer 规范定：手机屏宽 84%（360dp 屏上约 302dp），
/// 宽屏固定 360dp。你提的 30%–40% 是平板侧栏的占比，手机上给 35% 会把
/// 名字和贡献格子全部压扁，所以按屏宽分档处理。
///
/// 顶部不放头像，放小王子书里的小狐狸（从主视觉水彩里裁出，透明底融进纸面）。
/// 星球只留在「生长」页页头 —— 每页各有一个意象，不重复。
/// 内容顺序按"由近及远"排：先是我（狐狸、名字），再是近四个月的行动量
/// （4 个月的迷你月历排成一行，点进去看按月 / 按年统计），最后是入口
/// （聊聊 / Sutdown 博客 / 我的信息 / 设置 / 检查更新 / 导出）。
class TraceDrawer extends StatelessWidget {
  final Store store;
  final VoidCallback onOpenChat;
  final VoidCallback onOpenBlog;
  final VoidCallback onOpenMe;
  final VoidCallback onOpenStats;
  final VoidCallback onOpenSettings;
  final VoidCallback onCheckUpdate;
  final VoidCallback onExport;

  const TraceDrawer({
    super.key,
    required this.store,
    required this.onOpenChat,
    required this.onOpenBlog,
    required this.onOpenMe,
    required this.onOpenStats,
    required this.onOpenSettings,
    required this.onCheckUpdate,
    required this.onExport,
  });

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size.width;
    final width = screen >= 600 ? 360.0 : screen * 0.84;

    return Drawer(
      width: width,
      backgroundColor: P.paper,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 12),
                    children: [
                      _me(),
                      const SizedBox(height: 22),
                      _heatBlock(context),
                      const SizedBox(height: 20),
                      _entry(
                        PrinceGlyph.chat,
                        '聊聊',
                        beta: true,
                        onTap: () {
                          Navigator.pop(context);
                          onOpenChat();
                        },
                      ),
                      _entry(
                        PrinceGlyph.globe,
                        'Sutdown 博客',
                        onTap: () {
                          Navigator.pop(context);
                          onOpenBlog();
                        },
                      ),
                      _entry(
                        PrinceGlyph.person,
                        '我的信息',
                        onTap: () {
                          Navigator.pop(context);
                          onOpenMe();
                        },
                      ),
                      _entry(
                        PrinceGlyph.gear,
                        '设置',
                        onTap: () {
                          Navigator.pop(context);
                          onOpenSettings();
                        },
                      ),
                      _entry(
                        PrinceGlyph.spark,
                        '检查更新',
                        onTap: () {
                          Navigator.pop(context);
                          onCheckUpdate();
                        },
                      ),
                      _entry(
                        PrinceGlyph.download,
                        '导出全部内容',
                        onTap: () {
                          Navigator.pop(context);
                          onExport();
                        },
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(22, 0, 22, 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        'TRACE',
                        style: TextStyle(
                          fontSize: 11,
                          color: P.hint,
                          letterSpacing: 3.2,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(width: 6),
                      PrinceStar(size: 5, color: Color(0xFFE2C48D)),
                      Spacer(),
                      // 页脚一架小飞机：这页小书里的事，都由它捎来捎去
                      PrinceArt(PrinceArt.plane, height: 24),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ---------- 顶部：B-612 星球 + 我 ----------

  Widget _me() {
    final p = store.profile;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'B-612',
                style: TextStyle(
                  fontSize: 9.5,
                  color: P.gold,
                  letterSpacing: 2.6,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      p.name.isEmpty ? '还没写下名字' : p.name,
                      style: const TextStyle(
                        fontSize: 21,
                        color: P.ink,
                        fontWeight: FontWeight.w400,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  // 名字旁边别一朵小玫瑰：B-612 上那朵独一无二的花
                  if (p.name.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    const PrinceArt(PrinceArt.rose, height: 20),
                  ],
                ],
              ),
              if (p.motto.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(
                  p.motto,
                  style: const TextStyle(fontSize: 11.5, color: P.ink2, height: 1.5, letterSpacing: 0.2),
                ),
              ],
              if (p.city.isNotEmpty || p.field.isNotEmpty) ...[
                const SizedBox(height: 7),
                Text(
                  [p.city, p.field].where((e) => e.isNotEmpty).join(' · '),
                  style: const TextStyle(fontSize: 10.5, color: P.hint, letterSpacing: 0.3),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 6),
        // 小狐狸是贴纸总集里的透明底水彩，直接摆在纸面上 ——
        // 画册里长出来的，不是贴上去的 App 图标。旁边落两颗小星，像坐在夜里。
        Padding(
          padding: const EdgeInsets.only(right: 4, top: 2),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Transform.rotate(
                angle: 0.02,
                child: const PrinceArt(PrinceArt.fox, height: 96),
              ),
              const Positioned(
                top: 6,
                left: -4,
                child: PrinceStar(size: 8, color: Color(0xFFEBCB93)),
              ),
              const Positioned(
                bottom: 10,
                right: -2,
                child: PrinceStar(size: 5, color: Color(0xFFE3B7B4)),
              ),
              // 狐狸脚边留下的几枚小脚印，一路落在纸上，不挡名字
              const Positioned(
                left: 2,
                bottom: -14,
                child: PrincePawTrail(width: 48, height: 28, color: Color(0xFFE3D2B4)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------- 近四个月贡献格子 ----------

  Widget _heatBlock(BuildContext context) {
    final now = DateTime.now();
    final counts = store.dayCounts;
    final months = [for (var i = 3; i >= 0; i--) DateTime(now.year, now.month - i, 1)];
    final from = months.first;

    var activeDays = 0;
    var total = 0;
    counts.forEach((d, n) {
      if (!d.isBefore(from)) {
        activeDays++;
        total += n;
      }
    });

    final grid = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Text(
              '近四个月',
              style: TextStyle(fontSize: 11, color: P.ink2, letterSpacing: 0.6, fontWeight: FontWeight.w500),
            ),
            const Spacer(),
            const Text(
              '翻翻看',
              style: TextStyle(fontSize: 11, color: P.brown, letterSpacing: 0.3),
            ),
            const SizedBox(width: 2),
            const PrinceIcon(PrinceGlyph.chevron, size: 11, color: P.brown, stroke: 1.4),
          ],
        ),
        const SizedBox(height: 14),
        // 四个月挤在一行里：按可用宽度反推格子边长（上限仍是 9px），
        // 窄屏上自动缩一点，不让第四个月掉到第二行或溢出。
        LayoutBuilder(
          builder: (context, c) {
            const spacing = 11.0;
            const gap = 3.0;
            final colsList = [for (final m in months) _colsOf(m)];
            final totalCols = colsList.fold<int>(0, (a, b) => a + b);
            final raw = (c.maxWidth - spacing * (months.length - 1) - (totalCols - months.length) * gap) /
                totalCols;
            final size = raw.clamp(5.5, 9.0);
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < months.length; i++) ...[
                  if (i > 0) const SizedBox(width: spacing),
                  _miniMonth(months[i], counts, now, size, gap),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 13),
        Row(
          children: [
            Text(
              activeDays == 0 ? '这四个月还没落下第一笔' : '$activeDays 天落了笔 · 共 $total 条',
              style: const TextStyle(fontSize: 10.5, color: P.hint, letterSpacing: 0.2),
            ),
            const Spacer(),
            const PrinceHeatLegend(cell: 8, gap: 3, denseLabels: true),
          ],
        ),
      ],
    );

    // 整块可点：标题上的「看统计」只是提示，点哪都进统计页
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Navigator.pop(context);
        onOpenStats();
      },
      child: grid,
    );
  }

  /// 一个月在迷你月历里占几列（一列一周）
  int _colsOf(DateTime m) {
    final total = DateTime(m.year, m.month + 1, 0).day;
    return ((total + m.weekday - 1) / 7).ceil();
  }

  /// 一个月的小热力格：一列一周、一行周一→周日，和 GitHub 同构。
  /// 当月只画到今天 —— 未来日期不再用浅色块占位，空着就是空着。
  Widget _miniMonth(DateTime m, Map<DateTime, int> counts, DateTime now, double size, double gap) {
    final total = DateTime(m.year, m.month + 1, 0).day;
    final offset = m.weekday - 1;
    final cols = ((total + offset) / 7).ceil();
    final isThis = m.year == now.year && m.month == now.month;
    final lastVisible = isThis ? now.day : total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${m.month} 月',
          style: TextStyle(
            fontSize: 10,
            height: 1.1,
            color: isThis ? P.brown : P.ink2,
            fontWeight: isThis ? FontWeight.w600 : FontWeight.w400,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 7),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var c = 0; c < cols; c++)
              Padding(
                padding: EdgeInsets.only(right: c == cols - 1 ? 0 : gap),
                child: Column(
                  children: [
                    for (var r = 0; r < 7; r++)
                      Padding(
                        padding: EdgeInsets.only(bottom: gap),
                        child: _miniCell(
                          c * 7 + r - offset + 1,
                          total,
                          lastVisible,
                          m,
                          isThis ? now.day : -1,
                          counts,
                          size,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _miniCell(
    int day,
    int total,
    int lastVisible,
    DateTime m,
    int today,
    Map<DateTime, int> counts,
    double size,
  ) {
    if (day < 1 || day > total || day > lastVisible) {
      return SizedBox(width: size, height: size);
    }
    final n = counts[DateTime(m.year, m.month, day)] ?? 0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: heatColor(n),
        border: day == today ? Border.all(color: P.gold, width: 1.2) : null,
      ),
    );
  }

  // ---------- 入口行 ----------

  Widget _entry(PrinceGlyph glyph, String label, {bool beta = false, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: [
            PrinceIcon(glyph, size: 18, color: P.brown, stroke: 1.4),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(fontSize: 14, color: P.ink, letterSpacing: 0.3),
            ),
            if (beta) ...[
              const SizedBox(width: 7),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: const BoxDecoration(color: P.lilacSoft),
                child: const Text(
                  'BETA',
                  style: TextStyle(
                    fontSize: 8,
                    color: Color(0xFF8D80A3),
                    letterSpacing: 0.6,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const Spacer(),
            const PrinceIcon(PrinceGlyph.chevron, size: 13, color: P.faint, stroke: 1.3),
          ],
        ),
      ),
    );
  }
}
