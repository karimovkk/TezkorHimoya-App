import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

/// Surilganda chiqadigan tugma.
class ChatSwipeAction {
  const ChatSwipeAction({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}

/// Telegram'dagi suhbat qatorini surish (2026-11-26): chapga — [end] tugmalari o'ng chetdan
/// chiqadi (ovozsiz, o'chirish, arxiv), o'ngga — [start] tugmalari chap chetdan (o'qilgan,
/// qadash). Yarmidan ko'p surilsa ochiq qoladi; oxirigacha tortib qo'yib yuborilsa — chetdagi
/// tugma o'zi bajariladi (tebranish bilan). Bir vaqtda bitta qator ochiq ([openRow]). Ekranning
/// chap chetidan boshlangan surish ilovaning "orqaga" ishorasiga qoldiriladi. Ekran o'quvchida —
/// shu amallar `customSemanticsActions` bilan. "Harakatni kamaytirish"da qaytish darhol.
class ChatSwipeActions extends StatefulWidget {
  const ChatSwipeActions({
    super.key,
    required this.child,
    this.start = const [],
    this.end = const [],
    this.enabled = true,
  });

  final Widget child;
  final List<ChatSwipeAction> start;
  final List<ChatSwipeAction> end;
  final bool enabled;

  /// Hozir ochiq qator (boshqasi ochilsa — bu yopiladi).
  static final openRow = ValueNotifier<Object?>(null);

  static const buttonWidth = 74.0;
  static const edgeGuard = 24.0;

  @override
  State<ChatSwipeActions> createState() => _ChatSwipeActionsState();
}

class _ChatSwipeActionsState extends State<ChatSwipeActions> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, lowerBound: -1e4, upperBound: 1e4, value: 0);
  bool _tracking = false;
  bool _armed = false;
  double _width = 0;

  double get _startMax => widget.start.length * ChatSwipeActions.buttonWidth;
  double get _endMax => widget.end.length * ChatSwipeActions.buttonWidth;

  @override
  void initState() {
    super.initState();
    ChatSwipeActions.openRow.addListener(_onOther);
  }

  @override
  void dispose() {
    ChatSwipeActions.openRow.removeListener(_onOther);
    if (ChatSwipeActions.openRow.value == this) ChatSwipeActions.openRow.value = null;
    _c.dispose();
    super.dispose();
  }

  void _onOther() {
    if (ChatSwipeActions.openRow.value != this && _c.value != 0 && !_tracking) _animateTo(0);
  }

  void _animateTo(double target) {
    if (reduceMotionOf(context)) {
      _c.value = target;
      return;
    }
    _c.animateTo(target, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
  }

  void close() {
    if (ChatSwipeActions.openRow.value == this) ChatSwipeActions.openRow.value = null;
    _animateTo(0);
  }

  void _onStart(DragStartDetails d) {
    // Chap chetdan boshlangan surish — iPhone "orqaga" ishorasi uchun.
    _tracking = d.localPosition.dx > ChatSwipeActions.edgeGuard || _c.value != 0;
    _armed = false;
    if (_tracking) {
      _c.stop();
      ChatSwipeActions.openRow.value = this;
    }
  }

  /// Ochiq tugmalardan keyingi qarshilik: barmoqning yarmi.
  double _resist(double v, double max) => v.abs() <= max ? v : v.sign * (max + (v.abs() - max) * 0.55);

  void _onUpdate(DragUpdateDetails d) {
    if (!_tracking) return;
    var v = _c.value + d.primaryDelta!;
    if (widget.start.isEmpty) v = math.min(0, v);
    if (widget.end.isEmpty) v = math.max(0, v);
    v = v.clamp(-_width, _width);
    _c.value = v;
    final full = _width * 0.62;
    final armed = v.abs() > full;
    if (armed != _armed) {
      _armed = armed;
      HapticFeedback.selectionClick();
      setState(() {});
    }
  }

  void _onEnd(DragEndDetails d) {
    if (!_tracking) return;
    _tracking = false;
    final v = _c.value;
    final vel = d.primaryVelocity ?? 0;
    if (_armed) {
      final action = v > 0 ? widget.start.first : widget.end.last;
      HapticFeedback.mediumImpact();
      _armed = false;
      close();
      action.onTap();
      return;
    }
    final max = v > 0 ? _startMax : _endMax;
    final open = v.abs() > max / 2 || (vel.abs() > 600 && vel.sign == v.sign);
    final closing = vel.abs() > 600 && vel.sign != v.sign;
    if (open && !closing) {
      _animateTo(v.sign * max);
    } else {
      close();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || (widget.start.isEmpty && widget.end.isEmpty)) return widget.child;
    final all = [...widget.start, ...widget.end];
    return Semantics(
      customSemanticsActions: {for (final a in all) CustomSemanticsAction(label: a.label): a.onTap},
      child: LayoutBuilder(
        builder: (context, box) {
          _width = box.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: _onStart,
            onHorizontalDragUpdate: _onUpdate,
            onHorizontalDragEnd: _onEnd,
            onHorizontalDragCancel: () {
              _tracking = false;
              close();
            },
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, child) {
                final v = _c.value;
                return Stack(
                  children: [
                    if (v > 0) Positioned.fill(child: _buttons(widget.start, v, leading: true)),
                    if (v < 0) Positioned.fill(child: _buttons(widget.end, -v, leading: false)),
                    Transform.translate(offset: Offset(_resist(v, v > 0 ? _startMax : _endMax), 0), child: child),
                  ],
                );
              },
              child: Listener(
                // Ochiq qatorga bosish — avval yopadi.
                onPointerDown: (_) {
                  if (_c.value != 0 && !_tracking) close();
                },
                child: widget.child,
              ),
            ),
          );
        },
      ),
    );
  }

  /// Tugmalar qator ortida: surilgan masofaga teng bo'linadi; oxirigacha tortilganda chetdagisi
  /// butun joyni egallaydi.
  Widget _buttons(List<ChatSwipeAction> actions, double extent, {required bool leading}) {
    final ordered = leading ? actions : actions.reversed.toList();
    final edge = leading ? actions.first : actions.last;
    return Align(
      alignment: leading ? Alignment.centerLeft : Alignment.centerRight,
      child: SizedBox(
        width: math.min(extent, _width),
        // Tugmalar eni animatsiya paytida yig'indisi joydan oshishi mumkin — kesiladi, toshmaydi.
        child: ClipRect(
          child: OverflowBox(
            alignment: leading ? Alignment.centerLeft : Alignment.centerRight,
            maxWidth: double.infinity,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              textDirection: leading ? TextDirection.ltr : TextDirection.rtl,
              children: [
                for (final a in ordered)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    width: _armed
                        ? (a == edge ? math.min(extent, _width) : 0)
                        : math.min(extent, _width) / ordered.length,
                    child: _Button(
                      action: a,
                      onTap: () {
                        close();
                        a.onTap();
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Button extends StatelessWidget {
  const _Button({required this.action, required this.onTap});

  final ChatSwipeAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: action.color,
      child: InkWell(
        key: ValueKey('chat-swipe-${action.id}'),
        onTap: onTap,
        child: ClipRect(
          child: OverflowBox(
            maxWidth: ChatSwipeActions.buttonWidth,
            minWidth: ChatSwipeActions.buttonWidth,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(action.icon, size: 24, color: Colors.white),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      action.label,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
