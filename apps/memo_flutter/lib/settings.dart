import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 应用偏好（怎么显示、从哪开始）
///
/// 单独占一个 key，**绝不写进 `shouji.v1`**：那条存的是用户写下的东西，
/// 这里是「怎么看它」。两者混在一起，以后改设置就可能碰坏记录，
/// 而且导出备份时会连偏好一起带走，换设备反而互相覆盖。
class AppSettings extends ChangeNotifier {
  static const _key = 'trace.settings.v1';

  /// 启动时停在哪个 tab：0 种下 / 1 记录 / 2 生长
  int startTab = 1;

  /// 12 小时制。默认 24 小时 —— 记录时间戳精确到分钟，24 小时制更短
  bool hour12 = false;

  /// 勾选 / 保存时的轻触反馈
  bool haptics = true;

  Future<void> load() async {
    final sp = await SharedPreferences.getInstance();
    String? raw;
    // 存进去的不是字符串（旧版本 / 手改）时 getString 会抛，别让它拖垮启动
    try {
      raw = sp.getString(_key);
    } catch (_) {
      raw = null;
    }
    if (raw == null) return;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      startTab = ((m['startTab'] as num?)?.toInt() ?? 1).clamp(0, 2);
      hour12 = m['hour12'] as bool? ?? false;
      haptics = m['haptics'] as bool? ?? true;
    } catch (_) {
      // 偏好坏了就回默认值 —— 它不承载用户内容，没有补救的必要
    }
  }

  Future<void> save() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(
      _key,
      jsonEncode({'startTab': startTab, 'hour12': hour12, 'haptics': haptics}),
    );
  }

  void setStartTab(int v) {
    if (startTab == v) return;
    startTab = v;
    notifyListeners();
    save();
  }

  void setHour12(bool v) {
    if (hour12 == v) return;
    hour12 = v;
    notifyListeners();
    save();
  }

  void setHaptics(bool v) {
    if (haptics == v) return;
    haptics = v;
    notifyListeners();
    save();
  }
}

/// 全局实例
///
/// 设置会被很多「顺手」的地方读取（时间格式、勾选反馈），
/// 一路传参会把整棵 UI 树绑死在 main 上，而它只读不写、风险很低。
AppSettings appSettings = AppSettings();
