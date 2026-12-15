import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:memo/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final t = DateTime(2026, 12, 15, 9).millisecondsSinceEpoch;

  test('旧版示例数据迁移：只删示例条目，保留用户内容，示例资料清空', () async {
    final legacy = {
      'entries': [
        {'id': 'e1', 'ts': t, 'text': '旧示例记录', 'tag': '日常'},
        {'id': 'u1', 'ts': t, 'text': '我自己写的一条', 'tag': '日常'},
      ],
      'skills': [
        {
          'id': 's1',
          'name': 'AI 工程',
          'percent': 72,
          'note': '旧示例',
          'nodes': [],
        },
      ],
      'todos': [
        {'id': 't1', 'text': '旧示例待办', 'createdAt': t, 'done': false},
      ],
      'tags': ['日常', '学习', '想法'],
      'profile': {
        'name': '江舟',
        'motto': '慢慢来，比较快。',
        'site': 'https://shutdown.github.io',
        'city': '北京',
        'field': 'CS · AI',
        'avatar': '',
      },
    };
    SharedPreferences.setMockInitialValues({'shouji.v1': jsonEncode(legacy)});
    final s = Store();
    await s.load();

    expect(s.entries.map((e) => e.id).toList(), ['u1']);
    // 清空的页面补 1 条新引导
    expect(s.skills.length, 1);
    expect(s.skills.single.id, 'guide-skill');
    expect(s.todos.length, 1);
    expect(s.todos.single.id, 'guide-todo');
    // 示例资料清空
    expect(s.profile.name, isEmpty);
    expect(s.profile.city, isEmpty);
  });

  test('用户改过的资料在迁移时保留', () async {
    final legacy = {
      'entries': [],
      'skills': [],
      'todos': [],
      'tags': ['日常'],
      'profile': {
        'name': '阿翔',
        'motto': '慢慢来，比较快。',
        'site': 'https://example.com',
        'city': '上海',
        'field': 'CS · AI',
        'avatar': '',
      },
    };
    SharedPreferences.setMockInitialValues({'shouji.v1': jsonEncode(legacy)});
    final s = Store();
    await s.load();
    expect(s.profile.name, '阿翔');
  });

  test('新安装每页只有 1 条引导示例', () async {
    SharedPreferences.setMockInitialValues({});
    final s = Store();
    await s.load();
    expect(s.entries.length, 1);
    expect(s.entries.single.id, 'guide-entry');
    expect(s.skills.length, 1);
    expect(s.todos.length, 1);
    expect(s.profile.name, isEmpty);
  });
}
