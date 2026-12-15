import 'ai_client.dart';
import 'ai_context.dart';
import 'ai_personas.dart';
import 'ai_types.dart';
import 'store.dart';

// 页面仍从 service 拿 AiMessage / AiException，不必知道拆解后的层次。
export 'ai_types.dart';

/// 编排层：Store + 人设 + 本轮对话 → 上下文 → 客户端 → 纯文本回复。
///
/// 这里不碰 HTTP，也不碰密钥；换供应商只换 client，换压缩策略只换 context。
class AiService {
  static final AiClient _client = AiClient();

  static Future<String> chat({
    required Store store,
    required AiPersona persona,
    required List<AiMessage> history,
    String? userText,
  }) async {
    // 先检查再组装，省得没配 Key 时白算一遍上下文。
    if (!_client.hasKey) throw const AiException('还没配好 DeepSeek 的 API Key，配好了才能聊哦');
    if (history.isEmpty) throw const AiException('先说句话吧');

    final ctx = AiContextBuilder.build(
      store: store,
      persona: persona,
      userText: userText ?? _latestUserText(history) ?? '',
      history: history,
    );
    return _client.chat(messages: ctx.messages, errorSubject: persona.label);
  }

  /// 调试/测试用：直接看本次会发出去的 system prompt。
  static String buildSystemPrompt({
    required Store store,
    required AiPersona persona,
    String userText = '',
    List<AiMessage> history = const [],
  }) {
    return AiContextBuilder.build(
      store: store,
      persona: persona,
      userText: userText,
      history: history,
    ).systemPrompt;
  }

  static String? _latestUserText(List<AiMessage> history) {
    for (var i = history.length - 1; i >= 0; i--) {
      if (history[i].role == 'user') return history[i].content;
    }
    return null;
  }
}
