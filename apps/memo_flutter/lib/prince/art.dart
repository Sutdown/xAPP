import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 插画
///
/// 素材是水彩扫描件，原图四周是一圈奶油底 —— 直接用会看到一块矩形贴纸，
/// 这是"贴上去"和"印上去"的分界。
///
/// 处理方式在素材侧：`tools/prince_assets.py` 把奶油底按亮度抠成 alpha，
/// 得到花瓣边缘保留水痕的透明 PNG。UI 这边只需要按尺寸摆放。
///
/// 为什么不用 `ColorFiltered(Colors.white, BlendMode.multiply)`：
/// multiply 与白色相乘是恒等变换（out = src × 1），一张奶油底的图乘完还是奶油底，
/// 方块边界一点不会消失。CSS 的 mix-blend-mode: multiply 之所以能融进去，
/// 前提是图的底色为纯白（白 × 纸 = 纸）；奶油底永远乘不出纸色。
/// 抠成透明是同一效果的严格做法，而且在纯白卡片上也不会露馅。
class PrinceArt extends StatelessWidget {
  final String asset;
  final double? height;
  final double? width;
  final Alignment alignment;

  const PrinceArt(
    this.asset, {
    super.key,
    this.height,
    this.width,
    this.alignment = Alignment.center,
  });

  /// 插画（来自两套水彩素材，全部透明底）
  static const hero = 'assets/prince/hero.png';
  static const rose = 'assets/prince/rose.png';
  static const planet = 'assets/prince/planet.png';

  /// 贴纸总集里裁出的元素（tools/sheet_assets.py）
  static const fox = 'assets/prince/fox.png';
  static const princeFox = 'assets/prince/prince_fox_sit.png';
  static const princeHugFox = 'assets/prince/prince_hug_fox.png';
  static const domeRose = 'assets/prince/dome_rose.png';
  static const wateringCan = 'assets/prince/watering_can.png';
  static const sheep = 'assets/prince/sheep.png';
  static const moon = 'assets/prince/moon.png';
  static const stamp = 'assets/prince/stamp.png';
  static const scarf = 'assets/prince/scarf.png';
  static const crown = 'assets/prince/crown.png';
  static const shootingStar = 'assets/prince/stars.png';
  static const cloud = 'assets/prince/cloud.png';
  static const bookOpen = 'assets/prince/book_open.png';
  static const bookClosed = 'assets/prince/book_closed.png';
  static const sheepSleep = 'assets/prince/sheep_sleep.png';
  static const plane = 'assets/prince/plane.png';

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      height: height,
      width: width,
      fit: BoxFit.contain,
      alignment: alignment,
      filterQuality: FilterQuality.medium,
    );
  }
}

/// 页头插画：整幅水彩铺在纸面上，四周撒星点
///
/// 参考图里每页顶上都是一整片画，标题压在画的下沿 —— 页面像翻开的绘本内页，
/// 而不是"顶上一条色带"。星星位置写死，不随机。
class PrincePageHead extends StatelessWidget {
  final String asset;
  final double height;
  final Widget? footer;

  /// 右上角浮一朵小云：和星点一起把页头的留白变成一小片天空
  final bool cloud;

  const PrincePageHead({
    super.key,
    required this.asset,
    this.height = 176,
    this.footer,
    this.cloud = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: height,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Positioned.fill(
                child: Image.asset(
                  asset,
                  fit: BoxFit.contain,
                  alignment: Alignment.bottomCenter,
                  filterQuality: FilterQuality.medium,
                ),
              ),
              if (cloud)
                const Positioned(
                  top: 12,
                  right: 14,
                  child: Opacity(opacity: 0.85, child: PrinceArt(PrinceArt.cloud, height: 20)),
                ),
              // 星点浮在画的留白里，颜色跟着金/玫瑰走
              const Positioned(top: 6, left: 12, child: PrinceStar(size: 9, color: Color(0xFFEBCB93))),
              const Positioned(top: 34, left: 52, child: PrinceStar(size: 6, color: Color(0xFFEBCB93))),
              const Positioned(top: 2, right: 34, child: PrinceStar(size: 7, color: Color(0xFFE3B7B4))),
              const Positioned(top: 46, right: 8, child: PrinceStar(size: 5, color: Color(0xFFEBCB93))),
            ],
          ),
        ),
        ?footer,
      ],
    );
  }
}

/// 页边的小装饰：几颗四角星 + 一朵云，位置写死，不用随机 ——
/// 每次打开位置都一样，才像印刷品而不是生成器
class PrinceSprinkles extends StatelessWidget {
  final double opacity;
  const PrinceSprinkles({super.key, this.opacity = 0.55});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Opacity(
        opacity: opacity,
        child: Stack(
          children: const [
            Positioned(
              top: 6,
              right: 74,
              child: PrinceStar(size: 10, color: Color(0xFFE8CB94)),
            ),
            Positioned(
              top: 34,
              right: 22,
              child: PrinceStar(size: 7, color: Color(0xFFE8CB94)),
            ),
            Positioned(
              top: 18,
              right: 40,
              child: PrinceStar(size: 5, color: Color(0xFFE0B0B0)),
            ),
          ],
        ),
      ),
    );
  }
}

class PrinceStar extends StatelessWidget {
  final double size;
  final Color color;
  const PrinceStar({super.key, this.size = 8, required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size(size, size), painter: _StarPainter(color));
  }
}

/// 小狐狸走过留下的一串小脚印：四枚掌印沿着弧线排开，越走越淡越小。
/// 画在纸上、不当控件用，所以包了一层 [IgnorePointer]。
class PrincePawTrail extends StatelessWidget {
  final double width;
  final double height;
  final Color color;
  const PrincePawTrail({
    super.key,
    this.width = 54,
    this.height = 36,
    this.color = const Color(0xFFE3D2B4),
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        size: Size(width, height),
        painter: _PawPainter(color),
      ),
    );
  }
}

class _PawPainter extends CustomPainter {
  final Color color;
  _PawPainter(this.color);

  // (x, y, 大小比例, 旋转角)：从右上往左下走
  static const _steps = [
    (0.80, 0.14, 0.26, 0.55),
    (0.52, 0.40, 0.23, 0.22),
    (0.30, 0.68, 0.19, -0.18),
    (0.58, 0.90, 0.15, -0.42),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final unit = size.shortestSide;
    for (final s in _steps) {
      final r = unit * s.$3;
      canvas.save();
      canvas.translate(size.width * s.$1, size.height * s.$2);
      canvas.rotate(s.$4);
      // 掌垫
      canvas.drawOval(
        Rect.fromCenter(center: Offset(0, r * 0.3), width: r * 1.1, height: r * 0.86),
        paint,
      );
      // 三枚趾点
      for (final a in const [-0.72, 0.0, 0.72]) {
        final dx = math.sin(a) * r * 0.6;
        final dy = -math.cos(a) * r * 0.62 + r * 0.02;
        canvas.drawCircle(Offset(dx, dy), r * 0.21, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _PawPainter old) => old.color != color;
}

class _StarPainter extends CustomPainter {
  final Color color;
  _StarPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2;
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..cubicTo(c.dx + r * 0.12, c.dy - r * 0.45, c.dx + r * 0.45, c.dy - r * 0.12, c.dx + r, c.dy)
      ..cubicTo(c.dx + r * 0.45, c.dy + r * 0.12, c.dx + r * 0.12, c.dy + r * 0.45, c.dx, c.dy + r)
      ..cubicTo(c.dx - r * 0.12, c.dy + r * 0.45, c.dx - r * 0.45, c.dy + r * 0.12, c.dx - r, c.dy)
      ..cubicTo(c.dx - r * 0.45, c.dy - r * 0.12, c.dx - r * 0.12, c.dy - r * 0.45, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _StarPainter old) => old.color != color;
}
