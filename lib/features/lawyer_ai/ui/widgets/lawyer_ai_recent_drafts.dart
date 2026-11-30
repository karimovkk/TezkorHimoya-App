import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/menu_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_artifact.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/lawyer_ai_labels.dart';

/// "So'nggi qoralamalar" (2026-11-24, mijoz AI sahifasidagi "So'nggi
/// suhbatlar" o'rnida — TH AI suhbatlari saqlanmaydi, tasdiqlab saqlangan
/// qoralamalar saqlanadi): 4 holatda — yuklanmoqda (skelet), xato ("Qayta
/// urinish"), bo'sh (belgili karta) va ro'yxat (eng yangi [limit] tasi;
/// "Barchasi" — "Qoralamalar" sahifasi). Holatlar yumshoq almashadi.
class LawyerAiRecentDrafts extends StatelessWidget {
  const LawyerAiRecentDrafts({super.key, required this.value, required this.onRetry, required this.onOpen});

  final AsyncValue<List<LawyerAiArtifact>> value;
  final VoidCallback onRetry;

  /// "Qoralamalar" sahifasi (qator yoki "Barchasi" bosilganda).
  final VoidCallback onOpen;

  /// Sahifada ko'rsatiladigan qoralamalar soni.
  static const limit = 4;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final Widget body = value.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      loading: () => const _Skeleton(key: ValueKey('loading')),
      error: (e, _) => _Failure(key: const ValueKey('error'), error: e, onRetry: onRetry),
      data: (items) => items.isEmpty
          ? const _Empty(key: ValueKey('empty'))
          : _Rows(key: const ValueKey('data'), items: items.take(limit).toList(), onOpen: onOpen),
    );
    final any = value.value?.isNotEmpty ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: l.lawyerAiRecentDrafts,
          actionLabel: any ? l.lawyerAiSeeAll : null,
          onAction: any ? onOpen : null,
          actionMinHeight: 48,
          // Tor ekranda katta matnda so'z bo'linmasin ("Barchasi" yonida).
          balanced: true,
        ),
        AnimatedSwitcher(
          duration: reduceMotionOf(context) ? Duration.zero : const Duration(milliseconds: 240),
          switchInCurve: Curves.easeOutCubic,
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(a),
              child: child,
            ),
          ),
          layoutBuilder: (current, previous) =>
              Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
          child: body,
        ),
      ],
    );
  }
}

class _Rows extends StatelessWidget {
  const _Rows({super.key, required this.items, required this.onOpen});

  final List<LawyerAiArtifact> items;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => MenuGroup(
    children: [for (final d in items) _DraftRow(key: ValueKey('recent-${d.id}'), draft: d, onTap: onOpen)],
  );
}

/// Qoralama qatori: belgi, nom (to'liq, o'raladi), "tur · vaqt" va "›".
class _DraftRow extends StatelessWidget {
  const _DraftRow({super.key, required this.draft, required this.onTap});

  final LawyerAiArtifact draft;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final d = draft;
    final type = d.type.isEmpty ? '' : LawyerAiLabels.actionType(l, d.type);
    final title = d.title.isNotEmpty
        ? serverText(context, d.title)
        : (type.isNotEmpty ? type : l.lawyerAiDraftsUntitled);
    final meta = [if (type.isNotEmpty && type != title) type, _when(d.at)].where((s) => s.isNotEmpty).join(' · ');
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 12, 12),
          child: Row(
            children: [
              IconTile(icon: LawyerAiLabels.actionIcon(d.type), size: 38),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Nom to'liq (o'raladi); tor ekranda katta matnda uzun so'z bo'linmasin.
                    FitText(title, minScale: 0.6, style: theme.textTheme.titleSmall!.copyWith(height: 1.3)),
                    if (meta.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      FitText(
                        meta,
                        minScale: 0.6,
                        style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(AppIcons.chevronRight, size: 16, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }

  /// Bugun va kecha — soat, keyin — qisqa sana (mijozning "So'nggi suhbatlar"idagidek).
  static String _when(DateTime? at) {
    if (at == null) return '';
    final d = at.toLocal();
    final now = DateTime.now();
    final day = DateTime(d.year, d.month, d.day);
    final today = DateTime(now.year, now.month, now.day);
    if (!day.isBefore(today.subtract(const Duration(days: 1)))) return formatTime(d);
    return d.year == now.year ? DateFormat('dd.MM').format(d) : formatDate(d);
  }
}

/// Hali qoralama yo'q: jonli belgi, sarlavha va izoh (belgili karta — yolg'iz matn emas).
class _Empty extends StatelessWidget {
  const _Empty({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
      child: Column(
        children: [
          const IconBadge(icon: AppIcons.duoDocument, size: 60, motion: StateMotion.float),
          const SizedBox(height: 4),
          Text(l.lawyerAiDraftsEmpty, textAlign: TextAlign.center, style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            l.lawyerAiDraftsEmptyHint,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
          ),
        ],
      ),
    );
  }
}

/// Qoralamalarni o'qib bo'lmadi: sabab va "Qayta urinish" (savol berish ishlayveradi).
class _Failure extends StatelessWidget {
  const _Failure({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final offline = error is ApiError && (error as ApiError).isNetwork;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(
                icon: offline ? AppIcons.offline : AppIcons.warning,
                size: 38,
                color: offline ? cs.onSurfaceVariant : cs.error,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    offline ? l.commonOffline : errorText(context, error),
                    style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
                  ),
                ),
              ),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: onRetry,
              icon: const Icon(AppIcons.refresh, size: 18),
              label: Text(l.commonRetry),
            ),
          ),
        ],
      ),
    );
  }
}

/// Yuklanmoqda: qatorlar shaklidagi skelet.
class _Skeleton extends StatelessWidget {
  const _Skeleton({super.key});

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (var i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Skeleton(width: 38, height: 38, radius: 11),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Skeleton(width: i == 1 ? 140 : 190, height: 13),
                      const SizedBox(height: 8),
                      Skeleton(width: i == 2 ? 90 : 120, height: 11),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
