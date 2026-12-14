/// 应用内更新的公共类型（各平台实现共用）
library;

/// 应用内更新结果
enum InstallStatus {
  /// 已调起系统安装器
  installerOpened,

  /// 缺少「安装未知应用」权限，已跳到授权页
  needsPermission,

  /// 当前平台不支持应用内安装（web 等），调用方应退回浏览器下载
  unsupported,

  /// 下载或打开安装器失败
  failed,
}

class InstallResult {
  final InstallStatus status;
  final String? message;

  const InstallResult(this.status, {this.message});
}

/// 下载进度回调：received 已下载字节，total 总字节（未知时为 -1）
typedef DownloadProgress = void Function(int received, int total);
