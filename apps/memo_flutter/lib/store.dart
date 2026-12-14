import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

class Store extends ChangeNotifier {
  static const _key = 'shouji.v1';

  List<Entry> entries = [];
  List<Skill> skills = [];
  List<Todo> todos = [];
  List<String> tags = ['日常', '学习', '想法'];
  Profile profile = Profile(name: '', motto: '', site: '', city: '', field: '');

  Future<void> load() async {
    final sp = await SharedPreferences.getInstance();
    // getString 的类型转换在 try 外面就会抛（存的不是字符串时），
    // 那种值可能是别的版本或手工改出来的，不能让它把启动拖垮。
    String? raw;
    try {
      raw = sp.getString(_key);
    } catch (_) {
      raw = null;
    }
    if (raw == null) {
      _seed();
      await save();
      notifyListeners();
      return;
    }
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      entries = (m['entries'] as List).map((e) => Entry.fromJson(e as Map<String, dynamic>)).toList();
      skills = (m['skills'] as List).map((e) => Skill.fromJson(e as Map<String, dynamic>)).toList();
      profile = Profile.fromJson(m['profile'] as Map<String, dynamic>);
      // 旧版本没有 todos 字段，缺了就保持空列表，不当作损坏数据重置
      final td = m['todos'];
      if (td is List) {
        todos = td.map((e) => Todo.fromJson(e as Map<String, dynamic>)).toList();
      }
      final t = (m['tags'] as List?)?.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
      if (t != null && t.isNotEmpty) tags = t;
    } catch (_) {
      _seed();
    }
    notifyListeners();
  }

  void _seed() {
    final now = DateTime.now();
    DateTime back(int days, int hour) {
      final d = now.subtract(Duration(days: days));
      return DateTime(d.year, d.month, d.day, hour, 20);
    }

    tags = ['日常', '学习', '想法'];
    entries = [
      Entry(id: 'e1', ts: back(0, 8), text: '早起跑了三公里，脑子比昨天清醒不少。', tag: '日常'),
      Entry(id: 'e2', ts: back(0, 11), text: '读完 LevelDB 的 SSTable 压缩逻辑，补了一段笔记。', tag: '学习'),
      Entry(id: 'e3', ts: back(0, 21), text: '能力页想按节点记录日期，这样翻回去能看见节奏。', tag: '想法'),
      Entry(id: 'e4', ts: back(1, 22), text: '把博客的图片灯箱调完了，点开不再跳页。', tag: '日常'),
      Entry(id: 'e5', ts: back(4, 20), text: 'C++ 手写 vector 的扩容策略，两次拷贝终于调对。', tag: '学习'),
      Entry(id: 'e6', ts: back(9, 23), text: '周记拖到周日晚上才写，下次得改。', tag: '想法'),
      Entry(id: 'e7', ts: back(21, 19), text: '这个月效率明显比上个月好，早上那两小时最值钱。', tag: '日常'),
      Entry(id: 'e8', ts: back(52, 21), text: '开始整理这一年的学习笔记，发现缺的东西比想象多。', tag: '想法'),
    ];

    skills = [
      Skill(id: 's1', name: 'AI 工程', percent: 72, note: '跑通 RAG 检索链路', nodes: [
        Node(id: 's1n1', date: back(46, 20), level: 1, note: '装好本地推理环境'),
        Node(id: 's1n2', date: back(30, 20), level: 1, note: '写完第一个 embedding 管道'),
        Node(id: 's1n3', date: back(18, 20), level: 2, note: '首次跑通完整 RAG 检索'),
        Node(id: 's1n4', date: back(6, 20), level: 1, note: '补上分块策略对比'),
      ]),
      Skill(id: 's2', name: '专注力', percent: 58, note: '单次 90 分钟无打断', nodes: [
        Node(id: 's2n1', date: back(35, 20), level: 1, note: '试番茄钟，效果一般'),
        Node(id: 's2n2', date: back(20, 20), level: 2, note: '连续一周早上不碰手机'),
        Node(id: 's2n3', date: back(3, 20), level: 1, note: '单次 90 分钟'),
      ]),
      Skill(id: 's3', name: 'C++ 基础', percent: 45, note: '手写一个简化 vector', nodes: [
        Node(id: 's3n1', date: back(28, 20), level: 1, note: '看完移动语义'),
        Node(id: 's3n2', date: back(8, 20), level: 1, note: '手写 vector 扩容'),
      ]),
      Skill(id: 's4', name: '设计审美', percent: 65, note: '博客换成黑白极简', nodes: [
        Node(id: 's4n1', date: back(40, 20), level: 2, note: '定下整套设计 token'),
        Node(id: 's4n2', date: back(12, 20), level: 1, note: '博客改造完成'),
      ]),
    ];

    todos = [
      Todo(id: 't1', text: '把周记里 LevelDB 那一节补完', createdAt: back(0, 9)),
      Todo(id: 't2', text: '博客换掉那张发灰的头图', createdAt: back(1, 21)),
      Todo(id: 't3', text: '整理 C++ vector 的手写笔记', createdAt: back(3, 20)),
      Todo(
        id: 't4',
        text: '把上个月的读书笔记归档',
        done: true,
        createdAt: back(5, 19),
        doneAt: back(2, 22),
      ),
    ];

    profile = Profile(name: '江舟', motto: '慢慢来，比较快。', site: 'https://shutdown.github.io', city: '北京', field: 'CS · AI');
  }

  Future<void> save() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(
      _key,
      jsonEncode({
        'entries': entries.map((e) => e.toJson()).toList(),
        'skills': skills.map((e) => e.toJson()).toList(),
        'todos': todos.map((e) => e.toJson()).toList(),
        'tags': tags,
        'profile': profile.toJson(),
      }),
    );
  }

  void _commit() {
    notifyListeners();
    save();
  }

  // ---------- 待办（备忘录） ----------

  void addTodo(String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    todos.insert(0, Todo(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      text: t,
      createdAt: DateTime.now(),
    ));
    _commit();
  }

  /// 勾选 / 取消勾选。完成时才写 doneAt，取消时清掉 ——
  /// 留一个过期的时间戳会让「今天完成了多少」统计失真
  void toggleTodo(String id) {
    final i = todos.indexWhere((e) => e.id == id);
    if (i < 0) return;
    final t = todos[i];
    t.done = !t.done;
    t.doneAt = t.done ? DateTime.now() : null;
    _commit();
  }

  void updateTodo(String id, String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    final i = todos.indexWhere((e) => e.id == id);
    if (i < 0) return;
    todos[i].text = t;
    _commit();
  }

  void removeTodo(String id) {
    todos.removeWhere((e) => e.id == id);
    _commit();
  }

  void clearDoneTodos() {
    todos.removeWhere((e) => e.done);
    _commit();
  }

  // ---------- 统计 ----------

  /// 全部记录按天聚合（key = 当天零点）。热力图 / 统计页共用这一份口径。
  Map<DateTime, int> get dayCounts {
    final out = <DateTime, int>{};
    for (final e in entries) {
      final d = DateTime(e.ts.year, e.ts.month, e.ts.day);
      out[d] = (out[d] ?? 0) + 1;
    }
    return out;
  }

  /// 某天写了几条
  int countOn(DateTime day) => dayCounts[DateTime(day.year, day.month, day.day)] ?? 0;

  /// 某年 1..12 月每月的条数（下标 0 占位，和月份对齐）
  List<int> yearMonthCounts(int year) {
    final out = List<int>.filled(13, 0);
    for (final e in entries) {
      if (e.ts.year == year) out[e.ts.month]++;
    }
    return out;
  }

  /// 某年有记录的天数
  int activeDaysInYear(int year) =>
      dayCounts.keys.where((d) => d.year == year).length;

  /// 某年最长的连续记录天数
  int longestStreak(int year) {
    // 用 UTC 天序号做差，免得跨时区 / 夏令时把 +1 天算歪
    final days = dayCounts.keys
        .where((d) => d.year == year)
        .map((d) => DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000)
        .toList()
      ..sort();
    var best = 0;
    var run = 0;
    for (var i = 0; i < days.length; i++) {
      run = (i > 0 && days[i] == days[i - 1] + 1) ? run + 1 : 1;
      if (run > best) best = run;
    }
    return best;
  }

  /// 最近一次有记录的日期（没有记录返回 null）
  DateTime? get firstEntryDay {
    if (entries.isEmpty) return null;
    var min = entries.first.ts;
    for (final e in entries) {
      if (e.ts.isBefore(min)) min = e.ts;
    }
    return DateTime(min.year, min.month, min.day);
  }

  // ---------- 日记 ----------

  void addEntry(String text, String tag) {
    entries.add(Entry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      ts: DateTime.now(),
      text: text,
      tag: tag,
    ));
    _commit();
  }

  void removeEntry(String id) {
    entries.removeWhere((e) => e.id == id);
    _commit();
  }

  /// 改一条记录的内容和分类；时间戳和 id 不动
  void updateEntry(String id, {String? text, String? tag}) {
    final i = entries.indexWhere((e) => e.id == id);
    if (i < 0) return;
    final e = entries[i];
    entries[i] = Entry(
      id: e.id,
      ts: e.ts,
      text: text ?? e.text,
      tag: tag ?? e.tag,
    );
    _commit();
  }

  // ---------- 标签 ----------

  void addTag(String name) {
    final t = name.trim();
    if (t.isEmpty || tags.contains(t)) return;
    tags.add(t);
    _commit();
  }

  void renameTag(String from, String to) {
    final t = to.trim();
    if (t.isEmpty || t == from || tags.contains(t)) return;
    final i = tags.indexOf(from);
    if (i < 0) return;
    tags[i] = t;
    for (final e in entries) {
      if (e.tag == from) {
        entries[entries.indexOf(e)] = Entry(id: e.id, ts: e.ts, text: e.text, tag: t);
      }
    }
    _commit();
  }

  /// 至少保留一个标签
  void removeTag(String name) {
    if (tags.length <= 1) return;
    tags.remove(name);
    _commit();
  }

  // ---------- 能力 ----------

  void addSkill(String name, int percent) {
    skills.add(Skill(
      id: 's${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      percent: percent.clamp(0, 100),
      nodes: [],
      note: '',
    ));
    _commit();
  }

  void setPercent(String id, int v) {
    final s = skills.firstWhere((e) => e.id == id);
    s.percent = v.clamp(0, 100);
    _commit();
  }

  void setNote(String id, String note) {
    final s = skills.firstWhere((e) => e.id == id);
    s.note = note;
    _commit();
  }

  void removeSkill(String id) {
    skills.removeWhere((e) => e.id == id);
    _commit();
  }

  void addNode(String skillId, {required int level, required DateTime date, String note = ''}) {
    final s = skills.firstWhere((e) => e.id == skillId);
    s.nodes.add(Node(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      date: date,
      level: level,
      note: note,
    ));
    // 时间线按日期升序，最新的在最后
    s.nodes.sort((a, b) => a.date.compareTo(b.date));
    _commit();
  }

  void updateNode(String skillId, String nodeId, {int? level, DateTime? date, String? note}) {
    final s = skills.firstWhere((e) => e.id == skillId);
    final i = s.nodes.indexWhere((n) => n.id == nodeId);
    if (i < 0) return;
    final n = s.nodes[i];
    if (level != null) n.level = level;
    if (date != null) n.date = date;
    if (note != null) n.note = note;
    s.nodes.sort((a, b) => a.date.compareTo(b.date));
    _commit();
  }

  void removeNode(String skillId, String nodeId) {
    final s = skills.firstWhere((e) => e.id == skillId);
    s.nodes.removeWhere((n) => n.id == nodeId);
    _commit();
  }

  // ---------- 个人资料 ----------

  void updateProfile(Profile p) {
    profile = p;
    _commit();
  }

  void setAvatar(String base64) {
    profile.avatar = base64;
    _commit();
  }

  void resetAll() {
    _seed();
    _commit();
  }

  String exportJson() => const JsonEncoder.withIndent('  ').convert({
        'entries': entries.map((e) => e.toJson()).toList(),
        'skills': skills.map((e) => e.toJson()).toList(),
        'todos': todos.map((e) => e.toJson()).toList(),
        'tags': tags,
        'profile': profile.toJson(),
      });

  /// 导出全部日记为 Markdown：按天倒序，天内按时间倒序
  String exportMarkdown() {
    final all = [...entries]..sort((a, b) => b.ts.compareTo(a.ts));
    final b = StringBuffer();
    final now = DateTime.now();
    b.writeln('# Trace · 全部日记');
    b.writeln();
    b.writeln('导出时间：${fmtStamp(now)}　·　共 ${all.length} 条');
    b.writeln();

    String lastDay = '';
    for (final e in all) {
      final day = '${e.ts.year} 年 ${e.ts.month} 月 ${e.ts.day} 日';
      if (day != lastDay) {
        b.writeln('## $day');
        b.writeln();
        lastDay = day;
      }
      final hm =
          '${e.ts.hour.toString().padLeft(2, '0')}:${e.ts.minute.toString().padLeft(2, '0')}';
      final body = e.text.replaceAll('\n', '\n  ');
      b.writeln('- **$hm** `${e.tag}`');
      b.writeln('  $body');
      b.writeln();
    }
    return b.toString();
  }
}

String fmtStamp(DateTime t) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}';
}
