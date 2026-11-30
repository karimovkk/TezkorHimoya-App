import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

/// Yopiq bo'lim: tasdiqlanmagan hisob ("Tasdiqdan o'tish") yoki ruxsat yo'q (403).
class ClientsLockedView extends StatelessWidget {
  const ClientsLockedView({super.key, required this.limited});

  final bool limited;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return EmptyView(
      key: const ValueKey('seller-clients-locked'),
      icon: AppIcons.duoLock,
      message: limited ? l.sellerClientsLocked : l.commonPageClosed,
      action: limited
          ? WideButton(
              label: l.sellerClientsVerify,
              icon: AppIcons.shieldCheck,
              onPressed: () => openRoute(context, Routes.onboarding),
            )
          : null,
    );
  }
}
