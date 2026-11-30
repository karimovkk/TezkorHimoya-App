import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/backend_label.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/public_achievement.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyer_achievements_controller.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_labels.dart';

/// Tasdiqlangan kasbiy yutuqlar (guruhlangan karta): kubok belgisi, bosqich
/// yoki natija, kategoriya va yil, ommaviy izoh, "Tezkor Himoya tasdiqlagan".
/// Bo'sh yoki xato bo'lsa — ko'rsatilmaydi.
///
/// Bosqich/natija nomi faqat backend yorlig'idan (kod ko'rsatilmaydi).
class AchievementsSection extends ConsumerWidget {
  const AchievementsSection({super.key, required this.sellerUserId, this.padding = EdgeInsets.zero});

  final String sellerUserId;

  /// Bo'lim ko'rinsagina qo'llanadigan tashqi oraliq.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final state = ref.watch(lawyerAchievementsProvider(sellerUserId)).value;
    if (state == null || state.items.isEmpty) return const SizedBox.shrink();

    String category(PublicAchievement a) {
      if (a.categoryTitle.isEmpty) return '';
      final name = categoryName(l, title: a.categoryTitle);
      return serverText(context, name);
    }

    Widget row(PublicAchievement a) {
      // Backend yorlig'i: tarjimasi (kirillda — `uz_cyrl`), bo'lmasa o'girilgan `label`.
      String label(BackendLabel? x) => x == null ? '' : serverI18n(context, x.i18n, x.label);
      final stage = a.stage.isNotEmpty ? label(a.stageLabel) : '';
      final result = a.result.isNotEmpty ? label(a.resultLabel) : '';
      final title = stage.isNotEmpty ? stage : result;
      final sub = [
        if (stage.isNotEmpty && result.isNotEmpty) result,
        category(a),
        if (a.year != null && a.year! > 0) '${a.year!.round()}',
      ].where((x) => x.isNotEmpty).join(' · ');
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const IconTile(icon: AppIcons.trophy, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title.isNotEmpty ? title : sub, style: theme.textTheme.titleSmall),
                  if (title.isNotEmpty && sub.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(sub, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                  ],
                  if (a.publicDescription.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      a.publicDescription,
                      style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurface, height: 1.4),
                    ),
                  ],
                  if (a.verified) ...[
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(AppIcons.shieldCheck, size: 15, color: cs.primary),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            a.verifiedAt != null
                                ? l.lawyersAchievementsVerifiedOn(formatDate(a.verifiedAt))
                                : l.lawyersAchievementsVerified,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: cs.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(title: l.lawyersAchievementsTitle),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < state.items.length; i++) ...[
                  if (i > 0) Divider(height: 1, indent: 68, color: cs.outlineVariant.withValues(alpha: 0.7)),
                  row(state.items[i]),
                ],
                if (state.hasMore) ...[
                  Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.7)),
                  SizedBox(
                    height: 48,
                    child: Center(
                      child: state.loadingMore
                          ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : TextButton(
                              onPressed: () async {
                                try {
                                  await ref.read(lawyerAchievementsProvider(sellerUserId).notifier).loadMore();
                                } catch (e) {
                                  if (context.mounted) showErrorSnack(context, e);
                                }
                              },
                              child: Text(l.lawyersShowMore),
                            ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
