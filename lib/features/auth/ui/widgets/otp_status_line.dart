import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/auth/logic/otp_clock.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/ticking_builder.dart';

/// `m:ss` (uzun kutishlar uchun `h:mm:ss`).
String otpClockText(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final ss = (s % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$ss' : '$m:$ss';
}

/// Kod holati qatori: blok sanog'i, "kod muddati tugadi" yoki "kod yana
/// m:ss amal qiladi" ([showExpiry]).
///
/// Web manbasi: `OtpCountdown` (`law/components/auth/OtpStatus.tsx`).
class OtpStatusLine extends StatelessWidget {
  const OtpStatusLine({super.key, required this.clock, this.showExpiry = true});

  final OtpClock clock;
  final bool showExpiry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final error = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error);
    return TickingBuilder(
      builder: (context, now) {
        final blocked = clock.blockedIn(now);
        if (blocked > 0) return Text(l.authOtpBlockedFor(otpClockText(blocked)), style: error);
        if (clock.isExpired(now)) return Text(l.authOtpExpired, style: error);
        final left = clock.expiresIn(now);
        if (showExpiry && left > 0) {
          return Text(l.authOtpExpiresIn(otpClockText(left)), style: theme.textTheme.bodySmall);
        }
        return const SizedBox.shrink();
      },
    );
  }
}
