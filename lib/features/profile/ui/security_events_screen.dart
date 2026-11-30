import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/async_view.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/activity_entry.dart';
import 'package:tezkor_himoya_app/features/profile/logic/account_log_controller.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/activity_entry_tile.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/profile_page_title.dart';

/// «Xavfsizlik hodisalari» (web `AccountAudit`, `GET /auth/security-events`):
/// yangi qurilma yoki IP'dan kirish, noto'g'ri kod urinishlari, 2FA va parol
/// o'zgarishlari — eng yangisi tepada. IP va qurilma faqat egasiga
/// ko'rinadi (endpoint — o'zingizniki). Xavfsizlik sahifasidan ochiladi
/// (oddiy sahifa, yo'lsiz).
class SecurityEventsScreen extends ConsumerWidget {
  const SecurityEventsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    Future<void> refresh() => ref.refresh(securityEventsProvider.future).then<void>((_) {}, onError: (_) {});
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: ProfilePageTitle(l.profileSecurityEventsTitle)),
      body: RefreshIndicator.adaptive(
        onRefresh: refresh,
        child: AsyncView<List<ActivityEntry>>(
          value: ref.watch(securityEventsProvider),
          onRetry: () => ref.invalidate(securityEventsProvider),
          loading: const AccountLogSkeleton(),
          isEmpty: (list) => list.isEmpty,
          empty: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: EmptyView(
                  icon: AppIcons.duoShieldCheck,
                  title: l.profileSecurityEventsEmpty,
                  message: l.profileSecurityEventsLead,
                ),
              ),
            ),
          ),
          data: (list) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom),
            children: [
              AccountLogNote(text: l.profileSecurityEventsLead),
              const SizedBox(height: 12),
              FadeSlideIn(
                child: AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final (i, e) in list.indexed) ...[
                        if (i > 0) const AccountLogDivider(),
                        ActivityEntryTile(entry: e),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ro'yxat ustidagi izoh: belgi va matn (faqat sizga ko'rinadi).
class AccountLogNote extends StatelessWidget {
  const AccountLogNote({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.4);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(AppIcons.lock, size: 16, color: cs.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(child: Text('$text ${l.profileLogPrivate}', style: muted)),
        ],
      ),
    );
  }
}

/// Qatorlar orasidagi ingichka chiziq (belgi ostidan boshlanadi).
class AccountLogDivider extends StatelessWidget {
  const AccountLogDivider({super.key});

  @override
  Widget build(BuildContext context) => Divider(
    height: 1,
    thickness: 1,
    indent: 64,
    color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.6),
  );
}

/// Yuklanish: qatorlar shaklida skelet.
class AccountLogSkeleton extends StatelessWidget {
  const AccountLogSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
    children: [
      const Skeleton(width: 240, height: 12),
      const SizedBox(height: 16),
      AppCard(
        child: Column(
          children: [
            for (var i = 0; i < 5; i++) ...[
              if (i > 0) const SizedBox(height: 18),
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Skeleton(width: 32, height: 32, radius: 10),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [Skeleton(width: 160), SizedBox(height: 8), Skeleton(width: 220, height: 11)],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    ],
  );
}
