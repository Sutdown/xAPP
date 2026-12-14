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

  /// 三张正式插画
  static const hero = 'assets/prince/hero.png';
  static const rose = 'assets/prince/rose.png';
  static const planet = 'assets/prince/planet.png';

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

  const PrincePageHead({
    super.key,
    required this.asset,
    this.height = 176,
    this.footer,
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
