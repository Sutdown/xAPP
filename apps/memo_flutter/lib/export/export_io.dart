import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'export_types.dart';

/// Android / iOS：写到磁盘，再把文件交给系统分享。
///
/// 落点选 `Android/data/<包名>/files/exports/`（能拿到外部目录时），
/// 否则退回应用私有文档目录。文件管理器和数据线都能取到那份副本，
/// 也就是说即使分享面板没走通，文件本身也已经在手机里了。
Future<ExportResult> saveAndShare(
  String content,
  String fileName, {
  String mimeType = 'text/markdown',
  String subject = 'Trace',
}) async {
  try {
    Directory base;
    try {
      base = await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
    } catch (_) {
      base = await getApplicationDocumentsDirectory();
    }

    final dir = Directory('${base.path}/exports');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    final file = File('${dir.path}/$fileName');
    await file.writeAsString(content, flush: true);

    var shared = false;
    try {
      final r = await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: mimeType)],
          // XFile 用真实路径时 name 字段会被忽略，文件名靠这里覆盖
          fileNameOverrides: [fileName],
          subject: subject,
        ),
      );
      shared = r.status != ShareResultStatus.unavailable;
    } catch (_) {
      shared = false;
    }

    return ExportResult(fileWritten: true, shared: shared, path: file.path);
  } catch (e) {
    return ExportResult(fileWritten: false, shared: false, error: e.toString());
  }
}
