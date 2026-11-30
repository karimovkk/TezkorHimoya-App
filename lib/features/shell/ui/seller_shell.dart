import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_tab_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/seller_lock_sheet.dart';

/// Advokat/yurist pastki menyusi (2026-11-23, egasi): Bosh sahifa, Buyurtmalar, TH AI, Xizmatlarim, Profil
/// ("Vazifalarim" — bosh sahifadagi "Bo'limlar"da).
/// "Xabarlar" menyuda emas — sarlavhadagi tugmada (`ChatsButton`, mijozdagidek;
/// chatlar ro'yxati menyu ustida ochiladi). Router shoxchalari shu tartibda
/// (`Routes.sellerTabs`).
///
/// - "Buyurtmalar" nishoni — javob kutayotgan yangi buyurtmalar soni:
///   bosh sahifadagi "Yangi buyurtmalar · N" va Buyurtmalardagi "Yangi · N"
///   bilan BITTA manba ([ordersBadge] — ilova routeri sotuvchi navbatini
///   beradi); berilmasa — kabinetdagi son (`SellerAccess.pendingAnswerCount`:
///   `new_orders`, sotuvchiga hali yuborilmaganlarsiz).
/// - Tasdiqlanmagan hisobda "Buyurtmalar" qulf: bosilsa SnackBar emas —
///   pastdan qulfli oyna va "Tasdiqdan o'tish" ([showSellerLockSheet]).
/// - "Bosh sahifa" bosilganda kabinet holati qayta o'qiladi (avvalgidek).
///
/// iOS 26+ da tizimning o'z Liquid Glass menyusi, Android'da oddiy menyu
/// ([AppTabBar]).
class SellerShell extends ConsumerWidget {
  const SellerShell({super.key, required this.shell, this.ordersBadge});

  final StatefulNavigationShell shell;

  /// "Buyurtmalar" nishonidagi son (bo'limlar bir-birini import qilmaydi —
  /// manbani ilova routeri beradi); null — kabinetdagi son.
  final int Function(WidgetRef ref)? ordersBadge;

  static const _home = 0;
  static const _orders = 1;
  static const _ai = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lock = ref.watch(sessionProvider.select(sellerOrdersLock));
    final badge = ordersBadge;
    final waiting = badge != null
        ? badge(ref)
        : ref.watch(sessionProvider.select((s) => s.seller?.pendingAnswerCount ?? 0));

    return Scaffold(
      extendBody: AppTabBar.native,
      body: shell,
      bottomNavigationBar: AppTabBar(
        currentIndex: shell.currentIndex,
        onTap: (i) {
          // Tasdiqlanmagan hisobda Buyurtmalar va TH AI qulf (Xizmatlarim — o'z sahifasida tayyorgarlik).
          if ((i == _orders || i == _ai) && lock != null) {
            showSellerLockSheet(context, place: i == _ai ? SellerLockedPlace.ai : SellerLockedPlace.orders, lock: lock);
            return;
          }
          shell.goBranch(i, initialLocation: i == shell.currentIndex);
          if (i == _home) ref.read(sessionProvider.notifier).reloadSellerAccess();
        },
        items: [
          AppTabItem(
            label: l.shellCabinet,
            icon: AppIcons.homeNav,
            activeIcon: AppIcons.homeNavActive,
            fx: TabFx.bounce,
          ),
          AppTabItem(
            label: l.shellRequests,
            icon: AppIcons.ordersNav,
            activeIcon: AppIcons.ordersNavActive,
            fx: TabFx.bounce,
            badge: waiting,
            locked: lock != null,
          ),
          AppTabItem(
            label: l.shellAiTab,
            icon: AppIcons.aiNav,
            activeIcon: AppIcons.aiNavActive,
            fx: TabFx.spin,
            locked: lock != null,
          ),
          AppTabItem(label: l.sellerV3KitTabServices, icon: AppIcons.store, activeIcon: AppIcons.storeFill),
          AppTabItem(label: l.shellProfile, icon: AppIcons.profileNav, activeIcon: AppIcons.profileNavActive),
        ],
      ),
    );
  }
}
