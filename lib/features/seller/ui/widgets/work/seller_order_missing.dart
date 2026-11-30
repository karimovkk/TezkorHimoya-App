import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

/// Buyurtma topilmadi (hali tasdiqlanmagan yoki boshqa ijrochiga o'tgan):
/// "Buyurtma topilmadi" va "Buyurtmalar" (Faol).
///
/// Web: `components/marketplace/order/OrderDetailPage.tsx` (`status ===
/// "missing"` → `placeholder`).
class SellerOrderMissing extends StatelessWidget {
  const SellerOrderMissing({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return EmptyView(
      icon: AppIcons.duoSearch,
      title: l.sellerWorkOrderMissingTitle,
      message: l.sellerWorkOrderMissingText,
      action: WideButton(
        label: l.shellRequests,
        icon: AppIcons.ordersNav,
        kind: WideButtonKind.secondary,
        onPressed: () => openRoute(context, Routes.sellerRequestsAt(Routes.sectionActive)),
      ),
    );
  }
}
