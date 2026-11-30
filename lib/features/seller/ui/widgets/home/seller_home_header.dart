import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';

/// Bosh sahifa bo'limi sarlavhasi (mijozdagidek): nom, ixtiyoriy son
/// ("Yangi buyurtmalar · 2") va "Barchasi ›". Tor joyda (katta matn) nom
/// ikki teng qatorga bo'linadi, eng uzun so'z sig'magudek bo'lsa shrift
/// kichrayadi — so'z bo'linmaydi (`SectionHeader.balanced`).
///
/// "Barchasi"ning bosiladigan joyi 48 pt — shuning uchun hamma sarlavha
/// (havolasizi ham) bir xil 48 pt qatorda: bo'limlar orasidagi masofa bir
/// xil qoladi. Qator prototipdagi 32 pt li sarlavhadan [inset] ga baland —
/// bo'lim oldidagi oraliq shuncha kamaytiriladi (ko'rinishi o'zgarmaydi).
class SellerHomeHeader extends StatelessWidget {
  const SellerHomeHeader({super.key, required this.title, this.count = 0, this.onAll});

  final String title;

  /// 0 — son yo'q.
  final int count;

  /// "Barchasi" bosilganda; null — havolasiz.
  final VoidCallback? onAll;

  /// Sarlavha qatorining yuqoridagi ortiqcha bo'yi (48 − 32) / 2.
  static const inset = 8.0;

  static const _row = 48.0;

  @override
  Widget build(BuildContext context) {
    // Son oxirgi so'zga bo'linmas bo'shliq bilan yopishadi: tor joyda "· 2"
    // alohida qatorda yolg'iz qolmaydi.
    final text = count > 0 ? '$title\u00A0·\u00A0$count' : title;
    final all = onAll;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _row),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: all == null
              ? SectionHeader(title: text, padding: EdgeInsets.zero, balanced: true)
              : SectionHeader(
                  title: text,
                  balanced: true,
                  actionLabel: AppLocalizations.of(context).sellerHomeSeeAll,
                  onAction: all,
                  actionMinHeight: _row,
                  padding: EdgeInsets.zero,
                ),
        ),
      ),
    );
  }
}
