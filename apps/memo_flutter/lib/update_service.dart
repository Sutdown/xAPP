import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'theme.dart';
import 'update_installer.dart';

const String _repo = 'Sutdown/xAPP';
const String _tagPrefix = 'memo-v';
const String _lastCheckKey = 'update.lastCheckMs';
const String _promptTagKey = 'update.promptedTag';
const String _promptAtKey = 'update.promptedAtMs';

/// 自动检查里同一版本的提醒冷却：24 小时内不重复弹。手动检查不受限。
const Duration _promptCooldown = Duration(hours: 24);
const Duration _requestTimeout = Duration(seconds: 8);

const Map<String, String> _githubHeaders = <String, String>{
  'Accept': 'application/vnd.github+json',
  'User-Agent': 'Trace-App',
  'X-GitHub-Api-Version': '2022-11-28',
};

enum UpdateOutcome { available, upToDate, skipped, failed }

class UpdateCheckResult {
  final UpdateOutcome outcome;
  final ReleaseInfo? release;

  const UpdateCheckResult(this.outcome, [this.release]);
}

class ReleaseInfo {
  final String tag;
  final String version;
  final int? buildNumber;
  final String notes;
  final String apkUrl;

  const ReleaseInfo({
    required this.tag,
    required this.version,
    required this.buildNumber,
    required this.notes,
    required this.apkUrl,
  });

  static ReleaseInfo? fromReleaseJson(Map<String, dynamic> json) {
    final tag = json['tag_name'] as String?;
    if (tag == null || !tag.startsWith('$_tagPrefix-')) return null;

    final rawVersion = tag.substring(_tagPrefix.length + 1);
    final parsedTag = _ParsedTag.tryParse(rawVersion);
    if (parsedTag == null) return null;

    final assets = json['assets'];
    String? apkUrl;
    if (assets is List) {
      for (final asset in assets) {
        if (asset is! Map<String, dynamic>) continue;
        final name = asset['name'] as String? ?? '';
        final url = asset['browser_download_url'] as String?;
        if (name.toLowerCase().endsWith('.apk') && url != null && url.isNotEmpty) {
          apkUrl = url;
          break;
        }
      }
    }
    if (apkUrl == null) return null;

    final notes = (json['body'] as String? ?? '').trim();
    return ReleaseInfo(
      tag: tag,
      version: parsedTag.version,
      buildNumber: parsedTag.buildNumber,
      notes: notes.isEmpty ? '暂无更新说明。' : notes,
      apkUrl: apkUrl,
    );
  }
}

class _ParsedTag {
  final String version;
  final int? buildNumber;

  const _ParsedTag({required this.version, required this.buildNumber});

  static _ParsedTag? tryParse(String raw) {
    final match = RegExp(r'^(\d+)\.(\d+)\.(\d+)(?:\+(\d+))?$').firstMatch(raw);
    if (match == null) return null;
    final buildRaw = match.group(4);
    return _ParsedTag(
      version: '${match.group(1)}.${match.group(2)}.${match.group(3)}',
      buildNumber: buildRaw == null ? null : int.tryParse(buildRaw),
    );
  }
}

class UpdateService {
  static Future<UpdateCheckResult> check() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // 不按时间节流：启动时要能第一时间发现刚发布的新安装包。
      // 重复打扰由「同一版本 24 小时提示冷却」控制（见 checkAndNotify）。
      final package = await PackageInfo.fromPlatform();
      final uri = Uri.https(
        'api.github.com',
        '/repos/$_repo/releases',
        <String, String>{'per_page': '10'},
      );
      final response = await http
          .get(uri, headers: _githubHeaders)
          .timeout(_requestTimeout);

      await prefs.setInt(_lastCheckKey, DateTime.now().millisecondsSinceEpoch);

      if (response.statusCode == 404) {
        return const UpdateCheckResult(UpdateOutcome.upToDate);
      }
      if (response.statusCode != 200) {
        return const UpdateCheckResult(UpdateOutcome.failed);
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! List) {
        return const UpdateCheckResult(UpdateOutcome.failed);
      }

      ReleaseInfo? release;
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) continue;
        release = ReleaseInfo.fromReleaseJson(item);
        if (release != null) break;
      }
      if (release == null) {
        return const UpdateCheckResult(UpdateOutcome.upToDate);
      }

      final currentBuild = int.tryParse(package.buildNumber) ?? 0;
      final isNewer = release.buildNumber != null
          ? release.buildNumber! > currentBuild
          : _compareVersion(release.version, package.version) > 0;

      return isNewer
          ? UpdateCheckResult(UpdateOutcome.available, release)
          : const UpdateCheckResult(UpdateOutcome.upToDate);
    } catch (_) {
      return const UpdateCheckResult(UpdateOutcome.failed);
    }
  }

  static Future<void> checkAndNotify(
    BuildContext context, {
    bool force = false,
    bool quiet = false,
  }) async {
    final result = await check();
    if (!context.mounted) return;

    switch (result.outcome) {
      case UpdateOutcome.available:
        final release = result.release;
        if (release == null) return;
        // 启动时的静默检查：同一版本 24 小时内只提醒一次，避免每次冷启动都弹；
        // 手动「检查更新」不受限制，一定会弹窗。
        if (quiet && !force && await _promptedRecently(release.tag)) return;
        await _markPrompted(release.tag);
        if (!context.mounted) return;
        await showUpdateDialog(context, release);
        break;
      case UpdateOutcome.skipped:
        if (!quiet && !force) _showMessage(context, '刚刚检查过，请稍后再试');
        break;
      case UpdateOutcome.upToDate:
        if (!quiet) _showMessage(context, '已是最新版本');
        break;
      case UpdateOutcome.failed:
        if (!quiet) _showMessage(context, '检查更新失败，稍后再试');
        break;
    }
  }

  static Future<void> showUpdateDialog(
    BuildContext context,
    ReleaseInfo release,
  ) async {
    final shouldDownload = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('发现新版本 ${release.version}'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: ListBody(
              children: [
                Text(release.notes),
                const SizedBox(height: 12),
                const Text(
                  '更新是覆盖安装：手机上已写的记录、待办和设置都会保留。\n'
                  '安装时若系统询问，请允许「安装未知应用」。',
                  style: TextStyle(fontSize: 12, color: C.ink2, height: 1.5),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('稍后'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('下载更新'),
          ),
        ],
      ),
    );

    if (shouldDownload != true || !context.mounted) return;
    await _updateFlow(context, release);
  }

  /// 一键更新：Android 应用内下载并调起系统安装器；其它情况退回浏览器下载。
  static Future<void> _updateFlow(BuildContext context, ReleaseInfo release) async {
    final canInApp = await UpdateInstaller.available;
    if (!context.mounted) return;
    if (!canInApp) {
      await _openInBrowser(context, release);
      return;
    }

    final progress = ValueNotifier<double?>(null);
    final label = ValueNotifier<String>('正在下载安装包…');
    final navigator = Navigator.of(context, rootNavigator: true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ProgressDialog(progress: progress, label: label),
    );

    final result = await UpdateInstaller.downloadAndInstall(
      release.apkUrl,
      onProgress: (received, total) {
        final mb = received / (1024 * 1024);
        if (total > 0) {
          progress.value = (received / total).clamp(0.0, 1.0);
          label.value = '正在下载 ${mb.toStringAsFixed(1)} / '
              '${(total / (1024 * 1024)).toStringAsFixed(1)} MB';
        } else {
          progress.value = null;
          label.value = '正在下载 ${mb.toStringAsFixed(1)} MB';
        }
      },
    );

    if (navigator.mounted && navigator.canPop()) navigator.pop();
    if (!context.mounted) return;

    switch (result.status) {
      case InstallStatus.installerOpened:
        _showMessage(context, '已打开系统安装页，点「安装」即可，记录会保留');
        break;
      case InstallStatus.needsPermission:
        _showMessage(context, '请允许「安装未知应用」后回到 Trace，再点一次更新');
        break;
      case InstallStatus.failed:
        _showMessage(
          context,
          result.message == null ? '应用内更新失败，改用浏览器下载' : '${result.message}，改用浏览器下载',
        );
        await _openInBrowser(context, release);
        break;
      case InstallStatus.unsupported:
        await _openInBrowser(context, release);
        break;
    }
  }

  static Future<void> _openInBrowser(BuildContext context, ReleaseInfo release) async {
    final uri = Uri.parse(release.apkUrl);
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && context.mounted) {
        _showMessage(context, '无法打开下载链接');
      }
    } catch (_) {
      if (context.mounted) _showMessage(context, '无法打开下载链接');
    }
  }

  static Future<bool> _promptedRecently(String tag) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if ((prefs.getString(_promptTagKey) ?? '') != tag) return false;
      final at = prefs.getInt(_promptAtKey) ?? 0;
      return DateTime.now().millisecondsSinceEpoch - at < _promptCooldown.inMilliseconds;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _markPrompted(String tag) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_promptTagKey, tag);
      await prefs.setInt(_promptAtKey, DateTime.now().millisecondsSinceEpoch);
    } catch (_) {
      // 记录失败只影响防重复提醒，不影响更新本身
    }
  }

  static int _compareVersion(String a, String b) {
    final left = a.split('.').map(_toInt).toList();
    final right = b.split('.').map(_toInt).toList();
    final length = left.length > right.length ? left.length : right.length;
    for (var i = 0; i < length; i++) {
      final l = i < left.length ? left[i] : 0;
      final r = i < right.length ? right[i] : 0;
      if (l != r) return l > r ? 1 : -1;
    }
    return 0;
  }

  static int _toInt(String value) => int.tryParse(value) ?? 0;

  static void _showMessage(BuildContext context, String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
    );
  }
}

/// 更新下载进度框：进度条 + 当前 MB，下载期间不可点外关闭。
class _ProgressDialog extends StatelessWidget {
  final ValueNotifier<double?> progress;
  final ValueNotifier<String> label;

  const _ProgressDialog({required this.progress, required this.label});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('正在更新'),
      content: SizedBox(
        width: 260,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ValueListenableBuilder<String>(
              valueListenable: label,
              builder: (_, text, _) => Text(
                text,
                style: const TextStyle(fontSize: 13, color: C.ink2),
              ),
            ),
            const SizedBox(height: 14),
            ValueListenableBuilder<double?>(
              valueListenable: progress,
              builder: (_, value, _) => ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: 6,
                  backgroundColor: C.trackOff,
                  valueColor: const AlwaysStoppedAnimation<Color>(C.accent),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              '下载完成后会自动打开系统安装页',
              style: TextStyle(fontSize: 11.5, color: C.hint),
            ),
          ],
        ),
      ),
    );
  }
}
