import 'update_installer_types.dart';

/// 非 IO 平台（web）占位：没有原生安装能力，统一让调用方退回浏览器下载。
class UpdateInstaller {
  static Future<bool> get available async => false;

  static Future<InstallResult> downloadAndInstall(
    String url, {
    DownloadProgress? onProgress,
  }) async {
    return const InstallResult(InstallStatus.unsupported);
  }
}
