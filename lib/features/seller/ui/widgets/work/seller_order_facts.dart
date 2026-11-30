import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/person_name.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_phase.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/service_runtime_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/client_phone_text.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_fact_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_labels.dart';

/// "Buyurtma tafsilotlari" kapsulasining ichi: mijoz va uning telefoni
/// (PhoneGate: faqat yashirilgan ko'rinishda; tasdiqgacha — "Buyurtma
/// tasdiqlangach ochiladi", yashirilgan — "Yashirilgan"), paket, bog'lanish
/// usuli va tezligi (bo'lmasa — qulay vaqt), bajarish muddati va sanalar.
/// Bo'sh qatorlar chizilmaydi.
///
/// Bajarish muddati buyurtmada bo'lmasa — xizmat sozlamasidan
/// (`runtime-configuration`).
///
/// Web: `components/marketplace/order/OrderFacts.tsx`, `phone.ts`.
class SellerOrderFacts extends ConsumerWidget {
  const SellerOrderFacts({super.key, required this.order});

  final SellerOrder order;

  /// Kapsula ostidagi qisqa qiymat: paket · bog'lanish · tezlik.
  static String summary(BuildContext context, SellerOrder o) {
    final l = AppLocalizations.of(context);
    return [
      if (o.packageTitle.isNotEmpty) serverText(context, o.packageTitle),
      if (o.preferredChannel.isNotEmpty) WorkLabels.channel(l, o.preferredChannel),
      if (o.contactSpeedLabel.isNotEmpty) serverText(context, o.contactSpeedLabel),
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final o = order;
    final phase = marketPhaseOf(o);
    final runtime = o.duration == null ? ref.watch(orderRuntimeProvider(o.id)).value : null;
    final duration = WorkLabels.duration(l, o.duration ?? runtime?.duration);
    final startsHint = o.startedAt == null && (phase == MarketPhase.pending || phase == MarketPhase.ready);
    final phone = ClientPhoneText.textOf(l, phone: o.clientPhone, gate: o.clientPhoneGate, cleared: o.cleared);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SellerFactRow(label: l.sellerWorkFactClient, value: personName(o.clientName)),
        SellerFactRow(label: l.sellerWorkFactPhone, value: phone),
        SellerFactRow(label: l.sellerWorkFactPackage, value: serverText(context, o.packageTitle)),
        SellerFactRow(
          label: l.sellerWorkFactChannel,
          value: o.preferredChannel.isEmpty ? '' : WorkLabels.channel(l, o.preferredChannel),
        ),
        SellerFactRow(label: l.sellerWorkFactContactSpeed, value: serverText(context, o.contactSpeedLabel)),
        if (o.contactSpeedLabel.isEmpty) SellerFactRow(label: l.sellerWorkFactTime, value: o.preferredTime),
        SellerFactRow(
          label: l.sellerWorkFactDuration,
          value: duration.isEmpty ? '' : (startsHint ? '$duration\n${l.sellerWorkDurationStarts}' : duration),
        ),
        SellerFactRow(label: l.sellerWorkFactOrdered, value: formatDateTime(o.createdAt)),
        SellerFactRow(label: l.sellerWorkFactStarted, value: formatDateTime(o.startedAt)),
        SellerFactRow(label: l.sellerWorkFactDue, value: formatDateTime(o.expectedCompletedAt)),
        SellerFactRow(label: l.sellerWorkFactCompleted, value: formatDateTime(o.completedAt)),
      ],
    );
  }
}
