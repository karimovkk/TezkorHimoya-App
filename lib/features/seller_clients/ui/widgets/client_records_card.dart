import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

/// Kartadagi bitta yozuv qatori (ish, buyurtma, hujjat, tarix).
@immutable
class ClientRecordRow {
  const ClientRecordRow({required this.key, required this.icon, required this.title, this.subtitle = '', this.onTap});

  /// Qatorning kaliti (testlar uchun ham).
  final String key;
  final IconData icon;
  final String title;
  final String subtitle;

  /// null — faqat ko'rish (bosilmaydi, "›" yo'q).
  final VoidCallback? onTap;
}

/// Bo'lim yozuvlari bitta oq kartada, qatorlar orasida ingichka chiziq:
/// chapda fonsiz belgi, nomi (qalin, o'raladi) va ostida holat · sana;
/// ochiladigan qatorda "›". Bo'sh bo'lsa — [empty] matni. Qator ≥ 56 pt.
/// [framed] = false — kartasiz (ochiladigan kapsula ichida).
class ClientRecordsCard extends StatelessWidget {
  const ClientRecordsCard({super.key, required this.rows, required this.empty, this.framed = true});

  final List<ClientRecordRow> rows;
  final String empty;
  final bool framed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    if (rows.isEmpty) {
      final text = Text(empty, style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant));
      return framed ? AppCard(key: const ValueKey('client-records-empty'), child: text) : text;
    }
    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, r) in rows.indexed) ...[
          if (i > 0)
            Divider(height: 1, thickness: 1, indent: framed ? 60 : 46, color: cs.outlineVariant.withValues(alpha: 0.6)),
          _Row(key: ValueKey('client-record-${r.key}'), row: r, inset: framed ? 14 : 0),
        ],
      ],
    );
    return framed ? AppCard(padding: EdgeInsets.zero, child: list) : list;
  }
}

class _Row extends StatelessWidget {
  const _Row({super.key, required this.row, this.inset = 14});

  final ClientRecordRow row;

  /// Chap chetdagi joy (kartada — 14, kapsula ichida — 0).
  final double inset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final r = row;
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(inset, 10, 12, 10),
        child: Row(
          children: [
            IconTile(icon: r.icon, size: 34),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Uzun so'z (ish raqami, tor ekran, katta matn) bo'linmaydi — shrift biroz kichrayadi.
                  FitText(
                    r.title,
                    minScale: 0.6,
                    style: theme.textTheme.bodyLarge!.copyWith(fontWeight: FontWeight.w600, height: 1.3),
                  ),
                  if (r.subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    FitText(
                      r.subtitle,
                      minScale: 0.6,
                      style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.3),
                    ),
                  ],
                ],
              ),
            ),
            if (r.onTap != null) ...[
              const SizedBox(width: 6),
              Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
            ],
          ],
        ),
      ),
    );
    return MergeSemantics(
      child: r.onTap == null
          ? content
          : Semantics(
              button: true,
              child: InkWell(onTap: r.onTap, child: content),
            ),
    );
  }
}
