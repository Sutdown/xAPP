// AI 对话的公共类型，client / context / service / page 共用。
// 单独抽出来是为了避免 client 反向依赖 service，也避免 UI 直接看到网络层。

/// 一轮对话消息，role 只会是 user / assistant。
class AiMessage {
  final String role;
  final String content;

  const AiMessage.user(this.content) : role = 'user';

  const AiMessage.assistant(this.content) : role = 'assistant';

  Map<String, String> toJson() => {'role': role, 'content': content};
}

/// 面向 UI 的异常：message 已经是可直接显示的人话。
class AiException implements Exception {
  final String message;
  const AiException(this.message);

  @override
  String toString() => message;
}
