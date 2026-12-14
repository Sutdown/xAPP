import 'package:flutter_test/flutter_test.dart';
import 'package:memo/main.dart';
import 'package:memo/pages/journal_page.dart';
import 'package:memo/pages/skills_page.dart';
import 'package:memo/store.dart';
import 'package:material_ui/material_ui.dart';

/// 空数据是真实存在的状态（新装、清空后），页面都得能画出来、不抛异常。
void main() {
  testWidgets('空 Store：整个 App 外壳能起来', (tester) async {
    final store = Store()
      ..entries.clear()
      ..skills.clear();
    await tester.pumpWidget(MemoApp(store: store));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('空 Store：记录页给出空状态', (tester) async {
    final store = Store()
      ..entries.clear()
      ..skills.clear();
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: JournalPage(store: store))));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.text('还没有记录'), findsOneWidget);
    expect(find.text('写下此刻'), findsOneWidget);
  });

  testWidgets('空 Store：生长页仍能出米黄卡和新增按钮', (tester) async {
    final store = Store()
      ..entries.clear()
      ..skills.clear();
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SkillsPage(store: store))));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.text('新增一项'), findsOneWidget);
  });
}
