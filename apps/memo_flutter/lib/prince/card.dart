import 'package:material_ui/material_ui.dart';

import 'icon.dart';
import 'theme.dart';

/// 绘本卡
///
/// 纯白底 + 1px #F0EDE5 描边。没有阴影 —— 参考图里没有一张卡是靠阴影浮起来的，
/// 它们靠"白卡压在米白纸上"这一层明度差，这正是印刷品的做法。
class PrinceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;
  final EdgeInsets? margin;

  const PrinceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.borderColor,
    this.onTap,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final box = Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? P.card,
        borderRadius: princeRadius,
        border: Border.all(color: borderColor ?? P.cardLine, width: 1),
      ),
      child: child,
    );
    if (onTap == null) return box;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: box,
    );
  }
}

/// 小节标题：左边一行小字，右边可选的动作
class PrinceSection extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const PrinceSection(this.title, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
              color: P.ink,
            ),
          ),
          const Spacer(),
          if (action != null)
            GestureDetector(
              onTap: onAction,
              behavior: HitTestBehavior.opaque,
              child: Row(
                children: [
                  Text(
                    action!,
                    style: const TextStyle(fontSize: 11.5, color: P.ink2),
                  ),
                  const SizedBox(width: 2),
                  const PrinceIcon(PrinceGlyph.chevron, size: 12, color: P.faint),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 列表行：图标 + 标题 + 右侧箭头，直接印在纸面上，脚下一条 1px 细线。
/// 不再包米黄圆角卡片 —— 「我的信息」和记录页、能力页共用同一种行语法。
class PrinceTile extends StatelessWidget {
  final PrinceGlyph glyph;
  final String label;
  final String? trailing;
  final VoidCallback? onTap;
  final Color? labelColor;

  const PrinceTile(
    this.glyph,
    this.label, {
    super.key,
    this.trailing,
    this.onTap,
    this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 15),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: P.line)),
        ),
        child: Row(
          children: [
            PrinceIcon(glyph, size: 18, color: P.brown, stroke: 1.4),
            const SizedBox(width: 13),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  letterSpacing: 0.2,
                  color: labelColor ?? P.ink,
                ),
              ),
            ),
            if (trailing != null) ...[
              Text(
                trailing!,
                style: const TextStyle(fontSize: 12, color: P.ink2),
              ),
              const SizedBox(width: 6),
            ],
            const PrinceIcon(PrinceGlyph.chevron, size: 13, color: P.faint),
          ],
        ),
      ),
    );
  }
}

/// 深墨药丸按钮（参考图右下角那颗 Go Explore）
class PrinceButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final PrinceGlyph? glyph;
  final bool outlined;

  const PrinceButton(
    this.text, {
    super.key,
    this.onPressed,
    this.glyph,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = outlined ? P.brown : Colors.white;
    return GestureDetector(
      onTap: onPressed,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: outlined ? Colors.transparent : P.ink,
          borderRadius: princeRadiusPill,
          border: outlined ? Border.all(color: P.brown, width: 1) : null,
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (glyph != null) ...[
                PrinceIcon(glyph!, size: 15, color: fg, stroke: 1.6),
                const SizedBox(width: 7),
              ],
              Text(
                text,
                style: TextStyle(
                  fontSize: 13,
                  color: fg,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
