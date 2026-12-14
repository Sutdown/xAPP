import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// 进度条
///
/// 参考图里的进度条是 8px 厚、两头全圆的粗条，比市面上常见的 3~4px 要重得多。
/// 用 Stack + 两个圆角容器画，不用 LinearProgressIndicator ——
/// 后者带默认动画和最小高度约束，8px 时会被裁掉一半圆角。
class PrinceProgress extends StatelessWidget {
  final double value;
  final double height;
  final Color color;
  final Color track;

  const PrinceProgress(
    this.value, {
    super.key,
    this.height = 8,
    this.color = P.gold,
    this.track = P.track,
  });

  @override
  Widget build(BuildContext context) {
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return LayoutBuilder(
      builder: (ctx, cons) {
        final width = cons.maxWidth.isFinite ? cons.maxWidth : 0.0;
        return Stack(
          children: [
            Container(
              height: height,
              decoration: BoxDecoration(
                color: track,
                borderRadius: BorderRadius.circular(height),
              ),
            ),
            if (v > 0)
              Container(
                width: width * v,
                height: height,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
          ],
        );
      },
    );
  }
}
