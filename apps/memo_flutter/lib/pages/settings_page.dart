import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../fmt.dart';
import '../prince/paper.dart';
import '../prince/theme.dart';
import '../settings.dart';
import '../theme.dart';

/// 设置
///
/// 只放「从哪开始」和「怎么看」两类。导出备份、清空数据仍然留在
/// 「我的信息」—— 那边有头像和资料，是同一个上下文；两部分都摆进这里，
/// 人就会分不清「改显示」和「动数据」哪一下是安全的。
///
/// 版式是纸面排版：不加白卡外壳，分组靠暖棕眉题 + 1px 细线，
/// 选项用文字页签（暖棕短横线标选中），和记录页、底栏是同一套语法。
class SettingsPage extends StatelessWidget {
  /// 与 pubspec.yaml 的 version 同步
  static const _version = '0.2.2+4';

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
            const PrinceOverline('偏好'),
            _block(
              '启动时打开',
              hint: '下次启动生效',
              PrinceTextTabs(['种下', '记录', '生长'], index: s.startTab, onTap: (i) {
                if (s.haptics) HapticFeedback.selectionClick();
                s.setStartTab(i);
              }),
            ),
            const PrinceHairline(),
            _block(
              '时间格式',
              PrinceTextTabs(['24 小时', '12 小时'], index: s.hour12 ? 1 : 0, onTap: (i) {
                final v = i == 1;
                if (s.haptics) HapticFeedback.selectionClick();
                s.setHour12(v);
                // 全局开关立刻生效，不用重启
                use12Hour = v;
              }),
            ),
            const PrinceHairline(),
            _row(
              '轻触反馈',
              hint: '勾选和保存时轻震一下',
              _switch(s.haptics, (v) {
                s.setHaptics(v);
                if (v) HapticFeedback.selectionClick();
              }),
            ),
            const SizedBox(height: 28),
            const PrinceOverline('关于'),
            _row('版本', _value(_version.replaceFirst('+', ' · '))),
            const PrinceHairline(),
            _row('数据', _value('只在这台设备')),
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

  /// 竖排一块：标签在上、选项在下。页签整行展开，不用挤在标签右边。
  Widget _block(String label, Widget control, {String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(top: 13, bottom: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 13.5, color: P.ink, letterSpacing: 0.2),
              ),
              const Spacer(),
              if (hint != null)
                Text(
                  hint,
                  style: const TextStyle(fontSize: 10.5, color: P.hint, letterSpacing: 0.2),
                ),
            ],
          ),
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

  /// 开关：自己画。比系统 Switch 小一圈、用暖棕色，摆在纸上不抢戏。
  Widget _switch(bool on, ValueChanged<bool> onChanged) {
    return GestureDetector(
      onTap: () => onChanged(!on),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        width: 40,
        height: 22,
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          color: on ? P.brown : P.track,
          borderRadius: princeRadiusPill,
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          alignment: on ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 17,
            height: 17,
            decoration: const BoxDecoration(color: P.card, shape: BoxShape.circle),
          ),
        ),
      ),
    );
  }
}
