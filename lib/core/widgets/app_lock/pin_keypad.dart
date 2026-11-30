import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_panel.dart';

/// Raqamli klaviatura (ko'k panelda): 1–9, pastda chapda biometrik tugma
/// (bo'lsa), o'rtada 0, o'ngda o'chirish (raqam kiritilganda paydo bo'ladi, M4;
/// bosib turilsa — hammasi o'chadi).
///
/// Raqam barmoq tekkanda qabul qilinadi (yengil tebranish bilan). Apparat
/// klaviaturasi ham: 0–9 (yuqori qator va numpad) va Backspace.
class PinKeypad extends StatefulWidget {
  const PinKeypad({
    super.key,
    required this.metrics,
    required this.onDigit,
    required this.onBackspace,
    required this.onClear,
    this.showBackspace = false,
    this.enabled = true,
    this.dim = 1,
    this.bioIcon,
    this.bioLabel,
    this.onBio,
    this.bioEnabled = true,
  });

  final PinPanelMetrics metrics;
  final ValueChanged<int> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final bool showBackspace;

  /// false — raqamlar qabul qilinmaydi (tekshiruv, silkinish, kutish).
  final bool enabled;

  /// Raqamlar shaffofligi (kutishda 0,35, tekshiruvda 0,6).
  final double dim;

  /// Biometrik tugma (null — joy bo'sh).
  final IconData? bioIcon;
  final String? bioLabel;
  final VoidCallback? onBio;

  /// false — 35 % va bosilmaydi (vaqtincha bloklangan).
  final bool bioEnabled;

  @override
  State<PinKeypad> createState() => _PinKeypadState();
}

class _PinKeypadState extends State<PinKeypad> {
  final _focus = FocusNode(debugLabel: 'PinKeypad');

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _digit(int d) {
    if (!widget.enabled) return;
    unawaited(HapticFeedback.selectionClick());
    widget.onDigit(d);
  }

  void _backspace() {
    if (!widget.enabled || !widget.showBackspace) return;
    unawaited(HapticFeedback.selectionClick());
    widget.onBackspace();
  }

  void _clear() {
    if (!widget.enabled || !widget.showBackspace) return;
    unawaited(HapticFeedback.selectionClick());
    widget.onClear();
  }

  static final _digitKeys = <LogicalKeyboardKey, int>{
    LogicalKeyboardKey.digit0: 0,
    LogicalKeyboardKey.digit1: 1,
    LogicalKeyboardKey.digit2: 2,
    LogicalKeyboardKey.digit3: 3,
    LogicalKeyboardKey.digit4: 4,
    LogicalKeyboardKey.digit5: 5,
    LogicalKeyboardKey.digit6: 6,
    LogicalKeyboardKey.digit7: 7,
    LogicalKeyboardKey.digit8: 8,
    LogicalKeyboardKey.digit9: 9,
    LogicalKeyboardKey.numpad0: 0,
    LogicalKeyboardKey.numpad1: 1,
    LogicalKeyboardKey.numpad2: 2,
    LogicalKeyboardKey.numpad3: 3,
    LogicalKeyboardKey.numpad4: 4,
    LogicalKeyboardKey.numpad5: 5,
    LogicalKeyboardKey.numpad6: 6,
    LogicalKeyboardKey.numpad7: 7,
    LogicalKeyboardKey.numpad8: 8,
    LogicalKeyboardKey.numpad9: 9,
  };

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    final d = _digitKeys[e.logicalKey];
    if (d != null) {
      if (widget.enabled) widget.onDigit(d);
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.backspace) {
      if (widget.enabled && widget.showBackspace) widget.onBackspace();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final m = widget.metrics;
    Widget row(PinSlot slot, List<Widget> keys) => PinStagger(
      slot: slot,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < keys.length; i++) ...[if (i > 0) SizedBox(width: m.gh), keys[i]],
        ],
      ),
    );
    Widget digit(int d) =>
        _DigitKey(digit: d, size: m.k, enabled: widget.enabled, dim: widget.dim, onPressed: () => _digit(d));
    final bioIcon = widget.bioIcon;
    final bio = bioIcon == null
        ? SizedBox.square(dimension: m.k)
        : _IconKey(
            icon: bioIcon,
            size: m.k,
            label: widget.bioLabel ?? '',
            enabled: widget.bioEnabled && widget.onBio != null,
            visible: true,
            onPressed: widget.onBio,
          );
    final back = _IconKey(
      icon: AppIcons.backspace,
      size: m.k,
      label: l.commonDelete,
      enabled: widget.enabled,
      visible: widget.showBackspace,
      onPressed: _backspace,
      onLongPress: _clear,
    );
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row(PinSlot.row1, [digit(1), digit(2), digit(3)]),
          SizedBox(height: m.gv),
          row(PinSlot.row2, [digit(4), digit(5), digit(6)]),
          SizedBox(height: m.gv),
          row(PinSlot.row3, [digit(7), digit(8), digit(9)]),
          SizedBox(height: m.gv),
          row(PinSlot.row4, [bio, digit(0), back]),
        ],
      ),
    );
  }
}

/// Raqam tugmasi: oq 12 % doira; bosilganda 30 % va 0,94 (M1). To'lqin yo'q.
class _DigitKey extends StatefulWidget {
  const _DigitKey({
    required this.digit,
    required this.size,
    required this.enabled,
    required this.dim,
    required this.onPressed,
  });

  final int digit;
  final double size;
  final bool enabled;
  final double dim;
  final VoidCallback onPressed;

  @override
  State<_DigitKey> createState() => _DigitKeyState();
}

class _DigitKeyState extends State<_DigitKey> {
  bool _down = false;

  void _press(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  void didUpdateWidget(_DigitKey old) {
    super.didUpdateWidget(old);
    if (!widget.enabled && _down) _down = false;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final reduce = lockReduceMotion(context);
    final k = widget.size;
    final style = (Theme.of(context).textTheme.headlineMedium ?? const TextStyle()).copyWith(
      fontSize: 0.42 * k,
      fontWeight: FontWeight.w500,
      color: cs.onPrimary,
      height: 1,
      letterSpacing: 0,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final duration = reduce ? Duration.zero : (_down ? LockMotion.keyIn : LockMotion.keyOut);
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: '${widget.digit}',
      onTap: widget.enabled ? widget.onPressed : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.enabled
            ? (_) {
                _press(true);
                widget.onPressed();
              }
            : null,
        onTapUp: (_) => _press(false),
        onTapCancel: () => _press(false),
        child: AnimatedOpacity(
          opacity: widget.dim,
          duration: lockDur(context, LockMotion.cooldown),
          curve: Curves.easeOutCubic,
          child: AnimatedScale(
            scale: _down ? 0.94 : 1,
            duration: duration,
            curve: Curves.easeOut,
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOut,
              width: k,
              height: k,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: cs.onPrimary.withValues(alpha: _down ? 0.30 : 0.12),
              ),
              alignment: Alignment.center,
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.2,
                child: Text('${widget.digit}', style: style, textAlign: TextAlign.center),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Belgili tugma (biometrika, o'chirish): fonsiz, 30 pt oq belgi; bosilganda
/// 0,9 va 70 %; o'chiq — 35 %. [visible] false — so'nib, kichrayib yashirinadi (M4).
class _IconKey extends StatefulWidget {
  const _IconKey({
    required this.icon,
    required this.size,
    required this.label,
    required this.enabled,
    required this.visible,
    this.onPressed,
    this.onLongPress,
  });

  final IconData icon;
  final double size;
  final String label;
  final bool enabled;
  final bool visible;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;

  @override
  State<_IconKey> createState() => _IconKeyState();
}

class _IconKeyState extends State<_IconKey> {
  bool _down = false;

  void _press(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final reduce = lockReduceMotion(context);
    final active = widget.enabled && widget.visible && widget.onPressed != null;
    final duration = reduce ? Duration.zero : (_down ? LockMotion.keyIn : LockMotion.keyOut);
    final show = reduce ? Duration.zero : LockMotion.backspace;
    return ExcludeSemantics(
      excluding: !widget.visible,
      child: Semantics(
        button: true,
        enabled: active,
        label: widget.label,
        onTap: active ? widget.onPressed : null,
        onLongPress: active ? widget.onLongPress : null,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: active ? (_) => _press(true) : null,
          onTapUp: active
              ? (_) {
                  _press(false);
                  widget.onPressed?.call();
                }
              : null,
          onTapCancel: () => _press(false),
          onLongPress: active && widget.onLongPress != null
              ? () {
                  _press(false);
                  widget.onLongPress!();
                }
              : null,
          child: SizedBox.square(
            dimension: widget.size,
            child: AnimatedOpacity(
              opacity: !widget.visible ? 0 : (widget.enabled ? (_down ? 0.7 : 1) : 0.35),
              duration: widget.visible ? show : (reduce ? Duration.zero : LockMotion.backspace),
              curve: Curves.easeOutCubic,
              child: AnimatedScale(
                scale: !widget.visible ? 0.85 : (_down ? 0.9 : 1),
                duration: widget.visible && !_down ? show : duration,
                curve: Curves.easeOutCubic,
                child: Icon(widget.icon, size: 30, color: cs.onPrimary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
