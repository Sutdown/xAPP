/// 导出的结果。
///
/// 两个平台的能力不一样，所以分开表达，不要用一个 bool 糊过去：
/// - Android / iOS：先把文件真的写进磁盘（[fileWritten] 为 true，[path] 有值），
///   再调系统分享把它交出去；分享面板取消也不影响已经落盘的那份。
/// - Web：浏览器不允许网页随便写本地磁盘，只能是「触发下载」，[fileWritten] 恒为 false。
class ExportResult {
  /// 文件是否真的写入了磁盘
  final bool fileWritten;

  /// 是否成功调起系统分享 / 浏览器下载
  final bool shared;

  /// 真实文件的绝对路径（仅 io 平台有值）
  final String? path;

  /// 失败原因，仅在两个都失败时有意义
  final String? error;

  const ExportResult({
    required this.fileWritten,
    required this.shared,
    this.path,
    this.error,
  });

  /// 至少有一条路走通了
  bool get ok => fileWritten || shared;

  /// 文件名（从路径里取最后一段）
  String get fileName {
    final p = path;
    if (p == null || p.isEmpty) return '';
    final i = p.lastIndexOf(RegExp(r'[\\/]'));
    return i < 0 ? p : p.substring(i + 1);
  }
}
