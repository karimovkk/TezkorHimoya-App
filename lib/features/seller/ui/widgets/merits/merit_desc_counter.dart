import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

/// Izoh hisoblagichi (web `exp__meter`): ingichka chiziq eng kam uzunlikkacha
/// to'ladi, ostida "Yana kamida N ta belgi" yoki "n / max". Chiziq silliq
/// to'ladi ("Harakatni kamaytirish"da darhol); yetganda ko'k.
class MeritDescCounter extends StatelessWidget {
  const MeritDescCounter({super.key, required this.length, required this.min, required this.max});

  final int length;
  final int min;

  /// 0 — cheklanmagan.
  final int max;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final short = length < min;
    final goal = short ? min : (max > 0 ? max : length);
    final fill = goal <= 0 ? 1.0 : (length / goal).clamp(0.0, 1.0);
    final text = short ? l.sellerMeritsDescLeft(min - length) : (max > 0 ? l.sellerMeritsDescCount(length, max) : '');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: fill),
              duration: motionDurationOf(context, const Duration(milliseconds: 220)),
              builder: (context, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 3,
                color: short ? cs.primary.withValues(alpha: 0.55) : cs.primary,
                backgroundColor: cs.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
          ),
          if (text.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              text,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
