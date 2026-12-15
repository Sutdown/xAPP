import 'package:material_ui/material_ui.dart';

import '../fmt.dart';
import '../prince/art.dart';
import '../prince/icon.dart';
import '../prince/theme.dart';
import '../store.dart';

/// 展开后的记录页：一整页纸用来写，不再挤在 46px 高的药丸里。
///
/// 记录页顶部那条药丸输入框保留给一句话的随手记；想多写几句时点右边的
/// 展开图标进来。这里正文直接排在纸面上（不套输入框），字号放大到 17、
/// 行高 1.95，底部是分类选择与保存键，跟着键盘一起上移。
class ComposePage extends StatefulWidget {
  final Store store;
  final String initialTag;
  final String initialText;

  const ComposePage({
    super.key,
    required this.store,
    required this.initialTag,
    this.initialText = '',
  });

  @override
  State<ComposePage> createState() => _ComposePageState();
}

class _ComposePageState extends State<ComposePage> {
  late final TextEditingController _ctrl;
  final _focus = FocusNode();
  late String _tag;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialText);
    _tag = widget.initialTag;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  String get _activeTag =>
      widget.store.tags.contains(_tag) ? _tag : widget.store.tags.first;

  void _save() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('纸还是白的，写一句再收好'), duration: Duration(seconds: 2)),
      );
      return;
    }
    widget.store.addEntry(text, _activeTag);
    Navigator.of(context).pop(true);
  }

  String _weekName(DateTime d) {
    const names = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    return names[(d.weekday - 1).clamp(0, 6)];
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final top = MediaQuery.of(context).padding.top;

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final tags = widget.store.tags;
        final canSave = _ctrl.text.trim().isNotEmpty;
        return Scaffold(
          backgroundColor: P.paper,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 顶栏：返回 + 标题 + 此刻时间
              Padding(
                padding: EdgeInsets.fromLTRB(6, top + 6, 20, 6),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).maybePop(),
                      behavior: HitTestBehavior.opaque,
                      child: const Padding(
                        padding: EdgeInsets.all(10),
                        child: PrinceIcon(PrinceGlyph.back, size: 19, color: P.ink2, stroke: 1.5),
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Text(
                      '写一会儿',
                      style: TextStyle(
                        fontSize: 13,
                        color: P.ink2,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${_weekName(now)} · ${fmtTime(now)}',
                      style: const TextStyle(fontSize: 11, color: P.hint, letterSpacing: 0.4),
                    ),
                    const SizedBox(width: 8),
                    const PrinceArt(PrinceArt.shootingStar, height: 17),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: SizedBox(height: 1, child: ColoredBox(color: P.line)),
              ),
              // 写作区：直接写在纸上，随内容自然增高
              Expanded(
                child: Stack(
                  children: [
                    // 纸页右上角浮着一朵小云：写东西时像在天空下摊开一张纸
                    const Positioned(
                      top: 14,
                      right: 12,
                      child: IgnorePointer(
                        child: Opacity(opacity: 0.75, child: PrinceArt(PrinceArt.cloud, height: 22)),
                      ),
                    ),
                    const Positioned(
                      top: 40,
                      right: 74,
                      child: IgnorePointer(
                        child: PrinceStar(size: 6, color: Color(0xFFE8CB94)),
                      ),
                    ),
                    SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                      child: TextField(
                        controller: _ctrl,
                        focusNode: _focus,
                        maxLines: null,
                        keyboardType: TextInputType.multiline,
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(
                          fontSize: 17,
                          color: P.ink,
                          height: 1.95,
                          letterSpacing: 0.2,
                        ),
                        cursorColor: P.brown,
                        cursorWidth: 2,
                        decoration: InputDecoration(
                          hintText: '写下此刻…',
                          hintStyle: const TextStyle(
                            fontSize: 17,
                            color: P.hint,
                            height: 1.95,
                            letterSpacing: 0.2,
                          ),
                          border: InputBorder.none,
                          isCollapsed: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // 底部分类 + 保存：贴在键盘上方
              Container(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: P.line)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Text(
                          '记到',
                          style: TextStyle(
                            fontSize: 11,
                            color: P.brown,
                            letterSpacing: 1.6,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final t in tags)
                                  GestureDetector(
                                    onTap: () => setState(() => _tag = t),
                                    behavior: HitTestBehavior.opaque,
                                    child: Padding(
                                      padding: const EdgeInsets.only(right: 14),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            t,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              letterSpacing: 0.4,
                                              color: t == _activeTag ? P.brown : P.ink2,
                                              fontWeight: t == _activeTag
                                                  ? FontWeight.w600
                                                  : FontWeight.w400,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          AnimatedContainer(
                                            duration: const Duration(milliseconds: 160),
                                            curve: Curves.easeOut,
                                            width: t == _activeTag ? 14 : 0,
                                            height: 2,
                                            color: P.brown,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: _save,
                      behavior: HitTestBehavior.opaque,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        height: 46,
                        decoration: BoxDecoration(
                          color: canSave ? P.brown : P.brownSoft,
                        ),
                        child: Center(
                          child: Text(
                            '记下',
                            style: TextStyle(
                              fontSize: 14,
                              color: canSave ? Colors.white : P.brown,
                              letterSpacing: 2,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
