/// DeepSeek 接入配置。
///
/// 密钥是绝对保密内容：不写入源码、不写入 git、不写入记忆文件。
/// 构建/运行时一律通过 dart-define 注入：
///   flutter run --dart-define=DEEPSEEK_API_KEY=xxx
///   flutter build apk --release --dart-define=DEEPSEEK_API_KEY=xxx
/// CI 走 GitHub Secrets，见 .github/workflows/memo-release.yml。
///
/// 默认值必须保持为空：一旦写进这里，Key 会被编译进 APK，逆向即可取走。
const String deepSeekApiKey = String.fromEnvironment('DEEPSEEK_API_KEY');

/// 以下三项不是密钥，默认值只是官方地址/模型，允许写进源码。
/// 需要走自有代理时，构建时传 --dart-define=DEEPSEEK_BASE_URL=https://你的域名 即可，
/// 代码不用改；末尾的 /chat/completions 由 AiClient 拼。
const String deepSeekBaseUrl = String.fromEnvironment(
  'DEEPSEEK_BASE_URL',
  defaultValue: 'https://api.deepseek.com',
);

const String deepSeekModel = String.fromEnvironment(
  'DEEPSEEK_MODEL',
  defaultValue: 'deepseek-flash',
);

/// 一次请求最多给模型输出多少 token。陪伴对话不需要长篇。
const int deepSeekMaxTokens = 800;
