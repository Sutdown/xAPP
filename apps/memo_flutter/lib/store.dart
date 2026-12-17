import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

class Store extends ChangeNotifier {
  static const _key = 'shouji.v1';

  /// 数据格式版本。2 = 示例数据缩到每页 1 条引导；
  /// 旧版本（没有 schema）的设备升级时会清掉 e1–e8 / s1–s4 / t1–t4 这批示例。
  static const _schema = 2;

  static const _legacyEntryIds = {'e1', 'e2', 'e3', 'e4', 'e5', 'e6', 'e7', 'e8'};
  static const _legacySkillIds = {'s1', 's2', 's3', 's4'};
  static const _legacyTodoIds = {'t1', 't2', 't3', 't4'};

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
      _seedGuide();
      await save();
      notifyListeners();
      return;
    }
    var dirty = false;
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
      if ((m['schema'] as num?)?.toInt() != _schema) {
        _stripLegacy();
        dirty = true;
      }
    } catch (_) {
      _seedGuide();
      dirty = true;
    }
    if (dirty) await save();
    notifyListeners();
  }

  /// 新安装 / 清空后，每页只留 1 条引导示例：
  /// 记录 1 条、待办 1 条、能力 1 项带 1 个节点，内容本身就是操作说明。
  void _seedGuide() {
    tags = ['日常', '学习', '想法'];
    entries = [_guideEntry()];
    skills = [_guideSkill()];
    todos = [_guideTodo()];
    profile = Profile(name: '', motto: '', site: '', city: '', field: '');
  }

  Entry _guideEntry() {
    return Entry(
      id: 'guide-entry',
      ts: DateTime.now(),
      text: '这是小王子替你留的示例，点开可以改，也能删掉。',
      tag: '想法',
    );
  }

  Skill _guideSkill() {
    final now = DateTime.now();
    return Skill(
      id: 'guide-skill',
      name: '想慢慢养大的一点本事',
      percent: 20,
      note: '',
      nodes: [
        Node(
          id: 'guide-node',
          date: DateTime(now.year, now.month, now.day),
          level: 1,
          note: '点标题翻看一路的节点，长按能改这项',
        ),
      ],
    );
  }

  Todo _guideTodo() {
    return Todo(
      id: 'guide-todo',
      text: '点左边的小圆圈就算做完；左滑能改、能删',
      createdAt: DateTime.now(),
    );
  }

  /// 升级迁移：只删旧版预置示例（id 精确匹配），用户自己写的内容和资料原样留着；
  /// 资料若仍完全是旧版默认值（江舟 / 北京 / CS · AI …）才清空，改过就保留。
  /// 清完后某页为空则补上一条新的引导示例，让升级后也有东西可看。
  void _stripLegacy() {
    entries.removeWhere((e) => _legacyEntryIds.contains(e.id));
    skills.removeWhere((s) => _legacySkillIds.contains(s.id));
    todos.removeWhere((t) => _legacyTodoIds.contains(t.id));

    final p = profile;
    final isLegacyProfile = p.name == '江舟' &&
        p.motto == '慢慢来，比较快。' &&
        p.site == 'https://shutdown.github.io' &&
        p.city == '北京' &&
        p.field == 'CS · AI';
    if (isLegacyProfile) {
      final avatar = p.avatar;
      profile = Profile(name: '', motto: '', site: '', city: '', field: '')
        ..avatar = avatar;
    }

    if (entries.isEmpty) entries.add(_guideEntry());
    if (skills.isEmpty) skills.add(_guideSkill());
    if (todos.isEmpty) todos.add(_guideTodo());
  }

  Future<void> save() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(
      _key,
      jsonEncode({
        'schema': _schema,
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
    entries = [];
    skills = [];
    todos = [];
    tags = ['日常', '学习', '想法'];
    profile = Profile(name: '', motto: '', site: '', city: '', field: '');
    _commit();
  }

  String exportJson() => const JsonEncoder.withIndent('  ').convert({
        'entries': entries.map((e) => e.toJson()).toList(),
        'skills': skills.map((e) => e.toJson()).toList(),
        'todos': todos.map((e) => e.toJson()).toList(),
        'tags': tags,
        'profile': profile.toJson(),
      });

  /// 导出全部内容为一份 Markdown：我 / 种下 / 记录 / 生长。
  /// Markdown 最轻：一个纯文本文件，手机自带查看器、备忘录、网盘都能直接打开，
  /// 也能随时复制到别处，不必为备份单独维护一套 JSON 解析。
  String exportMarkdown() {
    final b = StringBuffer();
    final now = DateTime.now();
    b.writeln('# Trace · 我的小本子');
    b.writeln();
    b.writeln(
      '导出时间：${fmtStamp(now)}　·　记录 ${entries.length} 条 · 种下 ${todos.length} 件 · 生长 ${skills.length} 项',
    );
    b.writeln();

    final p = profile;
    final hasProfile = [p.name, p.motto, p.site, p.city, p.field].any((e) => e.isNotEmpty);
    if (hasProfile) {
      b.writeln('## 我');
      b.writeln();
      if (p.name.isNotEmpty) b.writeln('- 名字：${p.name}');
      if (p.motto.isNotEmpty) b.writeln('- 座右铭：${p.motto}');
      if (p.city.isNotEmpty) b.writeln('- 城市：${p.city}');
      if (p.field.isNotEmpty) b.writeln('- 方向：${p.field}');
      if (p.site.isNotEmpty) b.writeln('- 个人网站：${p.site}');
      b.writeln();
    }

    // ---- 种下 ----
    b.writeln('## 种下');
    b.writeln();
    if (todos.isEmpty) {
      b.writeln('（还没有种下什么）');
      b.writeln();
    } else {
      final open = todos.where((t) => !t.done).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final done = todos.where((t) => t.done).toList()
        ..sort((a, b) => (b.doneAt ?? b.createdAt).compareTo(a.doneAt ?? a.createdAt));
      if (open.isNotEmpty) {
        b.writeln('### 还没打勾 · ${open.length}');
        b.writeln();
        for (final t in open) {
          b.writeln('- [ ] ${t.text}（种于 ${fmtStamp(t.createdAt)}）');
        }
        b.writeln();
      }
      if (done.isNotEmpty) {
        b.writeln('### 已经打勾 · ${done.length}');
        b.writeln();
        for (final t in done) {
          final d = t.doneAt;
          final donePart = d == null ? '' : '，收了 ${fmtStamp(d)}';
          b.writeln('- [x] ${t.text}（种于 ${fmtStamp(t.createdAt)}$donePart）');
        }
        b.writeln();
      }
    }

    // ---- 记录 ----
    b.writeln('## 记录');
    b.writeln();
    final all = [...entries]..sort((a, b) => b.ts.compareTo(a.ts));
    if (all.isEmpty) {
      b.writeln('（还没有写下什么）');
      b.writeln();
    } else {
      String lastDay = '';
      for (final e in all) {
        final day = '${e.ts.year} 年 ${e.ts.month} 月 ${e.ts.day} 日 ${_weekCn(e.ts)}';
        if (day != lastDay) {
          b.writeln('### $day');
          b.writeln();
          lastDay = day;
        }
        final hm = '${_pad2(e.ts.hour)}:${_pad2(e.ts.minute)}';
        final body = e.text.replaceAll('\n', '\n  ');
        b.writeln('- **$hm** `${e.tag}`');
        b.writeln('  $body');
        b.writeln();
      }
    }

    // ---- 生长 ----
    b.writeln('## 生长');
    b.writeln();
    if (skills.isEmpty) {
      b.writeln('（还没有开始养什么）');
      b.writeln();
    } else {
      for (final s in skills) {
        b.writeln('### ${s.name} · ${s.percent.clamp(0, 100)}%');
        b.writeln();
        if (s.note.isNotEmpty) {
          b.writeln('最近：${s.note}');
          b.writeln();
        }
        final ns = [...s.nodes]..sort((a, b) => a.date.compareTo(b.date));
        if (ns.isEmpty) {
          b.writeln('（还没冒芽）');
        } else {
          for (final n in ns) {
            final tag = n.isBig ? '里程碑' : '推进';
            final note = n.note.isEmpty ? '' : ' — ${n.note}';
            b.writeln(
              '- ${n.date.year}-${_pad2(n.date.month)}-${_pad2(n.date.day)} ${_weekCn(n.date)} · $tag$note',
            );
          }
        }
        b.writeln();
      }
    }
    return b.toString();
  }
}

String _pad2(int v) => v.toString().padLeft(2, '0');

String _weekCn(DateTime d) {
  const names = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
  return names[(d.weekday - 1).clamp(0, 6)];
}

String fmtStamp(DateTime t) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}';
}
