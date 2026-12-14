import 'package:flutter_test/flutter_test.dart';
import 'package:memo/ai_context.dart';
import 'package:memo/ai_personas.dart';
import 'package:memo/ai_types.dart';
import 'package:memo/models.dart';
import 'package:memo/store.dart';

Store _storeWith(List<Entry> entries) {
  final s = Store();
  s.profile = Profile(name: '江舟', motto: '', site: '', city: '', field: '');
  s.entries = entries;
  s.skills = const [];
  return s;
}

void main() {
  test('人设完整保留，超预算时只裁知识层', () {
    final entries = <Entry>[
      for (var i = 0; i < 300; i++)
        Entry(
          id: 'e$i',
          ts: DateTime(2026, 1, 1).add(Duration(hours: i)),
          text: '第 $i 天：${'很长的日记内容' * 30}',
          tag: '日常',
        ),
    ];
    final ctx = AiContextBuilder.build(
      store: _storeWith(entries),
      persona: AiPersona.prince,
      userText: '今天过得怎么样',
      history: const [],
      maxChars: 4000,
    );

    expect(
      ctx.systemPrompt,
      contains(AiPersona.prince.prompt('江舟').trim().substring(0, 60)),
    );
    expect(ctx.stats.trimmed, isTrue);
    expect(ctx.systemPrompt.length, lessThanOrEqualTo(4000));
  });

  test('和问题相关的旧日记会优先于无关的新日记', () {
    final ctx = AiContextBuilder.build(
      store: _storeWith([
        Entry(id: 'new', ts: DateTime.now(), text: '今天天气很好', tag: '日常'),
        Entry(
          id: 'old',
          ts: DateTime(2020, 1, 1),
          text: '四十四次日落和猴面包树',
          tag: '想法',
        ),
      ]),
      persona: AiPersona.prince,
      userText: '猴面包树',
      history: const [],
    );

    expect(ctx.systemPrompt, contains('四十四次日落和猴面包树'));
    expect(ctx.stats.fullEntries, 2);
  });

  test('更早的对话被压缩，近期对话保持原话', () {
    final history = <AiMessage>[
      for (var i = 0; i < 20; i++) AiMessage.user('第 $i 句旧话'),
      const AiMessage.user('这是最后一句原话'),
    ];
    final ctx = AiContextBuilder.build(
      store: _storeWith(const []),
      persona: AiPersona.fox,
      userText: '麦田',
      history: history,
    );

    expect(ctx.stats.compressedMessages, 9);
    expect(ctx.stats.keptMessages, 12);
    expect(ctx.messages.last['content'], '这是最后一句原话');
    expect(ctx.systemPrompt, contains('之前的对话（已压缩'));
  });
}
