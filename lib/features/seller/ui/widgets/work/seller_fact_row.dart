import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// "Nom — qiymat" qatori (kapsulalar ichida; mijozdagi buyurtma sahifasi
/// qatori tilida). Nom va qiymat bir qatorga sig'sa — yonma-yon (qiymat
/// o'ngda); sig'masa (uzun izoh, tor ekran, katta matn) — nom ustida, qiymat
/// ostida to'liq kenglikda. Bo'sh qiymat — qator chizilmaydi. Hech narsa
/// kesilmaydi.
class SellerFactRow extends StatelessWidget {
  const SellerFactRow({super.key, required this.label, required this.value, this.emphasize = false});

  final String label;
  final String value;

  /// Asosiy qiymat: kattaroq va qalin.
  final bool emphasize;

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final strong = emphasize
        ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)
        : theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: LayoutBuilder(
        builder: (context, c) {
          final scaler = MediaQuery.textScalerOf(context);
          final direction = Directionality.of(context);
          double width(String s, TextStyle? st) {
            final p = TextPainter(
              text: TextSpan(text: s, style: st),
              textDirection: direction,
              textScaler: scaler,
              maxLines: 1,
            )..layout();
            final w = p.width;
            p.dispose();
            return w;
          }

          // Yonma-yon — faqat nom ham, qiymat ham bitta qatorga sig'sa (ko'p qatorli qiymat — ostida).
          final side = !value.contains('\n') && width(label, muted) + _gap + width(value, strong) <= c.maxWidth;
          if (!side) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: muted),
                const SizedBox(height: 4),
                Text(value, style: (emphasize ? strong : theme.textTheme.bodyMedium)?.copyWith(height: 1.4)),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: Text(label, style: muted)),
              const SizedBox(width: _gap),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: math.max(0, c.maxWidth - _gap)),
                child: Text(value, textAlign: TextAlign.end, style: strong),
              ),
            ],
          );
        },
      ),
    );
  }
}
