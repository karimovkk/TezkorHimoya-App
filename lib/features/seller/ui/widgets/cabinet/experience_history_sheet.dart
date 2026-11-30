import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_history.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/experience_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_labels.dart';

/// Tajriba yozuvining tarixi (pastdan ochiladigan oyna, web
/// `ExperienceHistory`): versiyalar va operator qarorlari. Balandligi
/// mazmunga qarab (ko'pi bilan ekranning 85%), ro'yxat uy chizig'i ostidan
/// surilib o'tadi.
Future<void> showExperienceHistory(BuildContext context, {required String id, required String title}) =>
    showActionSheet<void>(
      context,
      padBottom: false,
      builder: (_) => ExperienceHistorySheet(id: id, title: title),
    );

/// Tarix oynasining tarkibi (2026-11-24 oyna qoidasi): tepada jonli glif,
/// sarlavha va yozuv nomi (o'rtada); ostida "Versiyalar" va "Operator
/// qarorlari" — oq kartalarda vaqt chizig'i (belgi holatga mos: ✓, qum soat,
/// qalam, ×; rad etilgani — qizil). Kulrang KATTA HARF sarlavhalar yo'q.
class ExperienceHistorySheet extends ConsumerWidget {
  const ExperienceHistorySheet({super.key, required this.id, required this.title});

  final String id;
  final String title;

  String _decision(AppLocalizations l, String d) => switch (d) {
    'approved' => l.sellerCabinetHistoryApproved,
    'rejected' => l.sellerCabinetHistoryRejected,
    'changes_requested' => l.sellerCabinetHistoryChanges,
    _ => l.sellerCabinetHistoryDecision,
  };

  static IconData _versionIcon(String status) => switch (status) {
    'approved' => AppIcons.successFill,
    'pending_review' => AppIcons.hourglass,
    'rejected' => AppIcons.cancelFill,
    'cancelled' || 'superseded' => AppIcons.history,
    _ => AppIcons.editNote,
  };

  static IconData _decisionIcon(String decision) => switch (decision) {
    'approved' => AppIcons.successFill,
    'rejected' => AppIcons.cancelFill,
    'changes_requested' => AppIcons.editNote,
    _ => AppIcons.hourglass,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final async = ref.watch(experienceHistoryProvider(id));
    final media = MediaQuery.of(context);
    // Ro'yxat oxiri uy chizig'i ustida (klaviatura yo'q bo'lsa).
    final safe = media.viewInsets.bottom > 0 ? 0.0 : media.padding.bottom;
    final listPadding = EdgeInsets.fromLTRB(20, 16, 20, 24 + safe);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.85),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                const IconBadge(icon: AppIcons.history, size: 64),
                const SizedBox(height: 10),
                Semantics(
                  header: true,
                  child: FitText(
                    l.sellerCabinetHistoryTitle,
                    textAlign: TextAlign.center,
                    style: SheetTitle.styleOf(theme),
                  ),
                ),
                if (title.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
          Flexible(
            child: async.when(
              loading: () => ListView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: listPadding,
                children: const [
                  Skeleton(width: 120, height: 18),
                  SizedBox(height: 10),
                  Skeleton(height: 120, radius: 20),
                  SizedBox(height: 22),
                  Skeleton(width: 160, height: 18),
                  SizedBox(height: 10),
                  Skeleton(height: 90, radius: 20),
                ],
              ),
              error: (e, _) => ListView(
                shrinkWrap: true,
                padding: listPadding,
                children: [ErrorView(error: e, onRetry: () => ref.invalidate(experienceHistoryProvider(id)))],
              ),
              data: (h) => ListView(shrinkWrap: true, padding: listPadding, children: _body(context, l, h)),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _body(BuildContext context, AppLocalizations l, ExperienceHistory h) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
      child: Semantics(
        header: true,
        child: Text(text, style: theme.textTheme.titleMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
    );
    Widget empty(String text) => AppCard(child: Text(text, style: muted));
    Widget card(List<_Entry> rows) => AppCard(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Column(
        children: [
          for (final (i, r) in rows.indexed) ...[
            if (i > 0) Divider(height: 1, thickness: 0.6, indent: 34, color: cs.outlineVariant),
            r,
          ],
        ],
      ),
    );
    return [
      heading(l.sellerCabinetHistoryVersions),
      if (h.items.isEmpty)
        empty(l.sellerCabinetHistoryNoVersions)
      else
        card([
          for (final it in h.items)
            _Entry(
              icon: _versionIcon(it.status),
              danger: it.status == 'rejected',
              title: l.sellerCabinetVersionN('${it.version ?? 1}'),
              subtitle: [
                experienceStatusLabel(l, it.status),
                if (it.submittedOn != null) formatDateTime(it.submittedOn),
              ].join(' · '),
            ),
        ]),
      const SizedBox(height: 22),
      heading(l.sellerCabinetHistoryDecisions),
      if (h.reviews.isEmpty)
        empty(l.sellerCabinetHistoryNoDecisions)
      else
        card([
          for (final r in h.reviews)
            _Entry(
              icon: _decisionIcon(r.decision),
              danger: r.decision == 'rejected',
              title: _decision(l, r.decision),
              subtitle: [
                if (r.reviewedAt != null) formatDateTime(r.reviewedAt),
                r.reviewer,
              ].where((s) => s.isNotEmpty).join(' · '),
              note: r.reason,
            ),
        ]),
    ];
  }
}

/// Tarix qatori: holat belgisi (ko'k; rad etilgani — qizil), nom, ostida
/// holat va vaqt, kerak bo'lsa izoh.
class _Entry extends StatelessWidget {
  const _Entry({required this.icon, required this.title, required this.subtitle, this.note = '', this.danger = false});

  final IconData icon;
  final String title;
  final String subtitle;
  final String note;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(icon, size: 22, color: danger ? cs.error : cs.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FitText(title, style: theme.textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w700)),
                  if (subtitle.isNotEmpty)
                    FitText(
                      subtitle,
                      style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                    ),
                  if (note.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    FitText(note, style: theme.textTheme.bodySmall!.copyWith(height: 1.4)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
