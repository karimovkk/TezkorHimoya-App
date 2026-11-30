import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/async_view.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_settings.dart';
import 'package:tezkor_himoya_app/features/profile/logic/otp_delivery_controller.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/otp_channel_body.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/scrollable_fill.dart';

/// Tasdiqlash kodlari qaysi kanal orqali kelishi (`GET /auth/otp-delivery`,
/// almashtirish `change/start` → `change/verify`). Ikkala rol uchun umumiy.
class OtpChannelScreen extends ConsumerWidget {
  const OtpChannelScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: Text(l.profileMenuOtpChannel)),
      body: RefreshIndicator.adaptive(
        // Xato ekranda ko'rsatiladi.
        onRefresh: () => ref.refresh(otpDeliverySettingsProvider.future).then<void>((_) {}, onError: (_) {}),
        child: AsyncView<OtpDeliverySettings?>(
          value: ref.watch(otpDeliverySettingsProvider),
          onRetry: () => ref.invalidate(otpDeliverySettingsProvider),
          loading: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: const [
              Skeleton(height: 84, radius: 20),
              SizedBox(height: 26),
              Skeleton(width: 120, height: 12),
              SizedBox(height: 14),
              Skeleton(height: 76, radius: 18),
              SizedBox(height: 10),
              Skeleton(height: 76, radius: 18),
            ],
          ),
          isEmpty: (s) => s == null,
          empty: ScrollableFill(
            child: EmptyView(message: l.profileOtpChannelMissing, icon: AppIcons.duoKey),
          ),
          data: (s) => OtpChannelBody(settings: s!),
        ),
      ),
    );
  }
}
