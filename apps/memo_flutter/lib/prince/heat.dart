import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// 记录密度的四档色阶：暖棕谱，不用 GitHub 那套绿。
/// 侧栏 mini 月历和统计页共用这一套，颜色含义永远一致。
Color heatColor(int n) {
  if (n <= 0) return P.track;
  if (n == 1) return const Color(0xFFE6DAC4);
  if (n == 2) return const Color(0xFFC6AC84);
  if (n == 3) return const Color(0xFF9E8455);
  return P.brown;
}

/// 「少 ■■■■■ 多」图例
class PrinceHeatLegend extends StatelessWidget {
  final double cell;
  final double gap;
  final bool denseLabels;

  const PrinceHeatLegend({
    super.key,
    this.cell = 8,
    this.gap = 3,
    this.denseLabels = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: denseLabels ? 8.5 : 9, color: P.faint, letterSpacing: 0.2);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('少', style: style),
        const SizedBox(width: 4),
        for (final n in [0, 1, 2, 3, 5])
          Padding(
            padding: EdgeInsets.only(right: gap),
            child: Container(
              width: cell,
              height: cell,
              decoration: BoxDecoration(
                color: heatColor(n),
                borderRadius: BorderRadius.circular(cell * 0.28),
              ),
            ),
          ),
        const SizedBox(width: 1),
        Text('多', style: style),
      ],
    );
  }
}
