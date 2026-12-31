import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'export_all.dart';
import 'fmt.dart';
import 'pages/ai_page.dart';
import 'pages/heat_page.dart';
import 'pages/journal_page.dart';
import 'pages/me_page.dart';
import 'pages/settings_page.dart';
import 'pages/skills_page.dart';
import 'pages/todo_page.dart';
import 'prince/art.dart';
import 'prince/drawer.dart';
import 'prince/icon.dart';
import 'prince/nav.dart';
import 'prince/theme.dart';
import 'settings.dart';
import 'store.dart';
import 'theme.dart';
import 'update_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = Store();
  // 偏好和用户数据分开加载：偏好坏了不影响记录，记录坏了也不清偏好
  await Future.wait([store.load(), appSettings.load()]);
  use12Hour = appSettings.hour12;
  runApp(MemoApp(store: store));
}

class MemoApp extends StatelessWidget {
  final Store store;
  const MemoApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trace',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        // 少了这句，zh_CN 下任何 Cupertino 组件都会报 locale 不被支持
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Home(store: store),
    );
  }
}

/// 三个 tab 对应三个时间方向：
/// 备忘录（过去答应过自己的事）→ 记录（此刻的想法）→ 生长（未来想长成的样子）。
/// 「聊聊」和「我的信息」不占底栏，收进左上角 TRACE 打开的侧栏里 ——
/// 底栏只放每天都在用的东西。
class Home extends StatefulWidget {
  final Store store;
  const Home({super.key, required this.store});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  /// 默认停在「记录」：打开就想写点什么，而不是先看清单。
  /// 设置里可以改成种下或生长。
  int _index = appSettings.startTab;

  final _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      UpdateService.checkAndNotify(context, quiet: true);
    });
  }

  void _openDrawer() => _scaffoldKey.currentState?.openDrawer();

  void _push(String title, Widget child) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => _SubPage(title: title, child: child)),
    );
  }

  Future<void> _exportBackup() => exportAllContent(context, widget.store);

  Future<void> _openBlog() async {
    final uri = Uri.parse('https://sutdown.github.io/');
    try {
      final launched = await launchUrl(
        uri,
        mode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.inAppBrowserView,
        webOnlyWindowName: kIsWeb ? '_self' : null,
      );
      if (launched) return;
    } catch (_) {
      // 启动浏览器失败时在 Trace 中提示，保留当前页面。
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('暂时打不开 Sutdown 博客，请稍后再试')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: P.paper,
      drawer: TraceDrawer(
        store: widget.store,
        onOpenChat: () => _push('聊聊', AiPage(store: widget.store)),
        onOpenBlog: _openBlog,
        onOpenMe: () => _push('我的信息', MePage(store: widget.store)),
        onOpenStats: () => _push('足迹', HeatPage(store: widget.store)),
        onOpenSettings: () => _push('设置', SettingsPage(store: widget.store)),
        onCheckUpdate: () => UpdateService.checkAndNotify(context, force: true),
        onExport: _exportBackup,
      ),
      body: Column(
        children: [
          _Header(onTap: _openDrawer),
          Expanded(
            child: IndexedStack(
              index: _index,
              children: [
                TodoPage(store: widget.store),
                JournalPage(
                  store: widget.store,
                  // 记录页只摊开近一个月；更早的日记去「足迹」里按月翻
                  onOpenStats: () => _push('足迹', HeatPage(store: widget.store)),
                ),
                SkillsPage(store: widget.store),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: PrinceNavBar(
        tabs: PrinceNavBar.defaultTabs,
        index: _index,
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}

/// 从侧栏推进来的子页（聊聊 / 我的信息）
///
/// 这两页本身都是无壳的内容组件，这里补一层浅色顶栏和返回键，
/// 返回键用同一套线性图标，不让它突然变成系统 Cupertino 箭头。
class _SubPage extends StatelessWidget {
  final String title;
  final Widget child;

  const _SubPage({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Scaffold(
      backgroundColor: P.paper,
      body: Column(
        children: [
          Container(
            color: P.paper,
            padding: EdgeInsets.fromLTRB(6, top + 6, 16, 6),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.of(context).maybePop(),
                  behavior: HitTestBehavior.opaque,
                  child: const Padding(
                    padding: EdgeInsets.all(10),
                    child: PrinceIcon(PrinceGlyph.back, size: 19, color: P.ink2, stroke: 1.5),
                  ),
                ),
                const SizedBox(width: 2),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    color: P.ink2,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// 左上角品牌锚点，同时是侧栏开关
class _Header extends StatelessWidget {
  final VoidCallback onTap;
  const _Header({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      color: P.paper,
      padding: EdgeInsets.fromLTRB(16, top + 10, 20, 4),
      alignment: Alignment.centerLeft,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.only(right: 24, top: 2, bottom: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const PrinceIcon(PrinceGlyph.menu, size: 20, color: P.ink2, stroke: 1.4),
              const SizedBox(width: 10),
              const Text(
                'TRACE',
                style: TextStyle(
                  fontSize: 12.5,
                  color: P.ink2,
                  letterSpacing: 3.4,
                  fontWeight: FontWeight.w500,
                  height: 1,
                ),
              ),
              const SizedBox(width: 5),
              // 词标右上角落一颗小星，像印在扉页上的那一点金
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: PrinceStar(size: 5, color: Color(0xFFE2C48D)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
