import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';

/// "Mening so'rovlarim" filtri: hammasi / faol / yakunlangan (bekor
/// qilingan va muddati o'tganlar bilan — Buyurtmalardagi kabi).
enum UrgentFilter {
  all,
  active,
  done;

  /// So'rov shu filtrga kiradimi (bosqich — [UrgentRequest.stage]).
  bool matches(UrgentRequest r) => switch (this) {
    UrgentFilter.all => true,
    UrgentFilter.active => r.stage == UrgentStage.active,
    UrgentFilter.done => r.stage != UrgentStage.active,
  };

  String label(AppLocalizations l) => switch (this) {
    UrgentFilter.all => l.urgentFilterAll,
    UrgentFilter.active => l.urgentFilterActive,
    UrgentFilter.done => l.urgentFilterDone,
  };
}

/// Filtr (2026-11-20 qayta dizayni, "Bitta sahifa"): Buyurtmalardagi
/// tasdiqlangan filtr — umumiy [CapsuleFilterBar]: uchta alohida kapsula,
/// tanlangani to'liq ko'k, oq yozuv; qolgani — oq, ingichka chegara; nom
/// yonida son ([counts]). Tor joyda avval kapsulalar ichidagi bo'sh joy
/// kichrayadi, shunda ham sig'masa keyingi qatorga o'tadi — hech narsa
/// kesilmaydi va shrift kichraymaydi. Bosiladigan joy ≥ 48 pt.
class UrgentFilterBar extends StatelessWidget {
  const UrgentFilterBar({super.key, required this.value, required this.onChanged, this.counts});

  final UrgentFilter value;
  final ValueChanged<UrgentFilter> onChanged;

  /// Har filtrdagi so'rovlar soni (null — sonsiz).
  final Map<UrgentFilter, int>? counts;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return CapsuleFilterBar<UrgentFilter>(
      value: value,
      onChanged: onChanged,
      items: [for (final f in UrgentFilter.values) CapsuleFilter(value: f, label: f.label(l), count: counts?[f])],
    );
  }
}
