import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../fmt.dart';
import '../prince/card.dart';
import '../prince/theme.dart';
import '../settings.dart';
import '../theme.dart';

/// 设置
///
/// 只放「从哪开始」和「怎么看」两类。导出备份、清空数据仍然留在
/// 「我的信息」—— 那边有头像和资料，是同一个上下文；两部分都摆进这里，
/// 人就会分不清「改显示」和「动数据」哪一下是安全的。
class SettingsPage extends StatelessWidget {
  /// 与 pubspec.yaml 的 version 同步
  static const _version = '0.2.0+2';

  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appSettings,
      builder: (context, _) {
        final s = appSettings;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            const Text('设置', style: T.h2),
            const SizedBox(height: 7),
            const Text(
              '从哪开始，怎么看它',
              style: TextStyle(fontSize: 12, color: P.ink2, letterSpacing: 0.3),
            ),
            const SizedBox(height: 26),
            const PrinceSection('偏好'),
            PrinceCard(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
              child: Column(
                children: [
                  _block(
                    '启动时打开',
                    hint: '下次启动生效',
                    _seg(['种下', '记录', '生长'], s.startTab, (i) {
                      if (s.haptics) HapticFeedback.selectionClick();
                      s.setStartTab(i);
                    }),
                  ),
                  _divider(),
                  _block(
                    '时间格式',
                    _seg(['24 小时', '12 小时'], s.hour12 ? 1 : 0, (i) {
                      final v = i == 1;
                      if (s.haptics) HapticFeedback.selectionClick();
                      s.setHour12(v);
                      // 全局开关立刻生效，不用重启
                      use12Hour = v;
                    }),
                  ),
                  _divider(),
                  _row(
                    '轻触反馈',
                    hint: '勾选和保存时轻震一下',
                    _switch(s.haptics, (v) {
                      s.setHaptics(v);
                      if (v) HapticFeedback.selectionClick();
                    }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            const PrinceSection('关于'),
            PrinceCard(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
              child: Column(
                children: [
                  _row('版本', _value(_version.replaceFirst('+', ' · '))),
                  _divider(),
                  _row('数据', _value('只在这台设备')),
                ],
              ),
            ),
            const SizedBox(height: 30),
            const Center(
              child: Text(
                '写下的东西不上传，也不经过任何服务器',
                style: TextStyle(fontSize: 10.5, color: P.faint, letterSpacing: 0.5),
              ),
            ),
          ],
        );
      },
    );
  }

  /// 竖排一块：标签在上、控件在下。分段按钮需要整行宽度，
  /// 和三选项挤在标签右边会被压成三个小方块。
  Widget _block(String label, Widget control, {String? hint}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 13, color: P.ink2, letterSpacing: 0.4),
              ),
              const Spacer(),
              if (hint != null)
                Text(
                  hint,
                  style: const TextStyle(fontSize: 10.5, color: P.hint, letterSpacing: 0.2),
                ),
            ],
          ),
          const SizedBox(height: 10),
          control,
        ],
      ),
    );
  }

  Widget _row(String label, Widget trailing, {String? hint}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 13.5, color: P.ink, letterSpacing: 0.2),
                ),
                if (hint != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    hint,
                    style: const TextStyle(fontSize: 10.5, color: P.hint, letterSpacing: 0.2),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          trailing,
        ],
      ),
    );
  }

  Widget _value(String v) => Text(
        v,
        style: const TextStyle(fontSize: 12, color: P.hint, letterSpacing: 0.3),
      );

  Widget _divider() => const Divider(height: 1, thickness: 1, color: P.line);

  /// 分段：选中那颗暖棕实心，其余透明。和足迹页顶部的「按月 / 按年」同一套。
  Widget _seg(List<String> labels, int index, ValueChanged<int> onTap) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: P.creamCard,
        borderRadius: princeRadiusPill,
        border: Border.all(color: P.creamLine, width: 1),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onTap(i),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  height: 34,
                  decoration: BoxDecoration(
                    color: i == index ? P.brown : Colors.transparent,
                    borderRadius: princeRadiusPill,
                  ),
                  child: Center(
                    child: Text(
                      labels[i],
                      style: TextStyle(
                        fontSize: 12.5,
                        letterSpacing: 0.4,
                        color: i == index ? Colors.white : P.ink2,
                        fontWeight: i == index ? FontWeight.w500 : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 开关：自己画。Material 的 Switch 是 52×32 的圆角矩形块，
  /// 摆在这张纸上像一枚贴上去的系统控件。
  Widget _switch(bool on, ValueChanged<bool> onChanged) {
    return GestureDetector(
      onTap: () => onChanged(!on),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        width: 44,
        height: 26,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: on ? P.brown : P.track,
          borderRadius: princeRadiusPill,
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          alignment: on ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 20,
            height: 20,
            decoration: const BoxDecoration(color: P.card, shape: BoxShape.circle),
          ),
        ),
      ),
    );
  }
}
