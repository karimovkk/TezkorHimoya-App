import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';

/// Ro'yxat filtri: hammasi / faol (qabul va ish) / yakunlangan (bekor
/// qilinganlar bilan).
enum OrderFilter { all, active, done }

/// Filtr — uchta alohida kapsula (2026-11-20, "Tanish karta"): tanlangani —
/// to'liq ko'k, oq yozuv; qolgani — oq, ingichka chegara. [counts] berilsa
/// (butun ro'yxat yuklanganda), nom yonida son. Hech narsa kesilmaydi va
/// shrift kichraymaydi, gorizontal surish yo'q. Bosiladigan joy ≥ 48 pt.
///
/// Umumiy [CapsuleFilterBar] ustida (2026-11-20 dan core'da). Joy tor bo'lsa
/// (375 pt va sonlar bilan) avval kapsulalar ichidagi bo'sh joy kichrayadi
/// (16 → 12 → 9 pt, [CapsuleFilterBar.defaultPaddings]) — filtr bir qatorda
/// qoladi (2026-11-21 tekshiruvi: doim 16 pt bo'lganda 375 pt'da ikki qatorga
/// bo'linib ketardi); shunda ham sig'masa (tor ekran, katta matn) — keyingi
/// qatorga o'tadi.
class OrderFilterBar extends StatelessWidget {
  const OrderFilterBar({super.key, required this.value, required this.onChanged, this.counts});

  final OrderFilter value;
  final ValueChanged<OrderFilter> onChanged;
  final Map<OrderFilter, int>? counts;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return CapsuleFilterBar<OrderFilter>(
      value: value,
      onChanged: onChanged,
      items: [
        CapsuleFilter(value: OrderFilter.all, label: l.ordersTabAll, count: counts?[OrderFilter.all]),
        CapsuleFilter(value: OrderFilter.active, label: l.ordersTabActive, count: counts?[OrderFilter.active]),
        CapsuleFilter(value: OrderFilter.done, label: l.ordersTabCompleted, count: counts?[OrderFilter.done]),
      ],
    );
  }
}
