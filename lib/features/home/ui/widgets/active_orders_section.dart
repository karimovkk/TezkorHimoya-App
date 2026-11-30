import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/async_view.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/features/home/data/models/home_order.dart';
import 'package:tezkor_himoya_app/features/home/logic/home_providers.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/home_order_card.dart';

/// "Jarayondagi ishlar": eng yangi 2 ta faol buyurtma. Yuklanayotganda —
/// skelet, ish yo'q bo'lsa — ixcham karta va "Mutaxassis topish".
class ActiveOrdersSection extends ConsumerWidget {
  const ActiveOrdersSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final orders = ref.watch(homeActiveOrdersProvider);
    final count = orders.value?.length ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: count > 0 ? '${l.homeWorksTitle} · $count' : l.homeWorksTitle,
          actionLabel: l.homeSeeAll,
          onAction: () => context.go(Routes.orders),
        ),
        AsyncView<List<HomeOrder>>(
          value: orders,
          onRetry: () => ref.invalidate(homeActiveOrdersProvider),
          loading: const AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Skeleton(width: 180, height: 16),
                SizedBox(height: 10),
                Skeleton(width: 120),
                SizedBox(height: 16),
                Skeleton(height: 6),
                SizedBox(height: 12),
                Skeleton(width: 220),
              ],
            ),
          ),
          isEmpty: (list) => list.isEmpty,
          empty: AppCard(
            child: Row(
              children: [
                const IconBadge(icon: AppIcons.ordersNav, size: 48),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.homeWorksEmpty, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 2),
                      Text(
                        l.homeWorksEmptyText,
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        style: AppButton.tonalStyle(context, minimumSize: const Size(0, 40)),
                        onPressed: () => context.go(Routes.lawyersFiltered(view: 'all')),
                        child: Text(l.homeWorksEmptyCta),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          data: (list) => Column(
            children: [
              for (final o in list.take(2)) ...[
                if (o != list.first) const SizedBox(height: 10),
                HomeOrderCard(order: o),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
