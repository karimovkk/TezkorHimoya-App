import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_offer_card.dart';

/// Mehmon savollari tugadi: "ro'yxatdan o'tish / kirish" kartasi
/// (taymer yo'q, token yangilanmaydi).
class AiGuestGate extends StatelessWidget {
  const AiGuestGate({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AiOfferCard(
      icon: AppIcons.duoUser,
      title: l.aiGuestGateTitle,
      text: l.aiGuestGateText,
      actions: [
        AppButton(label: l.aiGuestRegister, onPressed: () => context.go(Routes.register)),
        const SizedBox(height: 8),
        AppButton(label: l.aiGuestLogin, kind: AppButtonKind.secondary, onPressed: () => context.go(Routes.login)),
      ],
    );
  }
}
