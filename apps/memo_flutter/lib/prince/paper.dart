import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// 纸面细线：分组用线，不用卡片外壳
class PrinceHairline extends StatelessWidget {
  final Color? color;
  const PrinceHairline({super.key, this.color});

  @override
  Widget build(BuildContext context) => Container(height: 1, color: color ?? P.line);
}

/// 小节题：暖棕小字 + 一条细线，替代「白卡 + 粗标题」的分组方式。
/// 像书页上的眉题，把下一段内容标出来，但不额外占一层容器。
class PrinceOverline extends StatelessWidget {
  final String text;
  const PrinceOverline(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(
            text,
            style: const TextStyle(
              fontSize: 11,
              color: P.brown,
              letterSpacing: 2.2,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(child: PrinceHairline()),
        ],
      ),
    );
  }
}

/// 文字页签：选中暖棕 + 下方 2px 短横线，和底栏同一套语法。
/// 不用胶囊底块 —— 胶囊把两个选项包进一个圆框里，像一个悬浮控件，
/// 而页签只是「看哪一段」的选择，直接排在纸上就够。
class PrinceTextTabs extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onTap;
  final bool center;

  const PrinceTextTabs(
    this.labels, {
    super.key,
    required this.index,
    required this.onTap,
    this.center = false,
  });

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var i = 0; i < labels.length; i++) {
      final active = i == index;
      children.add(
        GestureDetector(
          onTap: () => onTap(i),
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 13,
                    letterSpacing: 0.4,
                    color: active ? P.brown : P.ink2,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 5),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOut,
                  width: active ? 16 : 0,
                  height: 2,
                  decoration: BoxDecoration(
                    color: P.brown,
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Row(
      mainAxisSize: center ? MainAxisSize.min : MainAxisSize.max,
      mainAxisAlignment: center ? MainAxisAlignment.center : MainAxisAlignment.start,
      children: children,
    );
  }
}
