import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_home_header.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/decision_card.dart';

/// Bosh sahifadagi "Yangi buyurtmalar · N / Barchasi" — faqat javob
/// kutilganda (v3 "A"): BITTA karta ([AnswerQueue.headline]: javob berish
/// mumkinlarining muddati eng yaqini; javob berilgani natijasi bilan
/// `answeredGrace` davomida turadi, muddati o'tgani chiqmaydi). Son —
/// "Buyurtmalar" nishoni va "Yangi · N" bilan bitta manba
/// ([pendingAnswerCountProvider]). "Barchasi" — Buyurtmalar tabi, "Yangi"
/// filtri.
class SellerHomeNewOrders extends ConsumerWidget {
  const SellerHomeNewOrders({super.key, required this.item});

  final AnswerItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final count = ref.watch(pendingAnswerCountProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SellerHomeHeader(
          title: l.sellerCabinetNewOrders,
          count: count,
          onAll: () => openRoute(context, Routes.sellerRequestsAt(Routes.sectionNew)),
        ),
        DecisionCard(
          key: ValueKey('seller-home-new-${item.id}'),
          item: item,
          // Muddat shu kartada tugadi: kabinet (nishon, Live Activity) va
          // buyurtmalar qayta o'qiladi — navbatdagisi ko'rinadi. Xato jim.
          onExpired: () {
            ref.read(sessionProvider.notifier).reloadSellerAccess().ignore();
            ref.read(sellerOrdersProvider.notifier).refresh().ignore();
          },
        ),
      ],
    );
  }
}
