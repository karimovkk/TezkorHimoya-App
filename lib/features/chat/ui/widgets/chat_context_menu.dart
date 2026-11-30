import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

/// Menyu bandi.
class ChatMenuAction<T> {
  const ChatMenuAction({required this.value, required this.label, required this.icon, this.danger = false});

  final T value;
  final String label;
  final IconData icon;
  final bool danger;
}

/// Telegram'dagi bosib turish menyusi (2026-11-26, egasi: "Telegram'dagidek"): tebranish, orqa
/// fon xiralashadi, bosilgan element o'z joyida biroz kattalashib "ko'tariladi", ostida (joy
/// bo'lmasa — ustida) yumaloq menyu prujina bilan ochiladi. Tashqariga bosish yoki "orqaga" —
/// yopiladi. "Harakatni kamaytirish"da darhol.
///
/// [anchor] — bosilgan elementning kaliti (o'lchami va joyi shundan olinadi); [preview] — uning
/// nusxasi (odatda o'sha vidjet). [alignEnd] — menyu o'ng chetga (o'z xabarim).
/// Tanlangan band qiymati qaytadi (yopilsa — null).
Future<T?> showChatContextMenu<T>(
  BuildContext context, {
  required GlobalKey anchor,
  required Widget preview,
  required List<ChatMenuAction<T>> actions,
  bool alignEnd = false,
  Widget? header,
}) async {
  final box = anchor.currentContext?.findRenderObject() as RenderBox?;
  if (box == null || !box.attached) return null;
  final rect = box.localToGlobal(Offset.zero) & box.size;
  HapticFeedback.mediumImpact();
  return Navigator.of(context, rootNavigator: true).push<T>(
    PageRouteBuilder<T>(
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      transitionDuration: motionDurationOf(context, const Duration(milliseconds: 320)),
      reverseTransitionDuration: motionDurationOf(context, const Duration(milliseconds: 200)),
      pageBuilder: (_, animation, _) => _MenuPage<T>(
        animation: animation,
        rect: rect,
        preview: preview,
        actions: actions,
        alignEnd: alignEnd,
        header: header,
      ),
    ),
  );
}

class _MenuPage<T> extends StatelessWidget {
  const _MenuPage({
    required this.animation,
    required this.rect,
    required this.preview,
    required this.actions,
    required this.alignEnd,
    this.header,
  });

  final Animation<double> animation;
  final Rect rect;
  final Widget preview;
  final List<ChatMenuAction<T>> actions;
  final bool alignEnd;
  final Widget? header;

  static const menuWidth = 250.0;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    final width = math.min(menuWidth * scale, size.width - 32);
    final reduce = reduceMotionOf(context);
    final curve = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    final spring = CurvedAnimation(parent: animation, curve: Curves.easeOutBack, reverseCurve: Curves.easeInCubic);

    return Stack(
      children: [
        // Xira parda.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).pop(),
            child: AnimatedBuilder(
              animation: curve,
              builder: (context, _) {
                final t = curve.value;
                final dark = Theme.of(context).brightness == Brightness.dark;
                final tint = (dark ? Colors.black : const Color(0xFF1C1C20)).withValues(alpha: 0.28 * t);
                if (reduce || t == 0) return ColoredBox(color: tint);
                return BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14 * t, sigmaY: 14 * t),
                  child: ColoredBox(color: tint),
                );
              },
            ),
          ),
        ),
        // Ko'tarilgan element va menyu: menyu avval o'lchanadi, keyin joylanadi (band ikki qatorga
        // tushsa ham ekrandan chiqmaydi).
        Positioned.fill(
          child: AnimatedBuilder(
            animation: curve,
            builder: (context, _) => CustomMultiChildLayout(
              delegate: _MenuLayout(
                rect: rect,
                t: curve.value,
                alignEnd: alignEnd,
                padding: media.padding,
                menuWidth: width,
              ),
              children: [
                LayoutId(
                  id: _MenuLayout.previewId,
                  child: IgnorePointer(
                    child: Transform.scale(
                      scale: reduce ? 1 : 1 + 0.025 * Curves.easeOut.transform(curve.value),
                      alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
                      child: ClipRect(
                        child: OverflowBox(
                          alignment: Alignment.bottomCenter,
                          minHeight: rect.height,
                          maxHeight: rect.height,
                          child: SizedBox(width: rect.width, height: rect.height, child: preview),
                        ),
                      ),
                    ),
                  ),
                ),
                LayoutId(
                  id: _MenuLayout.menuId,
                  child: Opacity(
                    opacity: curve.value.clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: reduce ? 1 : 0.86 + 0.14 * spring.value,
                      alignment: Alignment(alignEnd ? 1 : -1, -1),
                      child: _MenuCard<T>(actions: actions, header: header),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Joylashuv: menyu element ostida; sig'masa — element tepaga suriladi; tepada ham joy bo'lmasa
/// (juda uzun xabar) — elementning ko'rinadigan qismi qisqaradi. [t] — ochilish (0…1).
class _MenuLayout extends MultiChildLayoutDelegate {
  _MenuLayout({
    required this.rect,
    required this.t,
    required this.alignEnd,
    required this.padding,
    required this.menuWidth,
  });

  static const previewId = 'preview';
  static const menuId = 'menu';
  static const gap = 10.0;

  final Rect rect;
  final double t;
  final bool alignEnd;
  final EdgeInsets padding;
  final double menuWidth;

  @override
  void performLayout(Size size) {
    final menu = layoutChild(menuId, BoxConstraints.tightFor(width: menuWidth));
    final top = padding.top + 8;
    final bottom = size.height - padding.bottom - 8;
    final previewHeight = math.max(48.0, math.min(rect.height, bottom - top - menu.height - gap));
    var itemTop = rect.top;
    if (itemTop + previewHeight + gap + menu.height > bottom) itemTop = bottom - menu.height - gap - previewHeight;
    itemTop = math.max(top, itemTop);
    final shownTop = rect.top + (itemTop - rect.top) * t;
    layoutChild(previewId, BoxConstraints.tightFor(width: rect.width, height: previewHeight));
    positionChild(previewId, Offset(rect.left, shownTop));
    final maxLeft = math.max(16.0, size.width - menuWidth - 16);
    final double left = (alignEnd ? rect.right - menuWidth : rect.left).clamp(16.0, maxLeft);
    final menuTop = math.min(itemTop + previewHeight + gap, bottom - menu.height);
    positionChild(menuId, Offset(left, math.max(top, menuTop)));
  }

  @override
  bool shouldRelayout(_MenuLayout old) =>
      old.t != t ||
      old.rect != rect ||
      old.alignEnd != alignEnd ||
      old.padding != padding ||
      old.menuWidth != menuWidth;
}

class _MenuCard<T> extends StatelessWidget {
  const _MenuCard({required this.actions, this.header});

  final List<ChatMenuAction<T>> actions;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final divider = Divider(height: 0.6, thickness: 0.6, color: cs.outlineVariant.withValues(alpha: 0.6));
    return Material(
      color: dark ? cs.surfaceContainerHigh : cs.surface,
      elevation: 0,
      shadowColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.16), blurRadius: 24, offset: const Offset(0, 8)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (header != null) ...[header!, divider],
            for (final (i, a) in actions.indexed) ...[
              if (i > 0) divider,
              InkWell(
                key: ValueKey('chat-menu-${a.value}'),
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.of(context).pop(a.value);
                },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            a.label,
                            style: theme.textTheme.bodyLarge?.copyWith(color: a.danger ? cs.error : cs.onSurface),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Icon(a.icon, size: 22, color: a.danger ? cs.error : cs.onSurface),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
