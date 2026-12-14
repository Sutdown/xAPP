import 'package:flutter/services.dart' show Clipboard, ClipboardData;

// Web 编译时用不到 dart:io，所以按平台分文件；默认拿 web 版，能拿到 dart:io 时换成 io 版。
import 'export/export_types.dart';
import 'export/export_web.dart' if (dart.library.io) 'export/export_io.dart' as impl;

export 'export/export_types.dart';

/// 把一个文本文件导出出去。
///
/// - Android：真的写入磁盘（`.../files/exports/<fileName>`），再调系统分享；
/// - Web：交给浏览器下载；
/// - 两条都失败时，退化成复制到剪贴板，保证内容不丢。
Future<ExportResult> exportTextFile(
  String content,
  String fileName, {
  String mimeType = 'text/markdown',
  String subject = 'Trace',
}) async {
  final r = await impl.saveAndShare(
    content,
    fileName,
    mimeType: mimeType,
    subject: subject,
  );
  if (!r.ok) {
    try {
      await Clipboard.setData(ClipboardData(text: content));
    } catch (_) {
      // 剪贴板都失败就没办法了，交给调用方报错
    }
  }
  return r;
}
