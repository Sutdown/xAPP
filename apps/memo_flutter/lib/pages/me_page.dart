import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../exporter.dart';
import '../fmt.dart';
import '../models.dart';
import '../prince/art.dart';
import '../prince/card.dart';
import '../prince/icon.dart';
import '../prince/theme.dart';
import '../store.dart';
import '../theme.dart';
import '../update_service.dart';

class MePage extends StatelessWidget {
  final Store store;
  const MePage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final p = store.profile;
        final initial = p.name.isEmpty ? '我' : p.name.substring(0, 1);
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            _header(context, p, initial),
            const SizedBox(height: 20),
            _stats(),
            const SizedBox(height: 24),
            const PrinceSection('资料'),
            PrinceCard(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _pair('城市', p.city, '方向', p.field),
                  if (p.site.isNotEmpty) ...[
                    const SizedBox(height: 13),
                    Container(height: 1, color: P.line),
                    const SizedBox(height: 12),
                    _linkRow(context, p.site),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            const PrinceSection('设置'),
            PrinceTile(PrinceGlyph.person, '编辑个人资料', onTap: () => _editProfile(context)),
            PrinceTile(PrinceGlyph.spark, '检查更新', onTap: () => _checkUpdates(context)),
            PrinceTile(PrinceGlyph.download, '导出备份', onTap: () => _export(context)),
            PrinceTile(
              PrinceGlyph.trash,
              '清空数据',
              labelColor: P.danger,
              onTap: () => _reset(context),
            ),
            const SizedBox(height: 36),
            // 页边的星：一颗小行星和它的编号，什么都不用说
            const Center(
              child: Column(
                children: [
                  PrinceArt(PrinceArt.planet, height: 108),
                  SizedBox(height: 6),
                  Text(
                    'B-612',
                    style: TextStyle(
                      fontSize: 10,
                      color: P.faint,
                      letterSpacing: 4,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }

  /// 三个数字：记录 / 天数 / 里程碑。参考图里那排 24 · 7 · 12
  Widget _stats() {
    final days = store.entries.map((e) => '${e.ts.year}-${e.ts.month}-${e.ts.day}').toSet().length;
    final marks = store.skills.fold<int>(0, (n, s) => n + s.breakthroughs);
    return PrinceCard(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Expanded(child: _stat('${store.entries.length}', '记录')),
          Container(width: 1, height: 30, color: P.line),
          Expanded(child: _stat('$days', '天数')),
          Container(width: 1, height: 30, color: P.line),
          Expanded(child: _stat('$marks', '里程碑')),
        ],
      ),
    );
  }

  Widget _stat(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w600,
            height: 1.1,
            color: P.ink,
          ),
        ),
        const SizedBox(height: 5),
        Text(label, style: const TextStyle(fontSize: 11.5, color: P.ink2)),
      ],
    );
  }

  Widget _header(BuildContext context, Profile p, String initial) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => _pickAvatar(context),
          child: _avatar(p, initial),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                p.name.isEmpty ? '—' : p.name,
                style: const TextStyle(fontSize: 18, color: C.ink, letterSpacing: 0.8),
              ),
              if (p.motto.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  p.motto,
                  style: const TextStyle(
                    fontSize: 11,
                    color: C.hint,
                    height: 1.6,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _avatar(Profile p, String initial) {
    final bytes = _decodeAvatar(p.avatar);
    return Container(
      width: 50,
      height: 50,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(color: P.cream, shape: BoxShape.circle),
      child: bytes == null
          ? Center(
              child: Text(
                initial,
                style: const TextStyle(
                  fontSize: 18,
                  color: C.ink,
                  fontWeight: FontWeight.w500,
                ),
              ),
            )
          : Image.memory(
              bytes,
              width: 50,
              height: 50,
              fit: BoxFit.cover,
              gaplessPlayback: true,
            ),
    );
  }

  Uint8List? _decodeAvatar(String raw) {
    if (raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  Widget _pair(String k1, String v1, String k2, String v2) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _kv(k1, v1)),
        Expanded(child: _kv(k2, v2)),
      ],
    );
  }

  Widget _kv(String k, String v) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(k, style: const TextStyle(fontSize: 11, color: C.hint)),
        const SizedBox(height: 4),
        Text(
          v.isEmpty ? '—' : v,
          style: const TextStyle(fontSize: 13, color: C.ink, letterSpacing: 0.2),
        ),
      ],
    );
  }

  Widget _linkRow(BuildContext context, String site) {
    final shown = site.replaceFirst(RegExp(r'^https?://'), '');
    return GestureDetector(
      onTap: () {
        Clipboard.setData(ClipboardData(text: site));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('网址已复制到剪贴板'), duration: Duration(seconds: 2)),
        );
      },
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: [
          const Text('个人网站', style: TextStyle(fontSize: 11, color: P.hint, letterSpacing: 0.4)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              shown,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: P.ink, letterSpacing: 0.2),
            ),
          ),
          const SizedBox(width: 5),
          const Text('↗', style: TextStyle(fontSize: 11, color: P.ink)),
        ],
      ),
    );
  }

  Future<void> _pickAvatar(BuildContext context) async {
    // 已有头像时，先让用户选择是更换还是移除
    if (store.profile.avatar.isNotEmpty) {
      final act = await showModalBottomSheet<String>(
        context: context,
        backgroundColor: P.card,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        builder: (ctx) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: _handleBar()),
              const SizedBox(height: 18),
              GestureDetector(
                onTap: () => Navigator.pop(ctx, 'pick'),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: C.line)),
                  ),
                  child: const Text('从相册选择', style: TextStyle(fontSize: 13.5, color: C.ink)),
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pop(ctx, 'remove'),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  child: const Text('移除头像', style: TextStyle(fontSize: 13.5, color: C.ink2)),
                ),
              ),
            ],
          ),
        ),
      );
      if (act == 'remove') {
        store.setAvatar('');
        return;
      }
      if (act != 'pick') return;
    }

    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      store.setAvatar(base64Encode(bytes));
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('没能打开相册，检查一下权限再试')),
      );
    }
  }

  Future<void> _editProfile(BuildContext context) async {
    final p = store.profile;
    final nameC = TextEditingController(text: p.name);
    final mottoC = TextEditingController(text: p.motto);
    final siteC = TextEditingController(text: p.site);
    final cityC = TextEditingController(text: p.city);
    final fieldC = TextEditingController(text: p.field);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: P.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: _handleBar()),
              const SizedBox(height: 18),
              const Text(
                '编辑个人资料',
                style: TextStyle(fontSize: 16, color: C.ink, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 20),
              _field('名字', nameC),
              _field('座右铭', mottoC),
              _field('个人网站', siteC, hint: 'https://'),
              _field('城市', cityC),
              _field('方向', fieldC),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () {
                  store.updateProfile(p
                    ..name = nameC.text.trim()
                    ..motto = mottoC.text.trim()
                    ..site = siteC.text.trim()
                    ..city = cityC.text.trim()
                    ..field = fieldC.text.trim());
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Container(
                  height: 48,
                  decoration: inkBlock(),
                  child: const Center(
                    child: Text(
                      '保存',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Colors.white,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl, {String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: C.hint, letterSpacing: 0.8)),
          const SizedBox(height: 7),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13),
            decoration: const BoxDecoration(
              color: P.blueSoft,
              borderRadius: cardRadius,
            ),
            child: TextField(
              controller: ctrl,
              style: const TextStyle(fontSize: 14, color: C.ink),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: C.hint, fontSize: 13),
                border: InputBorder.none,
                isCollapsed: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _checkUpdates(BuildContext context) async {
    await UpdateService.checkAndNotify(context, force: true);
  }

  Future<void> _export(BuildContext context) async {
    final name = 'trace-backup-${fmtDate(DateTime.now())}.json';
    final r = await exportTextFile(
      store.exportJson(),
      name,
      mimeType: 'application/json',
      subject: 'Trace 备份',
    );
    if (!context.mounted) return;
    final msg = r.fileWritten
        ? '已生成 $name，在分享面板里选「保存到文件」'
        : r.shared
            ? '已开始下载 $name'
            : '导出失败，备份 JSON 已复制到剪贴板';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 3)),
    );
  }

  Future<void> _reset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清空数据'),
        content: const Text('记录和能力会恢复成初始示例，此操作不可撤销。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('清空')),
        ],
      ),
    );
    if (ok == true) store.resetAll();
  }

  Widget _handleBar() {
    return Container(
      width: 36,
      height: 4,
      decoration: BoxDecoration(color: C.line2, borderRadius: BorderRadius.circular(2)),
    );
  }
}
