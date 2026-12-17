import 'package:material_ui/material_ui.dart';

import 'exporter.dart';
import 'fmt.dart';
import 'store.dart';

/// 全 App 唯一的导出入口：记录页底部、侧栏「导出备份」、设置里的导出都走这里。
///
/// 导出的是整个小本子：我 / 种下 / 记录 / 生长，一份 Markdown 文件。
/// 选择 Markdown 而不是 JSON：纯文本最轻，手机自带查看器、备忘录、网盘都能直接打开，
/// 也方便再粘到别处；备份的意义是有空翻一翻，不是锁进一个只有程序能读的壳里。
Future<void> exportAllContent(BuildContext context, Store store) async {
  final entries = store.entries.length;
  final todos = store.todos.length;
  final skills = store.skills.length;
  if (entries == 0 && todos == 0 && skills == 0) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('本子还是空的，先写点什么再打包吧'), duration: Duration(seconds: 2)),
    );
    return;
  }

  final md = store.exportMarkdown();
  final name = 'trace-${fmtDate(DateTime.now())}.md';
  final r = await exportTextFile(md, name, subject: 'Trace · 我的小本子');
  if (!context.mounted) return;

  final summary = '记录 $entries · 待办 $todos · 生长 $skills';
  final msg = r.fileWritten
      ? '打包好啦：$name（$summary），在分享面板里选「保存到文件」'
      : r.shared
          ? '开始下载啦：$name（$summary）'
          : '打包没成功，全部内容已经放进剪贴板啦';
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(msg), duration: const Duration(seconds: 3)),
  );
}
