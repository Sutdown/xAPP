import 'package:material_ui/material_ui.dart';

import '../ai_personas.dart';
import '../ai_service.dart';
import '../prince/theme.dart';
import '../store.dart';
import '../theme.dart';

/// AI 陪伴页：人设与上下文都在 [AiService] 里，每次发送重新读取 Store。
class AiPage extends StatefulWidget {
  final Store store;
  const AiPage({super.key, required this.store});

  @override
  State<AiPage> createState() => _AiPageState();
}

class _AiPageState extends State<AiPage> {
  late final List<AiMessage> _messages;
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  bool _busy = false;
  String? _error;
  AiPersona _persona = AiPersona.prince;

  String get _userName {
    final n = widget.store.profile.name.trim();
    return n.isEmpty ? '你' : n;
  }

  @override
  void initState() {
    super.initState();
    _messages = [AiMessage.assistant(_persona.greeting(_userName))];
    AiPrefs.load().then((p) {
      if (!mounted || p == _persona) return;
      setState(() {
        _persona = p;
        _messages[0] = AiMessage.assistant(p.greeting(_userName));
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _busy) return;

    setState(() {
      _messages.add(AiMessage.user(text));
      _ctrl.clear();
      _busy = true;
      _error = null;
    });
    _scrollToBottom();
    FocusScope.of(context).unfocus();

    try {
      final reply = await AiService.chat(
        store: widget.store,
        persona: _persona,
        history: List.unmodifiable(_messages),
      );
      if (!mounted) return;
      setState(() => _messages.add(AiMessage.assistant(reply)));
    } on AiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = '出了点小状况，再试一次吧');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _scrollToBottom();
      }
    }
  }

  void _retry() {
    if (_busy) return;
    AiMessage? last;
    for (var i = _messages.length - 1; i >= 0; i--) {
      if (_messages[i].role == 'user') {
        last = _messages[i];
        break;
      }
    }
    if (last == null) return;
    final prompt = last;
    setState(() {
      _messages.remove(prompt);
      _error = null;
    });
    _ctrl.text = prompt.content;
    _send();
  }

  void _clear() {
    setState(() {
      _messages
        ..clear()
        ..add(AiMessage.assistant(_persona.greeting(_userName)));
      _error = null;
    });
    Future<void>.delayed(const Duration(milliseconds: 50), _scrollToBottom);
  }

  Future<void> _pickPersona() async {
    final picked = await showModalBottomSheet<AiPersona>(
      context: context,
      backgroundColor: P.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: P.line2,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                '换一个陪你的人',
                style: TextStyle(
                  fontSize: 16,
                  color: P.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              for (final p in AiPersona.values) _personaRow(ctx, p),
            ],
          ),
        ),
      ),
    );
    if (picked == null || !mounted || picked == _persona) return;
    setState(() {
      _persona = picked;
      _messages
        ..clear()
        ..add(AiMessage.assistant(picked.greeting(_userName)));
      _error = null;
    });
    await AiPrefs.save(picked);
    _scrollToBottom();
  }

  Widget _personaRow(BuildContext ctx, AiPersona p) {
    final selected = p == _persona;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.pop(ctx, p),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: P.line))),
        child: Row(
          children: [
            // 选项直接显示角色头像 —— 名字只是字，"小王子/玫瑰/小狐狸"长什么样
            // 得让人一眼看见，才算是选了个人
            Container(
              width: 38,
              height: 38,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: P.cream,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? P.brown : P.cardLine,
                  width: selected ? 1.6 : 1,
                ),
              ),
              child: Image.asset(p.avatar, fit: BoxFit.cover),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.label,
                    style: TextStyle(fontSize: 14, color: selected ? P.ink : P.ink2),
                  ),
                  const SizedBox(height: 3),
                  Text(p.subtitle, style: TextStyle(fontSize: 11, color: P.hint)),
                ],
              ),
            ),
            if (selected)
              const Text('正在陪你', style: TextStyle(fontSize: 10, color: P.brown)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        return Column(
          children: [
            _header(),
            const Divider(height: 1, color: P.line),
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                itemCount:
                    _messages.length + (_error != null ? 1 : 0) + (_busy ? 1 : 0),
                itemBuilder: (context, i) {
                  if (i < _messages.length) return _bubble(_messages[i]);
                  if (_error != null) return _errorCard(_error!);
                  return _typing();
                },
              ),
            ),
            _composer(),
          ],
        );
      },
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
      child: Row(
        children: [
          _avatar(46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _persona.label,
                      style: const TextStyle(
                        fontSize: 16,
                        color: P.ink,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // 「换 ›」原本只有 11px 文字那么大，手指基本点不中。
                    // 用 Stack 把点击区往外扩到 ~46×44，同时不改动任何布局尺寸
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                          child: Text(
                            '换 ›',
                            style: TextStyle(fontSize: 11, color: P.brown),
                          ),
                        ),
                        Positioned(
                          left: -14,
                          right: -14,
                          top: -14,
                          bottom: -14,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _pickPersona,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${_persona.subtitle} · ${widget.store.entries.length} 条记录',
                  style: T.note,
                ),
              ],
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _clear,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 2, vertical: 8),
              child: Text('新对话', style: TextStyle(fontSize: 11, color: P.hint)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatar(double size) {
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(color: P.cream, shape: BoxShape.circle),
      // 换人设时头像淡入，不硬切 —— 三张图各有构图，硬切像刷新了页面
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        child: Image.asset(
          _persona.avatar,
          key: ValueKey(_persona),
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  Widget _bubble(AiMessage m) {
    final mine = m.role == 'user';
    return Padding(
      padding: EdgeInsets.only(
        left: mine ? 56 : 0,
        right: mine ? 0 : 56,
        bottom: 16,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!mine) ...[
            _avatar(28),
            const SizedBox(width: 9),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: mine ? P.blueSoft : P.card,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(mine ? 18 : 6),
                  bottomRight: Radius.circular(mine ? 6 : 18),
                ),
                border: mine ? null : Border.all(color: P.cardLine, width: 1),
              ),
              child: Text(m.content, style: T.body),
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorCard(String msg) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          const SizedBox(width: 37),
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: plainCard(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    msg,
                    style: const TextStyle(fontSize: 12.5, color: C.danger, height: 1.6),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _retry,
                    child: const Text(
                      '再试一次',
                      style: TextStyle(
                        fontSize: 11,
                        color: C.ink,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _typing() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          _avatar(28),
          const SizedBox(width: 9),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            decoration: plainCard(),
            child: const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 1.6, color: C.ink),
            ),
          ),
        ],
      ),
    );
  }

  Widget _composer() {
    return Container(
      decoration: const BoxDecoration(
        color: P.card,
        border: Border(top: BorderSide(color: P.cardLine)),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        10 + MediaQuery.of(context).padding.bottom,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13),
              decoration: const BoxDecoration(color: P.blueSoft, borderRadius: pillRadius),
              child: TextField(
                controller: _ctrl,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                style: T.body,
                decoration: InputDecoration(
                  hintText: '和${_persona.label}说点什么…',
                  hintStyle: const TextStyle(fontSize: 14, color: P.hint),
                  border: InputBorder.none,
                  isCollapsed: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _busy ? null : _send,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _busy ? P.faint : P.brown,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text(
                  '↑',
                  style: TextStyle(fontSize: 18, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
