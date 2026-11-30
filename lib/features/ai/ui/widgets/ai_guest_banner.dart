import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_guest_quota_controller.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_limits.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_guest_gate.dart';

/// Mehmon uchun: qolgan savollar (chiziqchalar bilan) va "Ro'yxatdan
/// o'tish"; savollar tugagan bo'lsa — kirish kartasi.
class AiGuestBanner extends ConsumerWidget {
  const AiGuestBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    ref.watch(aiGuestQuotaProvider);
    final quota = ref.read(aiGuestQuotaProvider.notifier);
    if (quota.exhausted) return const AiGuestGate();
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const IconTile(icon: AppIcons.person, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: Text(
                    l.aiGuestRemaining(quota.remaining),
                    style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500, height: 1.35),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < AiLimits.guestQuestions; i++)
                      Container(
                        width: 18,
                        height: 5,
                        margin: const EdgeInsetsDirectional.only(end: 4),
                        decoration: BoxDecoration(
                          color: i < quota.remaining ? cs.primary : cs.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(
                          onPressed: () => context.go(Routes.register),
                          child: Text(l.aiGuestRegister, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
