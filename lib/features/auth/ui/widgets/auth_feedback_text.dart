import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/features/auth/logic/auth_feedback.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/otp_channel_text.dart';

/// [AuthFeedback] → foydalanuvchiga ko'rsatiladigan bitta matn. Server
/// matni faqat o'zbekcha keladi; ru/en da ma'lum iboralar tarjima qilinadi,
/// o'zbek interfeysida — ilova yozuvida (`serverText`).
String authFeedbackText(BuildContext context, AuthFeedback f) {
  final l = AppLocalizations.of(context);
  final lang = Localizations.localeOf(context).languageCode;
  String server(String fallback) {
    final s = localizeServerText(f.serverText, Localizations.localeOf(context).toString());
    return s.isNotEmpty ? s : fallback;
  }

  return switch (f.kind) {
    AuthFeedbackKind.wrongCredentials => l.authLoginFailed,
    AuthFeedbackKind.rateLimited => server(l.commonRateLimited),
    AuthFeedbackKind.channelUnavailable =>
      f.channel != null ? l.authChannelUnavailable(otpChannelName(l, f.channel!)) : l.commonOtpChannelUnavailable,
    AuthFeedbackKind.offline => l.commonOffline,
    AuthFeedbackKind.serverError => l.authServerError,
    // Server so'zlari faqat o'zbek tilida ko'rsatiladi.
    AuthFeedbackKind.noChallenge =>
      lang == 'uz' && f.serverText.trim().isNotEmpty ? serverText(context, f.serverText) : l.authTwoFaStartError,
    AuthFeedbackKind.wrongCode => l.authOtpIncorrect,
    AuthFeedbackKind.codeExpired => l.authOtpExpired,
    AuthFeedbackKind.totpExpired => l.authTwoFaTimedOut,
    AuthFeedbackKind.resent => l.authOtpResent,
    AuthFeedbackKind.resendFailed => l.authOtpResendError,
    AuthFeedbackKind.phoneExists => l.authPhoneExists,
    AuthFeedbackKind.startFailed => l.authStartError,
    AuthFeedbackKind.resetFailed => l.authResetError,
    AuthFeedbackKind.validation || AuthFeedbackKind.other => errorText(context, f.error),
  };
}
