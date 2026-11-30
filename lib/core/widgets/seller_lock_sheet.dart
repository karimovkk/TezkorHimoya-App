import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/robot/robot_sheet.dart';

/// Advokat/yurist bo'limi nega yopiq.
enum SellerLock {
  /// Hisob hali tasdiqlanmagan (`limited_access`): yo'l — "Tasdiqdan o'tish"
  /// (onboarding).
  verify,

  /// Hisob tasdiqlangan, lekin xabarlar unga yopiq
  /// (`available_actions.secure_chat` = false): yo'l — "Yordamga yozish".
  chatsClosed,
}

/// Qulflanadigan joy (oyna matni shunga qarab).
enum SellerLockedPlace {
  /// Pastki menyudagi "Buyurtmalar".
  orders,

  /// Sarlavhadagi "Xabarlar" (chatlar ro'yxati).
  chats,

  /// Pastki menyudagi TH AI (2026-11-23 dan tab).
  ai,
}

/// "Buyurtmalar" tabi yopiqmi: faqat tasdiqlanmagan hisobda (router ham
/// ochmaydi — `sellerLimitedAllows`). Mijoz va boshqa rollar — null.
SellerLock? sellerOrdersLock(SessionState s) => s.isSeller && s.sellerLimited ? SellerLock.verify : null;

/// Xabarlar yopiqmi — router qoidasi bilan bir xil (`appRedirect`):
/// tasdiqlanmagan hisob yoki `secure_chat` yopiq. Mijoz — null.
SellerLock? sellerChatsLock(SessionState s) {
  if (!s.isSeller) return null;
  if (s.sellerLimited) return SellerLock.verify;
  final seller = s.seller;
  return seller != null && !seller.secureChat ? SellerLock.chatsClosed : null;
}

/// Yopiq bo'lim bosilganda (2026-11-21, advokat v3: SnackBar o'rniga) —
/// pastdan qulfli oyna ([SellerLockSheet]); asosiy tugma bosilsa: tasdiqlanmagan
/// hisob — onboarding ("Tasdiqdan o'tish"), yopiq xabarlar — yordam.
Future<void> showSellerLockSheet(
  BuildContext context, {
  required SellerLockedPlace place,
  required SellerLock lock,
}) async {
  final go = await showRobotSheet(
    context,
    sheet: SellerLockSheet(place: place, lock: lock),
  );
  if (go != true || !context.mounted) return;
  openRoute(context, lock == SellerLock.verify ? Routes.onboarding : Routes.support);
}

/// Advokatning yopiq bo'limi haqidagi pastki oyna: tanishtiruv oynasi
/// uslubida ([RobotSheet], robot o'rnida jonli qulf), sababi va bitta
/// yo'l. Natija: true — asosiy tugma, false — yopildi.
class SellerLockSheet extends StatelessWidget {
  const SellerLockSheet({super.key, required this.place, required this.lock, this.animate = true});

  final SellerLockedPlace place;
  final SellerLock lock;

  /// false — harakatsiz (ko'rinish rasmlari).
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (title, text) = switch ((place, lock)) {
      (SellerLockedPlace.orders, SellerLock.verify) => (l.sellerV3KitLockOrdersTitle, l.sellerV3KitLockOrdersText),
      (SellerLockedPlace.chats, SellerLock.verify) => (l.sellerV3KitLockChatsTitle, l.sellerV3KitLockChatsText),
      (SellerLockedPlace.ai, SellerLock.verify) => (l.sellerV3KitLockAiTitle, l.sellerV3KitLockAiText),
      (_, SellerLock.chatsClosed) => (l.sellerV3KitLockChatsClosedTitle, l.sellerV3KitLockChatsClosedText),
    };
    return RobotSheet(
      icon: AppIcons.duoLock,
      title: title,
      text: text,
      action: lock == SellerLock.verify ? l.sellerKitMenuVerify : l.sellerV3KitLockSupportAction,
      animate: animate,
    );
  }
}
