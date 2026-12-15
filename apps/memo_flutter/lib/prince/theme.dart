import 'package:material_ui/material_ui.dart';

/// 小王子 · 绘本印刷
///
/// 标准来自两处：1943 年原版的水彩纸，和一张移动端绘本风参考图。
///
/// 三条硬规则：
/// 1. 页底 [paper] 一个像素都不动，永远是 #FBFAF6；
/// 2. 卡片是纯白 + 一圈极淡描边（[cardLine]），靠"纸上的白卡"分层，
///    不靠阴影 —— 阴影会让它变成 iOS 大平层，不是绘本；
/// 3. 强调色只有四个：暖棕（选中）、金（进度）、玫瑰（里程碑）、雾蓝（标签底）。
///    装饰性的小王子元素只出现在插画里，UI 里不摆吉祥物。
class P {
  // ── 纸与卡 ──────────────────────────────────────────
  /// 页底：一张纸，只在白里留 2% 暖
  static const paper = Color(0xFFFBFAF6);

  /// 卡片：纯白，浮在纸面上
  static const card = Color(0xFFFFFFFF);

  /// 米黄卡：生长页的月进度卡，暖但不刺眼（参考图原色 #FFF0DB 在纸底上发粉，压暗了）
  static const cream = Color(0xFFFDF6E8);

  /// 米黄列表卡：水彩参考图里那种"暖纸片"，比纯白更贴纸面
  static const creamCard = Color(0xFFFEFAF2);
  static const creamLine = Color(0xFFF1E8D8);

  /// 卡片描边：极淡的一圈，绘本印刷的框
  static const cardLine = Color(0xFFF0EDE5);

  // ── 墨 ──────────────────────────────────────────────
  /// 标题、正文：暖墨，不是冷灰黑
  static const ink = Color(0xFF26231E);

  /// 次文字：比之前淡一档，像参考图里的副标题
  static const ink2 = Color(0xFF948E84);

  /// 旁注
  static const hint = Color(0xFFB3ACA1);

  /// 装饰线、未选中图标
  static const faint = Color(0xFFCDC7BD);

  // ── 强调 ────────────────────────────────────────────
  /// 暖棕：选中标签、底栏选中、功能图标
  static const brown = Color(0xFF7A6244);
  static const brownSoft = Color(0xFFEFE9DF);

  /// 金：进度条（8px 圆头）
  static const gold = Color(0xFFB89B72);
  static const goldSoft = Color(0xFFF6EFE2);

  /// 玫瑰：里程碑，淡底而不是实心块
  static const rose = Color(0xFFC0787E);
  static const roseSoft = Color(0xFFF8EBEB);

  /// 雾蓝：标签底、我方气泡
  static const blue = Color(0xFFA9BCCB);
  static const blueSoft = Color(0xFFEDF2F6);

  /// 淡紫：阅读标签、快捷提示
  static const lilac = Color(0xFFC7BDD4);
  static const lilacSoft = Color(0xFFF3F0F7);

  // ── 分隔 ────────────────────────────────────────────
  static const line = cardLine;
  static const line2 = Color(0xFFE4DFD4);

  /// 进度轨道
  static const track = Color(0xFFEFEDE6);

  /// 危险操作
  static const danger = rose;
}

/// 纸面风格：所有块面一律直角，不再用圆角框。
/// 名字沿用旧称，页面代码引用这些常量即可一起收成直角。
const princeRadius = BorderRadius.zero;
const princeRadiusSm = BorderRadius.zero;
const princeRadiusPill = BorderRadius.zero;

/// 底部弹层：像一张纸从底边抽上来，顶角不卷
const sheetShape = RoundedRectangleBorder();
