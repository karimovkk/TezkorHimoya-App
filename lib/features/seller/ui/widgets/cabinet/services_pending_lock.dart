import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

/// Tasdiqlanmagan hisob uchun "Xizmatlarim" (2026-11-21, tab — qulfsiz
/// ochiladi): jonli qulf, sababi va bitta yo'l — "Tasdiqdan o'tish"
/// (onboarding; Buyurtmalar va Xabarlar qulfidagi bilan bir xil). Hech
/// qanday so'rov yuborilmaydi. iOS'da shisha menyu ostidagi joy hisobga
/// olinadi — matn ko'rinadigan qismning o'rtasida.
class ServicesPendingLock extends StatelessWidget {
  const ServicesPendingLock({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: math.max(0, c.maxHeight - MediaQuery.paddingOf(context).bottom)),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: EmptyView(
                icon: AppIcons.duoLock,
                title: l.sellerServicesV3LockTitle,
                message: l.sellerServicesV3LockText,
                action: WideButton(
                  label: l.sellerCabinetServicesPendingAction,
                  icon: AppIcons.shieldCheck,
                  onPressed: () => openRoute(context, Routes.onboarding),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
