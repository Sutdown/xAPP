import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../fmt.dart';
import '../models.dart';
import '../prince/art.dart';
import '../prince/icon.dart';
import '../prince/swipe.dart';
import '../prince/theme.dart';
import '../settings.dart';
import '../store.dart';
import '../theme.dart';

/// 种下（过去）
///
/// 和记录页的区别是"承诺 vs 想法"：记录写完就算完，待办只有做完没做完两态。
/// 所以这里不按时间轴排，整页就是一张清单 —— 未完成在上、白卡承载；
/// 已完成的整块沉到下面、换成米黄卡并压淡，用颜色区分"还欠着的"和"已经了结的"。
class TodoPage extends StatefulWidget {
  final Store store;
  const TodoPage({super.key, required this.store});

  @override
  State<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends State<TodoPage> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();

  /// 当前左滑打开的那一行（保证同一时刻只开一条）
  String? _openId;

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _add() {
    final t = _ctrl.text.trim();
    if (t.isEmpty) return;
    widget.store.addTodo(t);
    _ctrl.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final open = widget.store.todos.where((e) => !e.done).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final done = widget.store.todos.where((e) => e.done).toList()
          ..sort((a, b) =>
              (b.doneAt ?? b.createdAt).compareTo(a.doneAt ?? a.createdAt));

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            _head(open.length, hasAny: open.isNotEmpty || done.isNotEmpty),
            _compose(),
            const SizedBox(height: 20),
            if (open.isEmpty && done.isEmpty)
              _empty()
            else ...[
              if (open.isEmpty)
                _allDoneNote()
              else
                ...open.map((t) => _row(t)),
              if (done.isNotEmpty) ...[
                const SizedBox(height: 26),
                _doneHead(done.length),
                const SizedBox(height: 6),
                ...done.map((t) => _row(t)),
              ],
            ],
          ],
        );
      },
    );
  }

  // ---------- 页头 ----------

  /// 页头右侧的玫瑰：罩子里的那朵花，也是「种下」这件事的来处 ——
  /// 答应过自己的事，和每天浇灌的那朵花是同一种照料。
  /// 原来长在生长页的月卡上，现在挪到这里，生长页只留页头的星球。
  Widget _head(int open, {bool hasAny = true}) {
    final hint = !hasAny ? '还没种下' : (open == 0 ? '都做完啦' : '还剩 $open 件没打勾');
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('种下', style: T.h2),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(hint, style: T.note),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                const Text(
                  '答应过自己的事，都种在这里',
                  style: TextStyle(fontSize: 12, color: P.ink2, letterSpacing: 0.3),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // 罩子里的玫瑰：答应自己的事，像每天照看的这朵花
          const Padding(
            padding: EdgeInsets.only(right: 2, bottom: 2),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                PrinceArt(PrinceArt.domeRose, height: 62),
                Positioned(
                  top: -1,
                  left: 1,
                  child: PrinceStar(size: 7, color: Color(0xFFEBCB93)),
                ),
                Positioned(
                  top: 20,
                  right: -3,
                  child: PrinceStar(size: 5, color: Color(0xFFE3B7B4)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _doneHead(int n) {
    return Row(
      children: [
        Text(
          '打过勾的 · $n',
          style: const TextStyle(fontSize: 11.5, color: P.ink2, letterSpacing: 0.5),
        ),
        const SizedBox(width: 12),
        Expanded(child: Container(height: 1, color: P.line2)),
        const SizedBox(width: 12),
        GestureDetector(
          onTap: () => widget.store.clearDoneTodos(),
          behavior: HitTestBehavior.opaque,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Text(
              '清空',
              style: TextStyle(fontSize: 11, color: P.hint, letterSpacing: 0.3),
            ),
          ),
        ),
      ],
    );
  }

  // ---------- 输入 ----------

  Widget _compose() {
    return Container(
      padding: const EdgeInsets.only(left: 2),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: P.line2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _ctrl,
              focusNode: _focus,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _add(),
              style: const TextStyle(fontSize: 14, color: P.ink, height: 1.5),
              decoration: const InputDecoration(
                hintText: '接下来想做点什么呢…',
                hintStyle: TextStyle(fontSize: 13.5, color: P.hint),
                border: InputBorder.none,
                isCollapsed: true,
                contentPadding: EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _add,
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 34,
              height: 34,
              color: P.brown,
              child: const Center(
                child: PrinceIcon(PrinceGlyph.plus, size: 16, color: Colors.white, stroke: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- 清单 ----------

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// 日期说人话：今天 / 昨天 / 年内 M/D / 跨年 YYYY/M/D
  String _dayWord(DateTime t) {
    final now = DateTime.now();
    if (_sameDay(t, now)) return '今天';
    if (_sameDay(t, now.subtract(const Duration(days: 1)))) return '昨天';
    if (t.year == now.year) return '${t.month}/${t.day}';
    return '${t.year}/${t.month}/${t.day}';
  }

  /// 两个时间都写出来：什么时候记下的，什么时候勾掉的。
  /// 同一天完成只留时刻 —— 同一个日期说两遍没有信息量。
  Widget _timeLine(Todo t) {
    final c = t.createdAt;
    final d = t.doneAt;
    final parts = <String>['种于 ${_dayWord(c)} ${fmtTime(c)}'];
    if (t.done && d != null) {
      final sameDay = _sameDay(c, d);
      parts.add('收了 ${sameDay ? '' : '${_dayWord(d)} '}${fmtTime(d)}');
    }
    return Text(
      parts.join(' · '),
      style: const TextStyle(fontSize: 11, color: P.hint, letterSpacing: 0.2),
    );
  }

  /// 一行 = 勾选圈 + 正文 + 时间旁注。
  ///
  /// 不再套卡：整块白卡 + 左侧缩进的分割线是「设置列表」的语法，
  /// 清单要的是一列直接印在纸上的行。左滑露出编辑 / 删除，
  /// 点行本身仍是勾掉 —— 那是这个页面最高频的动作。
  Widget _row(Todo t) {
    return SwipeRow(
      open: _openId == t.id,
      onOpen: () => setState(() => _openId = t.id),
      onClose: () => setState(() => _openId = null),
      onTap: () {
        // 勾掉是这一页的主动作，给一下手感 —— 设置里能关
        if (appSettings.haptics) HapticFeedback.selectionClick();
        widget.store.toggleTodo(t.id);
      },
      background: P.paper,
      actions: [
        SwipeAction(
          label: '编辑',
          background: P.brownSoft,
          foreground: P.brown,
          onTap: () {
            setState(() => _openId = null);
            _edit(t);
          },
        ),
        SwipeAction(
          label: '删除',
          background: P.roseSoft,
          foreground: P.danger,
          onTap: () {
            setState(() => _openId = null);
            widget.store.removeTodo(t.id);
          },
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(padding: const EdgeInsets.only(top: 1), child: _box(t.done)),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.text,
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.45,
                      color: t.done ? P.ink2 : P.ink,
                      decoration: t.done ? TextDecoration.lineThrough : null,
                      decorationColor: P.faint,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _timeLine(t),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 勾选框：空圈 → 实心暖棕 + 白勾，160ms 过渡，勾掉的瞬间有回馈
  Widget _box(bool done) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? P.brown : Colors.transparent,
        border: Border.all(color: done ? P.brown : P.faint, width: 1.3),
      ),
      child: done
          ? const Center(
              child: PrinceIcon(PrinceGlyph.check, size: 10, color: Colors.white, stroke: 2.4),
            )
          : null,
    );
  }

  Widget _allDoneNote() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          // 全都勾掉时给一顶小王冠，像书页边上盖的一枚小印
          const Stack(
            clipBehavior: Clip.none,
            children: [
              PrinceArt(PrinceArt.crown, height: 46),
              Positioned(
                top: 4,
                left: -14,
                child: PrinceStar(size: 7, color: Color(0xFFEBCB93)),
              ),
              Positioned(
                bottom: 8,
                right: -14,
                child: PrinceStar(size: 5, color: Color(0xFFE3B7B4)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            '手头的小事都摘完啦',
            style: TextStyle(fontSize: 13.5, color: P.ink2, letterSpacing: 0.3),
          ),
          const SizedBox(height: 6),
          const Text(
            '再种一件吧，明天又有新盼头',
            style: TextStyle(fontSize: 11.5, color: P.hint),
          ),
        ],
      ),
    );
  }

  Widget _empty() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 46),
      child: Column(
        children: [
          // 空清单放一只浇水壶：想做的事先种下，慢慢浇
          const Stack(
            clipBehavior: Clip.none,
            children: [
              PrinceArt(PrinceArt.wateringCan, height: 78),
              Positioned(
                top: -2,
                right: -18,
                child: PrinceStar(size: 7, color: Color(0xFFEBCB93)),
              ),
              Positioned(
                bottom: 14,
                left: -18,
                child: PrinceStar(size: 5, color: Color(0xFFE3B7B4)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('小篮子还空着', style: TextStyle(fontSize: 13.5, color: P.ink2)),
          const SizedBox(height: 7),
          const Text(
            '把想做的事先种进来，做完就打个勾',
            style: TextStyle(fontSize: 11.5, color: P.hint),
          ),
        ],
      ),
    );
  }

  // ---------- 编辑 ----------

  Future<void> _edit(Todo t) async {
    final c = TextEditingController(text: t.text);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('编辑待办'),
        content: TextField(
          controller: c,
          autofocus: true,
          minLines: 1,
          maxLines: 4,
          decoration: const InputDecoration(hintText: '要种下什么？'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('保存')),
        ],
      ),
    );
    final v = c.text.trim();
    c.dispose();
    if (ok == true && v.isNotEmpty) widget.store.updateTodo(t.id, v);
  }
}
