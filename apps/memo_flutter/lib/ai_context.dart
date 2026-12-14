import 'ai_personas.dart';
import 'ai_types.dart';
import 'models.dart';
import 'store.dart';

/// 本次请求实际塞进去了多少知识，方便以后调预算时看效果。
class AiContextStats {
  const AiContextStats({
    required this.totalEntries,
    required this.fullEntries,
    required this.digestEntries,
    required this.totalSkills,
    required this.fullSkills,
    required this.keptMessages,
    required this.compressedMessages,
    required this.charCount,
    required this.trimmed,
  });

  final int totalEntries;
  final int fullEntries;
  final int digestEntries;
  final int totalSkills;
  final int fullSkills;
  final int keptMessages;
  final int compressedMessages;
  final int charCount;
  final bool trimmed;

  @override
  String toString() =>
      '日记 $fullEntries/$totalEntries 全文、$digestEntries 条聚合；'
      '能力 $fullSkills/$totalSkills；对话保留 $keptMessages、压缩 $compressedMessages；'
      '约 $charCount 字符${trimmed ? '（已裁剪）' : ''}';
}

/// 一次请求的完整上下文：system prompt + 近期原话。
class AiContext {
  const AiContext({
    required this.systemPrompt,
    required this.messages,
    required this.stats,
  });

  final String systemPrompt;
  final List<Map<String, dynamic>> messages;
  final AiContextStats stats;
}

/// 把 Store 里的「知识」按优先级和预算装进上下文。
///
/// 分层（从上到下，预算不够时先砍下面）：
/// 1. 人设 prompt —— 用户要求尽量完整，永不压缩；
/// 2. 个人资料 —— 很短，全文；
/// 3. 日记 —— 按「和当前问题的相关性 + 时间新鲜度」排序，
///    高分的全文，其余按月聚合成摘要（条数 / 高频标签 / 代表句）；
/// 4. 能力记录 —— 相关的全文，不相关的只留名字和百分比；
/// 5. 更早的对话 —— 抽句式压缩成一段，近期 N 条仍保持原话。
///
/// 所有计算都在内存里做，不写回 Store，不碰 `shouji.v1`。
class AiContextBuilder {
  static const int totalBudget = 20000;
  static const int fullEntryBudget = 9000;
  static const int digestBudget = 2400;
  static const int skillBudget = 2600;
  static const int historyBudget = 1600;

  static const int maxFullEntries = 60;
  static const int keepRecentMessages = 12;

  static AiContext build({
    required Store store,
    required AiPersona persona,
    required String userText,
    required List<AiMessage> history,
    int? maxChars,
  }) {
    final budget = maxChars ?? totalBudget;
    final name = store.profile.name.trim().isEmpty ? '你' : store.profile.name.trim();
    final terms = _terms(userText);
    final tagHints = store.tags.where((t) => userText.contains(t)).toSet();
    final now = DateTime.now();

    // ── 日记：先打分排序，再分层 ──────────────────────────
    final ranked = [...store.entries]..sort((a, b) {
        final sa = _entryScore(a, terms, tagHints, now);
        final sb = _entryScore(b, terms, tagHints, now);
        return sb.compareTo(sa);
      });

    final full = <Entry>[];
    var fullUsed = 0;
    for (final e in ranked.take(maxFullEntries)) {
      final line = _entryLine(e);
      if (fullUsed + line.length > fullEntryBudget) break;
      full.add(e);
      fullUsed += line.length;
    }
    // 给模型看的时候还是按时间倒序，读起来像日记本。
    final fullSorted = [...full]..sort((a, b) => b.ts.compareTo(a.ts));
    final fullText = fullSorted.map(_entryLine).join('\n');

    final fullSet = full.toSet();
    final rest = ranked.where((e) => !fullSet.contains(e)).toList();
    final digestText = _digest(rest);

    // ── 能力记录 ────────────────────────────────────────
    final skillRanked = [...store.skills]..sort((a, b) {
        final sa = _skillScore(a, terms);
        final sb = _skillScore(b, terms);
        return sb.compareTo(sa);
      });
    final fullSkills = <Skill>[];
    final skillLines = <String>[];
    var skillUsed = 0;
    for (final s in skillRanked.take(8)) {
      final line = _skillLine(s);
      if (skillUsed + line.length > skillBudget) break;
      fullSkills.add(s);
      skillLines.add(line);
      skillUsed += line.length;
    }
    final fullSkillSet = fullSkills.toSet();
    final restSkills = store.skills
        .where((s) => !fullSkillSet.contains(s))
        .map((s) => '${s.name} ${s.percent}%')
        .join('、');

    // ── 对话历史：近期原话 + 早期抽句 ─────────────────────
    final keep = history.length > keepRecentMessages
        ? history.sublist(history.length - keepRecentMessages)
        : List<AiMessage>.of(history);
    final older = history.length > keepRecentMessages
        ? history.sublist(0, history.length - keepRecentMessages)
        : <AiMessage>[];
    final historyText = _compressHistory(older, persona.label);

    // ── 组装：人设 / 资料不可裁，知识块可裁 ───────────────
    final core = StringBuffer()
      ..writeln(persona.prompt(name).trim())
      ..writeln()
      ..writeln('【$name 的个人资料】')
      ..writeln('名字：${store.profile.name}')
      ..writeln('城市：${store.profile.city}')
      ..writeln('方向：${store.profile.field}')
      ..writeln('座右铭：${store.profile.motto}');
    if (store.profile.site.trim().isNotEmpty) {
      core.writeln('个人网站：${store.profile.site}');
    }
    core
      ..writeln()
      ..writeln('以下是能想起来的知识；只按这里的内容说话，没写过的不要编。');

    final knowledge = StringBuffer();
    knowledge.writeln('【日记（共 ${store.entries.length} 条，全文 ${full.length} 条）】');
    if (fullText.isEmpty) {
      knowledge.writeln('（还没有日记）');
    } else {
      knowledge.writeln(fullText);
    }
    if (digestText.isNotEmpty) {
      knowledge.writeln('【更早的日记（按月压缩）】');
      knowledge.writeln(digestText);
    }
    if (skillLines.isNotEmpty || restSkills.isNotEmpty) {
      knowledge.writeln('【能力 / 备忘记录】');
      for (final line in skillLines) {
        knowledge.writeln(line);
      }
      if (restSkills.isNotEmpty) knowledge.writeln('其余：$restSkills');
    }

    var knowledgeText = knowledge.toString().trimRight();
    final historyBlock = historyText.isEmpty
        ? ''
        : '\n\n【之前的对话（已压缩，不是当前对话）】\n$historyText';

    var trimmed = false;
    var system = '$core\n\n$knowledgeText$historyBlock';
    if (system.length > budget) {
      trimmed = true;
      const marker = '\n（其余知识已省略）';
      final room = knowledgeText.length - (system.length - budget) - marker.length;
      knowledgeText = room > 200
          ? '${knowledgeText.substring(0, room)}$marker'
          : '（知识内容过长，已省略）';
      system = '$core\n\n$knowledgeText$historyBlock';
    }

    final messages = <Map<String, dynamic>>[
      {'role': 'system', 'content': system},
      ...keep.map((m) => m.toJson()),
    ];
    final charCount = messages.fold<int>(
      0,
      (sum, m) => sum + (m['content'] as String).length,
    );

    return AiContext(
      systemPrompt: system,
      messages: messages,
      stats: AiContextStats(
        totalEntries: store.entries.length,
        fullEntries: full.length,
        digestEntries: rest.length,
        totalSkills: store.skills.length,
        fullSkills: fullSkills.length,
        keptMessages: keep.length,
        compressedMessages: older.length,
        charCount: charCount,
        trimmed: trimmed,
      ),
    );
  }

  /// 中文按相邻两字切片，英文/数字按词；够用来判断「这条日记和当前问题有关」。
  static Set<String> _terms(String text) {
    final out = <String>{};
    for (final m in RegExp(r'[a-z0-9_]{2,}').allMatches(text.toLowerCase())) {
      out.add(m.group(0)!);
    }
    for (final run in RegExp(r'[\u4e00-\u9fff]{2,}').allMatches(text)) {
      final s = run.group(0)!;
      for (var i = 0; i + 1 < s.length; i++) {
        out.add(s.substring(i, i + 2));
      }
    }
    return out;
  }

  static double _entryScore(
    Entry e,
    Set<String> terms,
    Set<String> tagHints,
    DateTime now,
  ) {
    var score = 0.0;
    final hay = '${e.text} ${e.tag}'.toLowerCase();
    for (final t in terms) {
      if (hay.contains(t)) score += 2.2;
    }
    if (tagHints.contains(e.tag)) score += 1.5;
    final days = now.difference(e.ts).inDays;
    if (days <= 1) {
      score += 3;
    } else if (days <= 7) {
      score += 2;
    } else if (days <= 30) {
      score += 1;
    } else if (days <= 90) {
      score += 0.4;
    } else {
      score += 0.1;
    }
    return score;
  }

  static double _skillScore(Skill s, Set<String> terms) {
    var score = 0.0;
    final hay = '${s.name} ${s.note} ${s.nodes.map((n) => n.note).join(' ')}'
        .toLowerCase();
    for (final t in terms) {
      if (hay.contains(t)) score += 2;
    }
    return score + s.nodes.length * 0.05;
  }

  static String _entryLine(Entry e) =>
      '${fmtStamp(e.ts)} [${e.tag}] ${e.text.replaceAll('\n', ' ')}';

  static String _skillLine(Skill s) {
    final b = StringBuffer('${s.name} ${s.percent}%');
    if (s.note.trim().isNotEmpty) b.write(' · ${_clip(s.note, 60)}');
    final nodes = [...s.nodes]..sort((a, c) => c.date.compareTo(a.date));
    final recent = nodes
        .take(2)
        .map((n) {
          final note = n.note.trim();
          return note.isEmpty
              ? ''
              : '${n.date.month}-${n.date.day} ${_clip(note, 30)}';
        })
        .where((t) => t.isNotEmpty)
        .join('；');
    if (recent.isNotEmpty) b.write(' · 最近：$recent');
    return b.toString();
  }

  /// 没进全文的日记：按月给条数、高频标签和两句代表，保住时间脉络。
  static String _digest(List<Entry> rest) {
    if (rest.isEmpty) return '';
    final byMonth = <String, List<Entry>>{};
    for (final e in rest) {
      final key = '${e.ts.year}-${e.ts.month.toString().padLeft(2, '0')}';
      byMonth.putIfAbsent(key, () => []).add(e);
    }
    final months = byMonth.keys.toList()..sort((a, b) => b.compareTo(a));

    final b = StringBuffer();
    var used = 0;
    for (final m in months) {
      final list = byMonth[m]!;
      final tags = <String, int>{};
      for (final e in list) {
        tags[e.tag] = (tags[e.tag] ?? 0) + 1;
      }
      final topTags = tags.entries.toList()
        ..sort((a, c) => c.value.compareTo(a.value));
      final tagText = topTags.take(3).map((t) => '${t.key}×${t.value}').join('/');
      final reps = [...list]..sort((a, c) => c.ts.compareTo(a.ts));
      final repText = reps
          .take(2)
          .map((e) => _clip(e.text, 36))
          .join('；');
      final line = '$m：${list.length} 条 · $tagText · 摘：$repText';
      if (used + line.length > digestBudget) break;
      b.writeln(line);
      used += line.length;
    }
    return b.toString().trimRight();
  }

  static String _compressHistory(List<AiMessage> older, String personaName) {
    if (older.isEmpty) return '';
    final b = StringBuffer();
    var used = 0;
    for (final m in older) {
      final who = m.role == 'user' ? '你' : personaName;
      final line = '$who：${_clip(m.content, 50)}';
      if (used + line.length > historyBudget) break;
      b.writeln(line);
      used += line.length;
    }
    return b.toString().trimRight();
  }

  static String _clip(String s, int max) {
    final t = s.trim().replaceAll('\n', ' ');
    return t.length <= max ? t : '${t.substring(0, max)}…';
  }
}
