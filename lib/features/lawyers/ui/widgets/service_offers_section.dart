import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';

import 'package:tezkor_himoya_app/features/lawyers/logic/service_offers.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/service_offer_tile.dart';

/// Xizmat sahifasining pastki bo'limi (mutaxassis tanlanmagan): "Bu xizmatni
/// ko'rsatadigan mutaxassislar" va birinchi [maxShown] tasi (backend
/// tavsiyasi tartibida); "Hammasi" (ko'proq bo'lsa — soni bilan: "Hammasi
/// (5)") — shu xizmat bo'yicha mutaxassislar ro'yxati ([onAll]). Taklif yo'q
/// bo'lsa — bo'lim ko'rsatilmaydi.
///
/// Son sarlavhada emas: tor ekranda u yolg'iz oxirgi qatorga tushib qolardi.
class ServiceOffersSection extends StatelessWidget {
  const ServiceOffersSection({super.key, required this.offers, required this.onAll, required this.onOpen});

  final List<ServiceOffer> offers;
  final VoidCallback onAll;
  final ValueChanged<ServiceOffer> onOpen;

  static const maxShown = 3;

  @override
  Widget build(BuildContext context) {
    if (offers.isEmpty) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final shown = offers.take(maxShown).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: l.lawyersServiceOffersTitle,
          actionLabel: offers.length > maxShown ? '${l.commonAll} (${offers.length})' : l.commonAll,
          onAction: onAll,
          balanced: true,
          actionMinHeight: 48,
        ),
        for (var i = 0; i < shown.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          ServiceOfferTile(
            key: ValueKey('service-offer-${shown[i].seller.userId}'),
            offer: shown[i],
            onTap: () => onOpen(shown[i]),
          ),
        ],
      ],
    );
  }
}
