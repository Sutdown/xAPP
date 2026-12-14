import 'package:material_ui/material_ui.dart';

import 'icon.dart';
import 'theme.dart';

/// 底栏一项
class PrinceTab {
  final PrinceGlyph glyph;
  final String label;
  const PrinceTab(this.glyph, this.label);
}

/// 底栏
///
/// 只放三件功能性的事，图标用线性图标，选中变暖棕并在文字下方压一条 2px 短横线。
/// 三项对应一条因果线：种下（答应自己的事）→ 记录（此刻的想法）→ 生长（长成的样子）。
/// 装饰性的小王子元素（星、玫瑰、小行星）全部收进插画里，不进导航栏 ——
/// 导航栏一旦放吉祥物，它就从"工具"变成"玩具"，点起来的信任感会掉。
class PrinceNavBar extends StatelessWidget {
  final List<PrinceTab> tabs;
  final int index;
  final ValueChanged<int> onTap;

  const PrinceNavBar({
    super.key,
    required this.tabs,
    required this.index,
    required this.onTap,
  });

  static const defaultTabs = [
    PrinceTab(PrinceGlyph.checkBox, '种下'),
    PrinceTab(PrinceGlyph.book, '记录'),
    PrinceTab(PrinceGlyph.sprout, '生长'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: P.card,
        border: Border(top: BorderSide(color: P.cardLine)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
      child: SizedBox(
        height: 62,
        child: Row(
          children: [
            for (var i = 0; i < tabs.length; i++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      PrinceIcon(
                        tabs[i].glyph,
                        size: 21,
                        stroke: 1.4,
                        color: i == index ? P.brown : P.ink2,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        tabs[i].label,
                        style: TextStyle(
                          fontSize: 10.5,
                          letterSpacing: 0.4,
                          color: i == index ? P.brown : P.ink2,
                          fontWeight: i == index ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // 选中短横线，未选中留同高度的空位，切换时文字不跳
                      Container(
                        width: 14,
                        height: 2,
                        decoration: BoxDecoration(
                          color: i == index ? P.brown : Colors.transparent,
                          borderRadius: BorderRadius.circular(2),
                        ),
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
}
