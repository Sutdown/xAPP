import 'package:flutter_test/flutter_test.dart';
import 'package:memo/models.dart';
import 'package:memo/store.dart';

void main() {
  test('导出全部内容：一份 Markdown 里包含我 / 种下 / 记录 / 生长', () {
    final s = Store()
      ..profile = Profile(
        name: '阿翔',
        motto: '慢慢来，比较快。',
        site: '',
        city: '上海',
        field: 'CS · AI',
      )
      ..todos = [
        Todo(id: 't1', text: '给薄荷浇水', createdAt: DateTime(2026, 12, 16, 9)),
        Todo(
          id: 't2',
          text: '回邮件',
          createdAt: DateTime(2026, 12, 15, 9),
          done: true,
          doneAt: DateTime(2026, 12, 15, 10, 15),
        ),
      ]
      ..skills = [
        Skill(
          id: 's1',
          name: '写作',
          percent: 100,
          note: '写完了第一篇',
          nodes: [
            Node(id: 'n1', date: DateTime(2026, 12, 10), level: 2, note: '第一篇'),
          ],
        ),
      ]
      ..entries = [
        Entry(
          id: 'e1',
          ts: DateTime(2026, 12, 16, 21, 10),
          text: '今天把想做的事写下来了。',
          tag: '想法',
        ),
      ];

    final md = s.exportMarkdown();
    expect(md, contains('# Trace · 我的小本子'));
    expect(md, contains('## 我'));
    expect(md, contains('阿翔'));
    expect(md, contains('## 种下'));
    expect(md, contains('- [ ] 给薄荷浇水'));
    expect(md, contains('- [x] 回邮件'));
    expect(md, contains('收了 2026-12-15 10:15'));
    expect(md, contains('## 记录'));
    expect(md, contains('今天把想做的事写下来了。'));
    expect(md, contains('## 生长'));
    expect(md, contains('写作 · 100%'));
    expect(md, contains('里程碑'));
    expect(md, contains('第一篇'));
  });

  test('空内容导出仍然结构完整', () {
    final md = Store().exportMarkdown();
    expect(md, contains('## 种下'));
    expect(md, contains('（还没有种下什么）'));
    expect(md, contains('## 记录'));
    expect(md, contains('（还没有写下什么）'));
    expect(md, contains('## 生长'));
    expect(md, contains('（还没有开始养什么）'));
  });
}
