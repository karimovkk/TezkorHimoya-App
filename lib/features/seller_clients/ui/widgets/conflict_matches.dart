import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/conflict_result.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_labels.dart';

/// To'qnashuv mosliklari ro'yxati (ko'pi bilan [ConflictResult.shownLimit]
/// ta; qolgani — "Yana N ta moslik"): har qatorda fonsiz qalqon belgisi
/// (ko'k — qizil emas), nomi (ish, raqami yoki bazadagi yozuv) va sababi
/// ilova matni bilan. [onOpen] berilsa va [canOpen] ruxsat bersa — qator
/// bosiladi ("›"). Chegarasiz: o'rab turgan karta yoki oyna beradi.
class ConflictMatches extends StatelessWidget {
  const ConflictMatches({super.key, required this.result, this.canOpen, this.onOpen});

  final ConflictResult result;

  /// Shu moslikni ochish mumkinmi (ish sahifasi yopiq bo'lishi mumkin).
  final bool Function(ConflictMatch m)? canOpen;

  /// Moslikni ochish (ish yoki mijoz kartasi); null — qatorlar bosilmaydi.
  final ValueChanged<ConflictMatch>? onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final shown = result.matches.take(ConflictResult.shownLimit).toList();
    final more = result.matches.length - shown.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, m) in shown.indexed) ...[
          if (i > 0) Divider(height: 1, thickness: 1, indent: 44, color: cs.outlineVariant.withValues(alpha: 0.6)),
          _MatchRow(
            title: ClientLabels.matchTitle(l, m),
            reason: ClientLabels.reason(l, m.reason),
            onTap: onOpen != null && (canOpen?.call(m) ?? true) ? () => onOpen!(m) : null,
          ),
        ],
        if (more > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(44, 6, 0, 2),
            child: Text(
              l.sellerClientsConflictMore(more),
              style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
      ],
    );
  }
}

class _MatchRow extends StatelessWidget {
  const _MatchRow({required this.title, required this.reason, this.onTap});

  final String title;
  final String reason;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Qalqon — shriftdagi belgi (rasm variantida tepada begona chiziq bor).
            SizedBox.square(dimension: 32, child: Icon(AppIcons.shieldWarning, size: 24, color: cs.primary)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(reason, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.3)),
                ],
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
    return MergeSemantics(
      child: onTap == null
          ? row
          : Semantics(
              button: true,
              child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(12), child: row),
            ),
    );
  }
}
