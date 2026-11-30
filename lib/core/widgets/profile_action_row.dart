import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';

/// [ProfileActionRow] dagi bitta tugma.
class ProfileAction {
  const ProfileAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.key,
    this.busy = false,
    this.semanticLabel,
  });

  final IconData icon;

  /// Qisqa nom (bir qatorda).
  final String label;

  /// null — nofaol (kulrang).
  final VoidCallback? onTap;
  final Key? key;

  /// So'rov ketmoqda: belgi o'rnida aylana, bosilmaydi.
  final bool busy;

  /// Ekran o'quvchi uchun to'liq nom (masalan "Ziddiyatni tekshirish"); null — [label].
  final String? semanticLabel;
}

/// Profil tugmalari — Telegram'dagidek (2026-11-28): teng enli oq kartalar, tepada ko'k belgi, ostida nom.
/// Hamma nom bir xil o'lchamda — sig'masa birgalikda kichrayadi (bittasi kichik bo'lib qolmaydi), kesilmaydi.
/// Bosilganda karta biroz kichrayadi va yengil tebranadi. Balandligi ≥ 48 pt (62). Suhbatdosh profili va
/// mijoz kartasi.
class ProfileActionRow extends StatelessWidget {
  const ProfileActionRow({super.key, required this.actions, this.gap = 8});

  final List<ProfileAction> actions;
  final double gap;

  /// Karta foni: yorug'da oq, qorong'ida biroz ochroq yuza.
  static Color cardColor(ThemeData theme) =>
      theme.brightness == Brightness.dark ? theme.colorScheme.surfaceContainerHigh : theme.colorScheme.surface;

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, c) {
        final n = actions.length;
        final each = (c.maxWidth - gap * (n - 1)) / n;
        final base = DefaultTextStyle.of(context).style
            .merge(theme.textTheme.labelMedium)
            .copyWith(fontWeight: FontWeight.w600);
        // Eng uzun nom sig'adigan umumiy o'lcham (≥ 0,7; undan keyin har biri o'zi kichrayadi).
        var k = 1.0;
        final painter = TextPainter(
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        );
        for (final a in actions) {
          painter
            ..text = TextSpan(text: a.label, style: base)
            ..layout();
          final room = each - 10;
          if (painter.width > room && painter.width > 0) k = math.min(k, room / painter.width);
        }
        painter.dispose();
        k = math.max(k, 0.7);
        final style = base.copyWith(fontSize: (base.fontSize ?? 12) * k);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, a) in actions.indexed) ...[
              if (i > 0) SizedBox(width: gap),
              Expanded(
                child: _Tile(key: a.key, action: a, style: style),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.action, required this.style});

  final ProfileAction action;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final a = action;
    final on = a.onTap != null && !a.busy;
    final color = a.onTap == null ? cs.onSurfaceVariant.withValues(alpha: 0.5) : cs.primary;
    return Semantics(
      button: true,
      enabled: on,
      label: a.semanticLabel ?? a.label,
      excludeSemantics: true,
      child: PressScale(
        enabled: on,
        child: Material(
          color: ProfileActionRow.cardColor(theme),
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: on
                ? () {
                    unawaited(HapticFeedback.selectionClick());
                    a.onTap!();
                  }
                : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 62),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 9),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox.square(
                      dimension: 24,
                      child: a.busy
                          ? Padding(
                              padding: const EdgeInsets.all(3),
                              child: CircularProgressIndicator(strokeWidth: 2, color: color),
                            )
                          : Icon(a.icon, size: 24, color: color),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(a.label, maxLines: 1, softWrap: false, style: style.copyWith(color: color)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
