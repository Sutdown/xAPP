import 'dart:convert';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

import 'export_types.dart';

/// Web 预览：网页不能直接写本地磁盘，交给浏览器下载。
///
/// share_plus 的 web 实现会在分享不可用时创建一个 `<a download>` 触发下载，
/// 所以这里的语义是「已经交给浏览器」，而不是「已经落盘」。
Future<ExportResult> saveAndShare(
  String content,
  String fileName, {
  String mimeType = 'text/markdown',
  String subject = 'Trace',
}) async {
  final bytes = Uint8List.fromList(utf8.encode(content));
  try {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, name: fileName, mimeType: mimeType)],
        fileNameOverrides: [fileName],
        subject: subject,
        downloadFallbackEnabled: true,
      ),
    );
    return const ExportResult(fileWritten: false, shared: true);
  } catch (e) {
    return ExportResult(fileWritten: false, shared: false, error: e.toString());
  }
}
