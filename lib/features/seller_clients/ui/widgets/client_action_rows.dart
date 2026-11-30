import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

/// Kartadagi bitta amal qatori ([ClientActionRows]).
@immutable
class ClientActionRow {
  const ClientActionRow({
    required this.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle = '',
    this.busy = false,
  });

  /// Qatorning kaliti (testlar uchun ham).
  final Key key;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  /// Amal bajarilmoqda — "›" o'rnida aylana.
  final bool busy;
}

/// Mijoz kartasidagi amallar bitta oq kartada (chat, fayllar, hujjat so'rash,
/// ziddiyat tekshiruvi): chapda fonsiz glif, nom (qalin) va ostida qisqa
/// izoh, o'ngda "›"; qatorlar orasida ichkaridan chiziq. Qator ≥ 56 pt,
/// hech narsa "…" bilan kesilmaydi.
class ClientActionRows extends StatelessWidget {
  const ClientActionRows({super.key, required this.rows});

  final List<ClientActionRow> rows;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, r) in rows.indexed) ...[
            if (i > 0) Divider(height: 1, thickness: 0.6, indent: 56, color: cs.outlineVariant),
            _Row(key: r.key, row: r),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({super.key, required this.row});

  final ClientActionRow row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final r = row;
    final tap = r.busy ? null : r.onTap;
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 12, 10),
        child: Row(
          children: [
            TintedGlyph(icon: r.icon, size: 26),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Uzun so'z (tor ekran, katta matn) bo'linmaydi — shrift biroz kichrayadi.
                  FitText(
                    r.title,
                    minScale: 0.6,
                    style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600, height: 1.3),
                  ),
                  if (r.subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    FitText(
                      r.subtitle,
                      minScale: 0.6,
                      style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (r.busy)
              SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: cs.primary))
            else
              Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
          ],
        ),
      ),
    );
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: PressScale(
          enabled: tap != null,
          child: InkWell(onTap: tap, child: content),
        ),
      ),
    );
  }
}
