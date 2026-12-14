import 'package:material_ui/material_ui.dart';

/// 小王子线描符号集
///
/// 造型取自 1943 年原版插画：卷发围巾的男孩、层层花瓣的玫瑰、五角星、
/// 卵石般的小行星、装在箱子里的羊、被大人当成帽子的那条蟒蛇。
///
/// 全部在 64 单位坐标系里画，再整体缩放到目标尺寸，
/// 描边宽度反过来补偿 —— 所以 22px 和 86px 看起来粗细一致，不会糊。
enum HandGlyph {
  /// 一颗星（记录）
  star,

  /// 玫瑰（生长）
  rose,

  /// 小王子（我）
  prince,

  /// 小行星 B-612（装饰）
  planet,

  /// 箱子里的羊（空状态）
  sheep,

  /// 蛇吞象 —— 大人以为的帽子（装饰）
  hat,
}

class HandIcon extends StatelessWidget {
  final HandGlyph glyph;
  final double size;
  final Color color;
  final double stroke;

  const HandIcon(
    this.glyph, {
    super.key,
    this.size = 22,
    required this.color,
    this.stroke = 1.5,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _GlyphPainter(glyph, color, stroke),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  final HandGlyph glyph;
  final Color color;
  final double stroke;

  _GlyphPainter(this.glyph, this.color, this.stroke);

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    if (side <= 0) return;
    final s = side / 64.0;
    // 小尺寸时省掉内部细线，否则像素级糊成一团
    final detailed = side >= 30;

    canvas.save();
    canvas.scale(s);

    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke / s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final dot = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    void draw(Path path) => canvas.drawPath(path, line);

    switch (glyph) {
      // ── 星：五角，略歪一点才像手贴上去的 ──
      case HandGlyph.star:
        canvas.translate(32, 32);
        canvas.rotate(-0.055);
        canvas.translate(-32, -32);
        draw(Path()
          ..moveTo(32, 10)
          ..lineTo(37.6, 24.3)
          ..lineTo(52.9, 25.2)
          ..lineTo(41.0, 34.9)
          ..lineTo(44.9, 49.8)
          ..lineTo(32, 41.5)
          ..lineTo(19.1, 49.8)
          ..lineTo(23.0, 34.9)
          ..lineTo(11.1, 25.2)
          ..lineTo(26.4, 24.3)
          ..close());
        break;

      // ── 玫瑰：上宽下窄的杯，层瓣 + 尖萼 + 长茎 + 两片叶 ──
      case HandGlyph.rose:
        // 杯体外壁
        draw(Path()
          ..moveTo(20, 20)
          ..cubicTo(21, 27, 26, 31, 32, 31)
          ..cubicTo(38, 31, 43, 27, 44, 20));
        // 左右两瓣口沿
        draw(Path()
          ..moveTo(20, 20)
          ..cubicTo(22, 14.5, 26, 12.5, 32, 12.5)
          ..cubicTo(38, 12.5, 42, 14.5, 44, 20));
        // 茎
        draw(Path()
          ..moveTo(32, 31)
          ..cubicTo(31, 40, 33, 49, 32, 59));
        // 左叶
        draw(Path()
          ..moveTo(32, 46)
          ..cubicTo(27, 41, 20, 42, 17.5, 46.5)
          ..cubicTo(21, 50.5, 28.5, 50, 32, 46)
          ..close());
        // 右叶
        draw(Path()
          ..moveTo(32, 52)
          ..cubicTo(37, 47, 44.5, 48, 47, 52.5)
          ..cubicTo(43.5, 56.5, 36, 56, 32, 52)
          ..close());
        if (detailed) {
          // 内层花瓣
          draw(Path()..moveTo(26.5, 13.5)..cubicTo(27.2, 19, 28.6, 24, 31, 27.5));
          draw(Path()..moveTo(37.5, 13.5)..cubicTo(36.8, 19, 35.4, 24, 33, 27.5));
          draw(Path()..moveTo(32, 12.5)..cubicTo(31.6, 18, 31.8, 23, 32, 28));
          // 花萼尖
          draw(Path()..moveTo(25, 30.5)..cubicTo(23.5, 33, 22, 35, 20, 37));
          draw(Path()..moveTo(39, 30.5)..cubicTo(40.5, 33, 42, 35, 44, 37));
          // 叶脉
          draw(Path()..moveTo(31.5, 46.3)..cubicTo(26, 45.6, 22, 45.8, 18.5, 46.4));
          draw(Path()..moveTo(32.5, 52.3)..cubicTo(38, 51.6, 42, 51.8, 45.5, 52.4));
        }
        break;

      // ── 小王子：卷发 + 围巾两条飘带 ──
      case HandGlyph.prince:
        draw(Path()
          ..addOval(Rect.fromCenter(
            center: const Offset(32, 25),
            width: 19,
            height: 21,
          )));
        // 头顶三撮翘起的卷发
        draw(Path()
          ..moveTo(22.5, 23)
          ..cubicTo(22, 16.5, 25.5, 12.8, 28.5, 13.5)
          ..cubicTo(27.5, 9, 31.5, 7, 32.2, 10.5)
          ..cubicTo(33, 7.2, 37.5, 8.5, 36, 13)
          ..cubicTo(40, 12.5, 42.5, 17, 42, 23));
        // 绕颈的围巾
        draw(Path()..moveTo(23, 36)..cubicTo(27.5, 39, 36.5, 39, 41, 36));
        // 两条飘带
        draw(Path()..moveTo(41, 36)..cubicTo(46, 35.5, 50, 38, 52, 43.5));
        draw(Path()..moveTo(40.5, 38)..cubicTo(44, 41.5, 45, 46.5, 43.5, 51));
        if (detailed) {
          canvas.drawCircle(const Offset(28.6, 26), 1.05, dot);
          canvas.drawCircle(const Offset(35.4, 26), 1.05, dot);
          draw(Path()..moveTo(29.5, 31.2)..cubicTo(31, 32.4, 33, 32.4, 34.5, 31.2));
        }
        break;

      // ── 小行星：卵石 + 两座火山 + 一株玫瑰 ──
      case HandGlyph.planet:
        draw(Path()
          ..moveTo(10, 41)
          ..cubicTo(10, 34.5, 19.5, 31, 32, 31)
          ..cubicTo(44.5, 31, 54, 34.5, 54, 41)
          ..cubicTo(54, 47.5, 44.5, 51.5, 32, 51.5)
          ..cubicTo(19.5, 51.5, 10, 47.5, 10, 41)
          ..close());
        // 两座火山
        draw(Path()..moveTo(19.5, 33.8)..lineTo(23.5, 26.5)..lineTo(27.5, 33.8));
        draw(Path()..moveTo(35.5, 33)..lineTo(38.5, 27)..lineTo(41.5, 33));
        // 星球上的玫瑰
        draw(Path()..moveTo(47, 39)..lineTo(47, 32));
        draw(Path()
          ..moveTo(44.8, 33)
          ..cubicTo(44.8, 30, 45.6, 29, 47, 30.4)
          ..cubicTo(48.4, 29, 49.2, 30, 49.2, 33));
        if (detailed) {
          draw(Path()..moveTo(23.5, 26.5)..cubicTo(23, 24, 25, 22.5, 24.2, 20));
          draw(Path()..moveTo(38.5, 27)..cubicTo(38, 25, 39.5, 23.5, 39, 21.5));
        }
        break;

      // ── 箱子里的羊：只画箱子和几个呼吸孔 ──
      case HandGlyph.sheep:
        draw(Path()
          ..moveTo(15, 29)
          ..lineTo(15, 53)
          ..lineTo(45, 53)
          ..lineTo(45, 29));
        draw(Path()
          ..moveTo(15, 29)
          ..lineTo(22, 21)
          ..lineTo(52, 21)
          ..lineTo(45, 29));
        draw(Path()
          ..moveTo(45, 29)
          ..lineTo(52, 21)
          ..lineTo(52, 45)
          ..lineTo(45, 53));
        canvas.drawCircle(const Offset(22, 43), 1.5, dot);
        canvas.drawCircle(const Offset(27, 37), 1.5, dot);
        canvas.drawCircle(const Offset(32, 45), 1.5, dot);
        break;

      // ── 蛇吞象：大人一口咬定是帽子 ──
      case HandGlyph.hat:
        draw(Path()
          ..moveTo(16, 41)
          ..cubicTo(16, 31, 23, 25, 32, 25)
          ..cubicTo(41, 25, 48, 31, 48, 41));
        draw(Path()
          ..moveTo(8, 42)
          ..cubicTo(18, 45.5, 46, 45.5, 56, 42));
        break;
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GlyphPainter old) =>
      old.glyph != glyph || old.color != color || old.stroke != stroke;
}
