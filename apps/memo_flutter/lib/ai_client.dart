import 'dart:convert';

import 'package:http/http.dart' as http;

import 'ai_config.dart';
import 'ai_types.dart';

/// 唯一和 DeepSeek（或自有代理）说话的地方。
///
/// 职责边界：
/// - Key 只在这里从 dart-define 读取、只放进请求头，不缓存、不落盘、不写日志；
/// - 上层只给 messages，拿回纯文本；网络/HTTP/解析错误统一转成 [AiException]；
/// - 换模型、换代理地址、换超时都只改 [ai_config.dart] 或构造参数。
class AiClient {
  AiClient({http.Client? client, this.timeout = const Duration(seconds: 60)})
      : _http = client ?? http.Client();

  final http.Client _http;
  final Duration timeout;

  /// Key 未注入时 UI 直接提示配置，不发网络请求。
  bool get hasKey => deepSeekApiKey.trim().isNotEmpty;

  Uri get _endpoint {
    final base = deepSeekBaseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    return Uri.parse('$base/chat/completions');
  }

  Future<String> chat({
    required List<Map<String, dynamic>> messages,
    String errorSubject = '对方',
  }) async {
    if (messages.isEmpty) throw const AiException('先说句话吧');

    late final http.Response r;
    try {
      r = await _http
          .post(
            _endpoint,
            headers: {
              'Content-Type': 'application/json; charset=utf-8',
              // 密钥只出现在这一行，且只存在于进程内存里。
              'Authorization': 'Bearer ${deepSeekApiKey.trim()}',
            },
            body: jsonEncode({
              'model': deepSeekModel,
              'messages': messages,
              'thinking': {'type': 'disabled'},
              'max_tokens': deepSeekMaxTokens,
              'temperature': 0.85,
              'stream': false,
            }),
          )
          .timeout(timeout);
    } on http.ClientException catch (e) {
      throw AiException('网络好像开了个小差：${e.message}');
    } on Exception {
      throw const AiException('网络没连上，看看信号再来找它吧');
    }

    if (r.statusCode != 200) {
      var detail = '';
      try {
        final m = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
        detail = (m['error']?['message'] ?? m['message'])?.toString() ?? '';
      } catch (_) {
        // 上游返回的不是 JSON，忽略细节即可，不要把原文回显给用户
      }
      throw AiException(
        '$errorSubject这会儿没接上话（${r.statusCode}），等会儿再喊一声'
        '${detail.isEmpty ? '' : '：$detail'}',
      );
    }

    try {
      final data = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      final choices = data['choices'] as List;
      final content =
          (choices.first as Map<String, dynamic>)['message']?['content'] as String?;
      if (content == null || content.trim().isEmpty) {
        throw const AiException('这回没听清，再说一遍试试');
      }
      return content.trim();
    } on AiException {
      rethrow;
    } catch (_) {
      throw const AiException('它回的话没看明白，再说一遍试试');
    }
  }
}
