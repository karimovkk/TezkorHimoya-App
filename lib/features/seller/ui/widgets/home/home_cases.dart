import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_home.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_case.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/inline_error.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_home_header.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_order_row.dart';

/// "Jarayondagi ishlar · N / Barchasi": Buyurtmalar tabining "Faol" ro'yxati
/// bilan BITTA qoida ([sellerHomeCasesProvider]) — o'sha tartibda birinchi
/// uchtasi. 2026-11-28 (egasi: kartalar yoqmadi — oddiy va sodda): bitta oq
/// karta, har ish — bitta qator ([SellerOrderRow]: mijoz avatari, xizmat nomi,
/// "Mijoz · holat" — holat "Faol" ro'yxatidagi qator nomi bilan bir xil
/// ([sellerCaseLine]), ostida ingichka 4 bo'lakli yo'l chizig'i); bosilsa —
/// buyurtma sahifasi (amallar o'sha yerda). Katta qadam doiralari va tugma
/// yo'q. Son — ro'yxat to'liq yuklanganda ("Faol · N" bilan bir xil).
/// "Barchasi" — Buyurtmalar tabi, "Faol" filtri. Yuklanayotganda — skelet, xatoda — "Qayta urinish", ish
/// yo'q bo'lsa — mijozdagi bo'sh karta uslubi: yangi advokatga "Xizmatlarimni
/// ochish" (xizmatlari mijozlarga ko'rinib turganini tekshirsin); javob
/// kutayotgan yangi buyurtma bo'lsa ([waiting]) — tugmasiz qisqa izoh.
class SellerHomeCases extends ConsumerWidget {
  const SellerHomeCases({super.key, this.waiting = false});

  /// Tepada javob kutayotgan yangi buyurtma bor.
  final bool waiting;

  /// Bosh sahifada ko'rsatiladigan ishlar soni.
  static const shown = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(sellerHomeCasesProvider);
    final session = ref.watch(sessionProvider);
    final value = async.value;
    final cases = value?.cases ?? const <SellerOrderCase>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SellerHomeHeader(
          title: l.sellerHomeInProgress,
          count: value != null && value.complete ? cases.length : 0,
          onAll: cases.isNotEmpty ? () => openRoute(context, Routes.sellerRequestsAt(Routes.sectionActive)) : null,
        ),
        async.when(
          skipLoadingOnRefresh: true,
          skipLoadingOnReload: true,
          loading: () => const _CaseSkeleton(),
          error: (e, _) => AppCard(
            child: InlineError(error: e, onRetry: () => ref.invalidate(sellerOrdersProvider)),
          ),
          data: (v) => v.cases.isEmpty
              ? _NoCases(waiting: waiting)
              : Column(
                  key: const ValueKey('seller-home-cases'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, c) in v.cases.take(shown).indexed)
                      SellerOrderRow(
                        key: ValueKey('seller-home-case-${c.order.id}'),
                        c: c,
                        viewer: session.user?.id ?? '',
                        first: i == 0,
                        last: i == v.cases.take(shown).length - 1,
                        onTap: () => openRoute(context, Routes.sellerOrder(c.order.id)),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Ish yo'q: mijozdagi bo'sh karta bilan bir xil tuzilma — jonli belgi,
/// sarlavha, bir qator izoh va (yangi advokatga) bitta och tugma.
class _NoCases extends StatelessWidget {
  const _NoCases({required this.waiting});

  final bool waiting;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const IconBadge(icon: AppIcons.ordersNav, size: 48),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Uzun so'z (kirill, tor ekran, katta matn) bo'linmaydi — shrift biroz kichrayadi.
                FitText(l.sellerHomeEmptyTitle, style: theme.textTheme.titleSmall!, minScale: 0.8),
                const SizedBox(height: 2),
                FitText(
                  waiting ? l.sellerHomeEmptyWaitingText : l.sellerHomeEmptyText,
                  style: theme.textTheme.bodySmall!.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  minScale: 0.8,
                ),
                if (!waiting) ...[
                  const SizedBox(height: 8),
                  FilledButton(
                    style: AppButton.tonalStyle(context, minimumSize: const Size(0, 40)),
                    onPressed: () => openRoute(context, Routes.services),
                    // Uzun so'z (kirill, katta matn) sig'magudek bo'lsa — shrift biroz kichrayadi.
                    child: FitText(
                      l.sellerHomeEmptyCta,
                      style: const TextStyle(),
                      textAlign: TextAlign.center,
                      minScale: 0.5,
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

/// Yuklanish: qator shaklida (avatar, nom, holat, chiziq).
class _CaseSkeleton extends StatelessWidget {
  const _CaseSkeleton();

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      children: [
        for (var i = 0; i < 2; i++) ...[
          if (i > 0) const SizedBox(height: 18),
          const Row(
            children: [
              Skeleton(width: 40, height: 40, radius: 20),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Skeleton(width: 190, height: 15),
                    SizedBox(height: 7),
                    Skeleton(width: 130),
                    SizedBox(height: 9),
                    Skeleton(height: 4, radius: 2),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    ),
  );
}
