import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../fmt.dart';
import '../prince/art.dart';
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
  static const _version = '1.0.0+6';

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
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('设置', style: T.h2),
                      SizedBox(height: 7),
                      Text(
                        '先翻哪一页，时间怎么写',
                        style: TextStyle(fontSize: 12, color: P.ink2, letterSpacing: 0.3),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // 合上的小蓝书：这一页管的是这本小书怎么用
                const PrinceArt(PrinceArt.bookClosed, height: 46),
              ],
            ),
            const SizedBox(height: 22),
            const PrinceOverline('小习惯'),
            _block(
              '启动时打开',
              hint: '下次打开时换过来',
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
              hint: '打勾和保存的时候，指尖轻轻震一下',
              _switch(s.haptics, (v) {
                s.setHaptics(v);
                if (v) HapticFeedback.selectionClick();
              }),
            ),
            const SizedBox(height: 28),
            const PrinceOverline('关于这本小书'),
            _row('版本', _value(_version.replaceFirst('+', ' · '))),
            const PrinceHairline(),
            _row('数据', _value('只住在这一台手机里')),
            const SizedBox(height: 30),
            // 页脚一条飘着的围巾，和那句「不经过任何服务器」一起落在纸的末尾
            const Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  PrinceArt(PrinceArt.scarf, height: 36),
                  // 围巾被风吹起，旁边带上两颗小星
                  Positioned(
                    top: -2,
                    left: -16,
                    child: PrinceStar(size: 6, color: Color(0xFFEBCB93)),
                  ),
                  Positioned(
                    bottom: 2,
                    right: -14,
                    child: PrinceStar(size: 5, color: Color(0xFFE3B7B4)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Center(
              child: Text(
                '写下的每一句都留在本机，不上传，也不路过谁',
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

  /// 开关：自己画。直角轨道 + 方形滑钮，和纸面页签同一套直角语言，
  /// 不用圆角胶囊，也不跟系统 Switch 抢戏。
  Widget _switch(bool on, ValueChanged<bool> onChanged) {
    return GestureDetector(
      onTap: () => onChanged(!on),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        width: 38,
        height: 20,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: on ? P.brown : P.track,
          border: Border.all(color: on ? P.brown : P.line2, width: 1),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          alignment: on ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: P.card,
              border: Border.all(color: on ? P.brown : P.line2, width: 1),
            ),
          ),
        ),
      ),
    );
  }
}
