import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// 标签色调
///
/// 只有"选中"才用实心暖棕，其余一律淡底 —— 一张卡里出现两个实心块，
/// 视觉上会互相抢，参考图里也是只有当前筛选是深色。
enum PrinceTone { brown, blue, lilac, rose, gold, plain }

/// 胶囊标签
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

  Color get _soft => switch (tone) {
        PrinceTone.brown => P.brownSoft,
        PrinceTone.blue => P.blueSoft,
        PrinceTone.lilac => P.lilacSoft,
        PrinceTone.rose => P.roseSoft,
        PrinceTone.gold => P.goldSoft,
        PrinceTone.plain => Colors.transparent,
      };

  Color get _ink => switch (tone) {
        PrinceTone.rose => P.rose,
        PrinceTone.plain => P.ink2,
        _ => P.ink,
      };

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : _ink;
    final box = Container(
      constraints: BoxConstraints(minHeight: dense ? 20 : 28),
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 8 : 12,
        vertical: dense ? 2 : 5,
      ),
      decoration: BoxDecoration(
        color: selected ? P.brown : _soft,
        borderRadius: princeRadiusPill,
        border: tone == PrinceTone.plain && !selected
            ? Border.all(color: P.line2, width: 1)
            : null,
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          text,
          style: TextStyle(
            fontSize: dense ? 10 : 12,
            height: 1.3,
            letterSpacing: 0.3,
            color: fg,
            fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
          ),
        ),
      ),
    );
    if (onTap == null) return box;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: box,
    );
  }
}
