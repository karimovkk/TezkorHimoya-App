import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_tab_bar.dart';

/// Mijozning pastki menyusi (2026-11-18, foydalanuvchi qarori): Bosh sahifa,
/// Xizmatlar (advokat va yuristlar xizmatlari), AI, Buyurtmalar, Profil.
/// "Xabarlar" menyuda emas — sarlavhadagi tugmada (o'qilmaganlar soni bilan,
/// AI sahifasidan boshqa hamma bo'limda). Router shoxchalari shu tartibda.
///
/// iOS 26+ da tizimning o'z Liquid Glass menyusi (kontent uning ostidan
/// o'tadi), Android'da oddiy menyu ([AppTabBar]).
class ClientShell extends StatelessWidget {
  const ClientShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  /// "Xizmatlar" shoxchasi ([Routes.clientTabs] tartibida).
  static const _services = 1;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      extendBody: AppTabBar.native,
      body: shell,
      bottomNavigationBar: AppTabBar(
        currentIndex: shell.currentIndex,
        onTap: (i) {
          // Ochiq "Xizmatlar" qayta bosildi — tab boshiga, kartalarga (iOS odati):
          // kategoriya, qidiruv va mutaxassislar ro'yxati shu tabning ichki
          // sahifalari (orqaga tugmasi bilan), yo'li esa bitta — `goBranch` ularni yopmaydi.
          if (i == shell.currentIndex && i == _services) {
            context.go(Routes.lawyersFiltered(view: 'areas'));
            return;
          }
          shell.goBranch(i, initialLocation: i == shell.currentIndex);
        },
        items: [
          AppTabItem(label: l.shellHome, icon: AppIcons.homeNav, activeIcon: AppIcons.homeNavActive, fx: TabFx.bounce),
          AppTabItem(
            label: l.shellServices,
            icon: AppIcons.lawyersNav,
            activeIcon: AppIcons.lawyersNavActive,
            fx: TabFx.wiggle,
          ),
          AppTabItem(label: l.shellAiTab, icon: AppIcons.aiNav, activeIcon: AppIcons.aiNavActive, fx: TabFx.spin),
          AppTabItem(
            label: l.shellOrders,
            icon: AppIcons.ordersNav,
            activeIcon: AppIcons.ordersNavActive,
            fx: TabFx.bounce,
          ),
          AppTabItem(label: l.shellProfile, icon: AppIcons.profileNav, activeIcon: AppIcons.profileNavActive),
        ],
      ),
    );
  }
}
