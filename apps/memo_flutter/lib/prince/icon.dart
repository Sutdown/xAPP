import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 功能性线性图标
///
/// 只在 24 单位坐标系里画直线和圆弧，圆头线帽，粗细随尺寸反向补偿 ——
/// 20px 和 44px 看起来一样细。底栏、列表行、按钮里的图标都用这套。
///
/// 和 [HandGlyph]（书里的玫瑰、羊、星球）分开：那套是插画语言，
/// 只在空状态和页边装饰里出现，不进导航栏。
enum PrinceGlyph {
  /// 记录
  book,

  /// 备忘录（待办）
  checkBox,

  /// 侧栏入口
  menu,

  /// 生长
  sprout,

  /// 聊聊
  chat,

  /// 我
  person,

  /// 观察 / 资讯
  globe,

  plus,
  check,
  back,
  chevron,
  gear,
  download,
  trash,

  /// 四角星（装饰，参考图里那种手绘小星）
  spark,

  /// 云（装饰）
  cloud,
}

class PrinceIcon extends StatelessWidget {
  final PrinceGlyph glyph;
  final double size;
  final Color color;
  final double stroke;

  /// 填充绘制：小星星和云用填充更好看
  final bool filled;

  const PrinceIcon(
    this.glyph, {
    super.key,
    this.size = 22,
    required this.color,
    this.stroke = 1.5,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _PrincePainter(glyph, color, stroke, filled),
    );
  }
}

class _PrincePainter extends CustomPainter {
  final PrinceGlyph glyph;
  final Color color;
  final double stroke;
  final bool filled;

  _PrincePainter(this.glyph, this.color, this.stroke, this.filled);

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    if (side <= 0) return;
    final s = side / 24.0;

    canvas.save();
    canvas.scale(s);

    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke / s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final paint = filled ? fill : line;
    void draw(Path p) => canvas.drawPath(p, paint);

    switch (glyph) {
      // ── 摊开的书 ──
      case PrinceGlyph.book:
        draw(Path()
          ..moveTo(12, 6.6)
          ..cubicTo(9.8, 4.9, 6.6, 4.4, 4.2, 5.1)
          ..lineTo(4.2, 17.6)
          ..cubicTo(6.6, 16.9, 9.8, 17.4, 12, 19.1)
          ..cubicTo(14.2, 17.4, 17.4, 16.9, 19.8, 17.6)
          ..lineTo(19.8, 5.1)
          ..cubicTo(17.4, 4.4, 14.2, 4.9, 12, 6.6)
          ..close());
        canvas.drawLine(const Offset(12, 6.9), const Offset(12, 18.6), line);
        break;

      // ── 待办：一个圆角方框，里面一个勾 ──
      case PrinceGlyph.checkBox:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(4.2, 4.2, 19.8, 19.8),
            const Radius.circular(5.4),
          ),
          line,
        );
        draw(Path()
          ..moveTo(8.6, 12.2)
          ..lineTo(11.5, 15.1)
          ..lineTo(16.2, 9.4));
        break;

      // ── 三横线：中间那根短一截，避免太像模版图标 ──
      case PrinceGlyph.menu:
        canvas.drawLine(const Offset(4.4, 7.6), const Offset(19.6, 7.6), line);
        canvas.drawLine(const Offset(4.4, 12), const Offset(15.4, 12), line);
        canvas.drawLine(const Offset(4.4, 16.4), const Offset(19.6, 16.4), line);
        break;

      // ── 一株芽：一根茎两片叶 ──
      case PrinceGlyph.sprout:        draw(Path()
          ..moveTo(12, 20)
          ..cubicTo(12, 16.5, 12, 13.5, 12, 11));
        draw(Path()
          ..moveTo(12, 14.2)
          ..cubicTo(8.4, 14.2, 6, 12.1, 6, 8.8)
          ..cubicTo(9.6, 8.8, 12, 10.9, 12, 14.2)
          ..close());
        draw(Path()
          ..moveTo(12, 11.4)
          ..cubicTo(12, 8.1, 14.4, 5.8, 18, 5.8)
          ..cubicTo(18, 9.1, 15.6, 11.4, 12, 11.4)
          ..close());
        break;

      // ── 对话气泡 ──
      case PrinceGlyph.chat:
        draw(Path()
          ..moveTo(5.2, 6.4)
          ..cubicTo(5.2, 5.4, 6, 4.6, 7, 4.6)
          ..lineTo(17, 4.6)
          ..cubicTo(18, 4.6, 18.8, 5.4, 18.8, 6.4)
          ..lineTo(18.8, 13.6)
          ..cubicTo(18.8, 14.6, 18, 15.4, 17, 15.4)
          ..lineTo(10.6, 15.4)
          ..lineTo(6.2, 19.2)
          ..lineTo(6.2, 15.4)
          ..cubicTo(5.6, 15.4, 5.2, 14.8, 5.2, 14.2)
          ..close());
        break;

      // ── 人 ──
      case PrinceGlyph.person:
        canvas.drawCircle(const Offset(12, 8.4), 3.3, line);
        draw(Path()
          ..moveTo(5.4, 19.6)
          ..cubicTo(5.4, 16, 8.4, 13.6, 12, 13.6)
          ..cubicTo(15.6, 13.6, 18.6, 16, 18.6, 19.6));
        break;

      case PrinceGlyph.plus:
        canvas.drawLine(const Offset(12, 5.6), const Offset(12, 18.4), line);
        canvas.drawLine(const Offset(5.6, 12), const Offset(18.4, 12), line);
        break;

      case PrinceGlyph.globe:
        canvas.drawCircle(const Offset(12, 12), 8.2, line);
        canvas.drawOval(Rect.fromCenter(center: const Offset(12, 12), width: 8.4, height: 16.4), line);
        canvas.drawLine(const Offset(3.8, 12), const Offset(20.2, 12), line);
        break;

      case PrinceGlyph.check:
        draw(Path()
          ..moveTo(5.4, 12.4)
          ..lineTo(9.8, 16.8)
          ..lineTo(18.6, 7.4));
        break;

      case PrinceGlyph.back:
        draw(Path()
          ..moveTo(14.4, 5.6)
          ..lineTo(7.6, 12)
          ..lineTo(14.4, 18.4));
        break;

      case PrinceGlyph.chevron:
        draw(Path()
          ..moveTo(9.6, 6)
          ..lineTo(15.4, 12)
          ..lineTo(9.6, 18));
        break;

      case PrinceGlyph.gear:
        canvas.drawCircle(const Offset(12, 12), 3.3, line);
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          final p1 = Offset(12 + 6.2 * math.cos(a), 12 + 6.2 * math.sin(a));
          final p2 = Offset(12 + 8.2 * math.cos(a), 12 + 8.2 * math.sin(a));
          canvas.drawLine(p1, p2, line);
        }
        break;

      case PrinceGlyph.download:
        canvas.drawLine(const Offset(12, 4.8), const Offset(12, 15), line);
        draw(Path()
          ..moveTo(7.6, 10.8)
          ..lineTo(12, 15)
          ..lineTo(16.4, 10.8));
        canvas.drawLine(const Offset(5.2, 19.6), const Offset(18.8, 19.6), line);
        break;

      case PrinceGlyph.trash:
        canvas.drawLine(const Offset(5.4, 7.4), const Offset(18.6, 7.4), line);
        draw(Path()
          ..moveTo(9.6, 7.4)
          ..lineTo(9.6, 5.6)
          ..lineTo(14.4, 5.6)
          ..lineTo(14.4, 7.4));
        draw(Path()
          ..moveTo(7.2, 7.6)
          ..lineTo(8.2, 19.8)
          ..lineTo(15.8, 19.8)
          ..lineTo(16.8, 7.6));
        break;

      case PrinceGlyph.spark:
        // 四角星：直边不行，得用二次曲线把腰收进去
        draw(Path()
          ..moveTo(12, 2.6)
          ..cubicTo(12.7, 8.2, 15.8, 11.3, 21.4, 12)
          ..cubicTo(15.8, 12.7, 12.7, 15.8, 12, 21.4)
          ..cubicTo(11.3, 15.8, 8.2, 12.7, 2.6, 12)
          ..cubicTo(8.2, 11.3, 11.3, 8.2, 12, 2.6)
          ..close());
        break;

      case PrinceGlyph.cloud:
        draw(Path()
          ..moveTo(7.2, 17.6)
          ..cubicTo(4.4, 17.6, 2.8, 15.6, 2.8, 13.6)
          ..cubicTo(2.8, 11.4, 4.6, 9.8, 6.9, 9.8)
          ..cubicTo(7.5, 7.1, 9.7, 5.4, 12.3, 5.4)
          ..cubicTo(15.3, 5.4, 17.7, 7.7, 17.9, 10.6)
          ..cubicTo(19.9, 11, 21.2, 12.4, 21.2, 14.1)
          ..cubicTo(21.2, 16.1, 19.6, 17.6, 17.4, 17.6)
          ..close());
        break;
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PrincePainter old) =>
      old.glyph != glyph || old.color != color ||
      old.stroke != stroke || old.filled != filled;
}
