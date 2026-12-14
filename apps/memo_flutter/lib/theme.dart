import 'package:material_ui/material_ui.dart';

import 'prince/theme.dart';

/// 白纸 · 小王子
///
/// 色板已迁到 [P]（lib/prince/theme.dart），这里只保留旧名字的映射，
/// 让页面代码不用一次性改完也拿得到新颜色。
///
/// 规则：
/// - 底 #FBFAF6 像一张纸，只在白里留 2% 暖；卡片纯白 + 极淡描边
/// - 墨 #26231E 是暖墨（钢笔墨水落纸），不是冷灰黑
/// - 金 #B89B72 只给进度
/// - 玫瑰 #C0787E 只给里程碑，用淡底而非实心块
/// - 暖棕 #7A6244 是唯一的"选中"色：标签、底栏、功能图标
/// - 雾蓝 #A9BCCB 给标签底和我方气泡，淡紫 #C7BDD4 给阅读标签
class C {
  /// 纸 / 卡
  static const paper = P.paper;
  static const paper2 = P.card;
  static const bg = paper;

  /// 米黄卡
  static const cream = P.cream;

  /// 文字：墨 / 中 / 淡 / 更淡
  static const ink = P.ink;
  static const ink2 = P.ink2;
  static const hint = P.hint;
  static const faint = P.faint;

  /// 分隔（极淡的纸痕）
  static const line = P.line;
  static const line2 = P.line2;

  /// 主行动：暖棕
  static const accent = P.brown;
  static const accentSoft = P.brownSoft;

  /// 金：进度
  static const gold = P.gold;
  static const goldSoft = P.goldSoft;

  /// 玫瑰：里程碑、危险
  static const rose = P.rose;
  static const roseSoft = P.roseSoft;

  /// 雾蓝 / 淡紫
  static const blue = P.blue;
  static const blueSoft = P.blueSoft;
  static const lilac = P.lilac;
  static const lilacSoft = P.lilacSoft;

  /// 进度轨道
  static const trackOff = P.track;
  static const trackOffBorder = P.track;

  /// 危险操作
  static const danger = P.danger;

  /// 旧命名兼容，避免遗漏
  static const pink = accent;
  static const pinkSoft = accentSoft;
  static const pinkInk = accent;
  static const deep = ink;
  static const green = accent;
  static const greenSoft = accentSoft;
  static const greenInk = accent;
  static const amber = gold;
  static const amberSoft = goldSoft;
  static const amberInk = gold;
}

/// 字号阶梯：全项目只用这五档
class T {
  /// 页标题（大号日期 / 页名）
  static const h1 = TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w300,
    letterSpacing: -1,
    height: 1.1,
    color: C.ink,
  );

  /// 次页标题
  static const h2 = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.5,
    color: C.ink,
  );

  /// 小节标题（卡片里的"本月生长"这类）
  static const section = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.2,
    color: C.ink2,
  );

  /// 正文
  static const body = TextStyle(fontSize: 15, height: 1.75, color: C.ink);

  /// 辅助
  static const aux = TextStyle(fontSize: 13, height: 1.6, color: C.ink2);

  /// 旁注
  static const note = TextStyle(fontSize: 11, letterSpacing: 0.4, color: C.hint);

  /// 大数字（米黄卡里的 08 / 12）
  static const number = TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w600,
    height: 1,
    letterSpacing: -0.5,
    color: C.ink,
  );
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: C.ink,
    brightness: Brightness.light,
  ).copyWith(
    primary: C.accent,
    onPrimary: Colors.white,
    secondary: C.ink,
    onSecondary: Colors.white,
    surface: C.paper2,
    onSurface: C.ink,
    outline: C.line2,
    error: C.danger,
    onError: Colors.white,
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: scheme,
    scaffoldBackgroundColor: C.paper,
    canvasColor: C.paper,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: C.ink, displayColor: C.ink),
    dialogTheme: const DialogThemeData(
      backgroundColor: C.paper2,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: princeRadius),
      titleTextStyle: TextStyle(fontSize: 16, color: C.ink, fontWeight: FontWeight.w600),
      contentTextStyle: TextStyle(fontSize: 13.5, color: C.ink2, height: 1.6),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: C.paper2,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: C.ink,
      contentTextStyle: const TextStyle(fontSize: 13, color: Colors.white),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: princeRadiusSm),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: C.ink,
        textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: C.ink,
      selectionColor: C.ink.withValues(alpha: 0.12),
      selectionHandleColor: C.ink,
    ),
    dividerTheme: const DividerThemeData(color: C.line, thickness: 1, space: 1),
  );
}

/// 统一圆角
const handRadius = princeRadius;
const cardRadius = princeRadiusSm;
const pillRadius = princeRadiusPill;

/// 白卡：纯白 + 一圈极淡描边，浮在纸面上
BoxDecoration handCard({Color? color}) => BoxDecoration(
      color: color ?? C.paper2,
      borderRadius: handRadius,
      border: Border.all(color: C.line, width: 1),
    );

/// 列表项卡
BoxDecoration plainCard({Color? color}) => BoxDecoration(
      color: color ?? C.paper2,
      borderRadius: cardRadius,
      border: Border.all(color: C.line, width: 1),
    );

/// 深墨药丸（主行动按钮）
BoxDecoration inkBlock() => const BoxDecoration(
      color: C.ink,
      borderRadius: pillRadius,
    );
