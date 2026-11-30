import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/client_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/conflict_check_screen.dart';

/// Mijozlar bo'limi ichidagi o'tishlar — ildiz navigatorida, pastki menyu
/// ustida, orqaga — ochilgan joyga.
///
/// Mijoz kartasi — router yo'li `/s/clients/:id` ([Routes.sellerClient],
/// [openRoute]: hisob ocha olmasa — "yopilgan" xabari, ostidagi sahifaga
/// qaytish); forma va "Ziddiyatni tekshirish" — oddiy sahifalar.
abstract final class SellerClientsNav {
  static const formRouteName = 'seller-client-form';
  static const checkRouteName = 'seller-client-conflict-check';

  /// Mijoz kartasi.
  static Future<void> openClient(BuildContext context, String clientId) async =>
      openRoute(context, Routes.sellerClient(clientId));

  /// Yangi mijoz formasi. Natija `true` — mijoz saqlandi.
  static Future<bool> openForm(BuildContext context) async =>
      await Navigator.of(context, rootNavigator: true).push<bool>(
        MaterialPageRoute<bool>(
          settings: const RouteSettings(name: formRouteName),
          builder: (_) => const ClientFormScreen(),
        ),
      ) ??
      false;

  /// "Ziddiyatni tekshirish".
  static Future<void> openConflictCheck(BuildContext context) => Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: checkRouteName),
      builder: (_) => const ConflictCheckScreen(),
    ),
  );
}
