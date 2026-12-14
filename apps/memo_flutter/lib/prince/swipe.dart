import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// 左滑动作按钮
class SwipeAction {
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  const SwipeAction({
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
  });
}

/// 左滑露出按钮的列表行
///
/// 为什么不用 [Dismissible]：它一个方向只能绑一个动作，滑过去就是"删除"，
/// 没法同时给「编辑」和「删除」两个入口。也不用 flutter_slidable ——
/// 一个只露两个按钮的行不值得再挂一个包。
///
/// 谁开谁关交给外面的 [open]，这样同一时刻只会有一行露在外面。
class SwipeRow extends StatefulWidget {
  final Widget child;
  final List<SwipeAction> actions;

  /// 当前是否处于展开状态（由外部统一管理，保证列表里只有一行打开）
  final bool open;
  final VoidCallback onOpen;
  final VoidCallback onClose;

  /// 行本体被点（展开时不会触发，先收起）
  final VoidCallback? onTap;

  /// 行底色，必须是实色 —— 它是盖住后面按钮的那层纸
  final Color background;
  final double actionWidth;

  const SwipeRow({
    super.key,
    required this.child,
    required this.actions,
    required this.open,
    required this.onOpen,
    required this.onClose,
    this.onTap,
    this.background = P.paper,
    this.actionWidth = 68,
  });

  @override
  State<SwipeRow> createState() => _SwipeRowState();
}

class _SwipeRowState extends State<SwipeRow> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  /// 手指按住时的实时位移（像素，负数向左），松手后回到 null 交给动画
  double? _drag;

  double get _extent => widget.actions.isEmpty ? 0 : widget.actions.length * widget.actionWidth;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      value: widget.open ? 1 : 0,
    );
  }

  @override
  void didUpdateWidget(covariant SwipeRow old) {
    super.didUpdateWidget(old);
    if (widget.open != old.open && _drag == null) {
      if (widget.open) {
        _c.forward();
      } else {
        _c.reverse();
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _onUpdate(DragUpdateDetails d) {
    final base = _drag ?? -_c.value * _extent;
    setState(() => _drag = (base + d.delta.dx).clamp(-_extent, 0.0));
  }

  void _onEnd(DragEndDetails d) {
    final cur = _drag ?? -_c.value * _extent;
    final v = d.primaryVelocity ?? 0;
    // 快滑看手势方向，慢滑看过没过一半
    final wantOpen = v < -240 ? true : (v > 240 ? false : cur.abs() > _extent / 2);
    setState(() => _drag = null);
    // 先落到手指松开的位置，再让动画从这里走到端点，避免跳一下
    _c.value = _extent == 0 ? 0 : (cur.abs() / _extent).clamp(0.0, 1.0);
    final same = wantOpen == widget.open;
    if (wantOpen) {
      widget.onOpen();
    } else {
      widget.onClose();
    }
    if (same) {
      if (wantOpen) {
        _c.forward();
      } else {
        _c.reverse();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final offset = _drag ?? -_c.value * _extent;
        final opened = offset < -0.5;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: _extent == 0 ? null : _onUpdate,
          onHorizontalDragEnd: _extent == 0 ? null : _onEnd,
          onTap: () {
            if (opened) {
              widget.onClose();
            } else {
              widget.onTap?.call();
            }
          },
          child: ClipRect(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      for (final a in widget.actions)
                        GestureDetector(
                          onTap: a.onTap,
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            width: widget.actionWidth,
                            color: a.background,
                            alignment: Alignment.center,
                            child: Text(
                              a.label,
                              style: TextStyle(
                                fontSize: 13,
                                letterSpacing: 0.5,
                                color: a.foreground,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Transform.translate(
                  offset: Offset(offset, 0),
                  child: ColoredBox(color: widget.background, child: widget.child),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
