import 'package:material_ui/material_ui.dart';

import 'art.dart';
import 'card.dart';
import 'theme.dart';

/// 空状态
///
/// 参考图右下角那屏：一张插画、一句标题、一句更淡的说明、一颗深墨药丸。
/// 插画永远比文案大，因为空状态要传达的是"这里还空着"，不是"你操作错了"。
class PrinceEmpty extends StatelessWidget {
  final String? art;
  final String title;
  final String subtitle;
  final String? action;
  final VoidCallback? onAction;
  final double artHeight;

  const PrinceEmpty({
    super.key,
    this.art,
    required this.title,
    this.subtitle = '',
    this.action,
    this.onAction,
    this.artHeight = 150,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
      child: Column(
        children: [
          if (art != null)
            PrinceArt(art!, height: artHeight)
          else
            SizedBox(
              width: artHeight * 0.7,
              height: artHeight * 0.7,
            ),
          const SizedBox(height: 22),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
              color: P.ink,
            ),
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, height: 1.7, color: P.ink2),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: 22),
            SizedBox(
              width: 168,
              child: PrinceButton(action!, onPressed: onAction),
            ),
          ],
        ],
      ),
    );
  }
}
