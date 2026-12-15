import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// 标签色调
///
/// 只有"选中"才用实心暖棕，其余一律纸面上的字 —— 一张纸里出现两个实心块，
/// 视觉上会互相抢，参考图里也是只有当前筛选是深色。
enum PrinceTone { brown, blue, lilac, rose, gold, plain }

/// 分类标签
///
/// 纸面风格：展示用的标签就是「一点 + 字」，不再套胶囊外壳；
/// 需要点选的（编辑记录时选分类）用直角小方印，选中实心暖棕。
class PrinceTag extends StatelessWidget {
  final String text;
  final PrinceTone tone;
  final bool selected;
  final VoidCallback? onTap;
  final bool dense;

  const PrinceTag(
    this.text, {
    super.key,
    this.tone = PrinceTone.blue,
    this.selected = false,
    this.onTap,
    this.dense = false,
  });

  Color get _dot => switch (tone) {
        PrinceTone.brown => P.brown,
        PrinceTone.blue => P.blue,
        PrinceTone.lilac => P.lilac,
        PrinceTone.rose => P.rose,
        PrinceTone.gold => P.gold,
        PrinceTone.plain => P.faint,
      };

  Color get _ink => switch (tone) {
        PrinceTone.brown => P.brown,
        PrinceTone.rose => P.rose,
        PrinceTone.plain => P.ink2,
        _ => P.ink2,
      };

  @override
  Widget build(BuildContext context) {
    // 只读展示：色点 + 文字，和记录页行内的分类是同一套语法
    if (onTap == null) {
      final size = dense ? 5.0 : 6.0;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: _dot, shape: BoxShape.circle),
          ),
          SizedBox(width: dense ? 5 : 6),
          Text(
            text,
            style: TextStyle(
              fontSize: dense ? 10.5 : 11.5,
              height: 1.3,
              letterSpacing: 0.3,
              color: _ink,
            ),
          ),
        ],
      );
    }

    // 可点选：直角方印，不用圆角胶囊
    final box = Container(
      constraints: BoxConstraints(minHeight: dense ? 24 : 28),
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 9 : 11,
        vertical: dense ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: selected ? P.brown : Colors.transparent,
        border: Border.all(color: selected ? P.brown : P.line2, width: 1),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          text,
          style: TextStyle(
            fontSize: dense ? 10.5 : 12,
            height: 1.3,
            letterSpacing: 0.3,
            color: selected ? Colors.white : P.ink2,
            fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
          ),
        ),
      ),
    );
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: box,
    );
  }
}
