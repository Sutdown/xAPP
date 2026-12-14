import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'update_installer_types.dart';

/// 应用内下载 APK 并调起系统安装器（仅 Android 原生包）
///
/// 走的是和本地构建同一套 release 签名覆盖安装，系统保留应用私有数据 ——
/// 只要 CI 用的 keystore 和手机上已装版本一致，SharedPreferences 里的记录
/// 不会因为更新被清掉。
///
/// 原生端通道 `trace/updater`：`available` / `install(path)`。
/// 下载在 Dart 侧（http 流式写缓存目录），是为了拿到进度又能随时清理旧包。
class UpdateInstaller {
  static const _channel = MethodChannel('trace/updater');

  static Future<bool> get available async {
    if (!Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('available') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<InstallResult> downloadAndInstall(
    String url, {
    DownloadProgress? onProgress,
  }) async {
    if (!Platform.isAndroid) return const InstallResult(InstallStatus.unsupported);

    try {
      final base = await getTemporaryDirectory();
      final dir = Directory('${base.path}/update');
      if (!await dir.exists()) await dir.create(recursive: true);
      final out = File('${dir.path}/trace-update.apk');
      // 每次都删掉上一次安装包，避免把旧版本当新版本装上去
      if (await out.exists()) await out.delete();

      final client = http.Client();
      IOSink? sink;
      try {
        final request = http.Request('GET', Uri.parse(url));
        final response =
            await client.send(request).timeout(const Duration(seconds: 20));
        if (response.statusCode != 200) {
          return InstallResult(
            InstallStatus.failed,
            message: '下载失败（HTTP ${response.statusCode}）',
          );
        }
        final total = response.contentLength ?? -1;
        var received = 0;
        sink = out.openWrite();
        await for (final chunk in response.stream.timeout(const Duration(seconds: 30))) {
          sink.add(chunk);
          received += chunk.length;
          onProgress?.call(received, total);
        }
        await sink.flush();
        await sink.close();
        sink = null;

        if (received < 64 * 1024) {
          return const InstallResult(InstallStatus.failed, message: '安装包不完整');
        }
      } finally {
        if (sink != null) {
          try {
            await sink.close();
          } catch (_) {}
        }
        client.close();
      }

      final outcome = await _channel.invokeMethod<String>('install', {'path': out.path});
      return switch (outcome) {
        'installer' => const InstallResult(InstallStatus.installerOpened),
        'permission' => const InstallResult(InstallStatus.needsPermission),
        _ => const InstallResult(InstallStatus.failed, message: '无法打开系统安装器'),
      };
    } on PlatformException catch (e) {
      return InstallResult(InstallStatus.failed, message: e.message ?? '安装失败');
    } catch (_) {
      return const InstallResult(InstallStatus.failed, message: '下载或安装失败');
    }
  }
}
