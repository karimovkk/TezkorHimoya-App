import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';

import 'package:tezkor_himoya_app/features/profile/logic/code_issue.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/otp_method_label.dart';

/// [CodeIssue] uchun foydalanuvchiga ko'rsatiladigan matn.
String codeIssueText(BuildContext context, CodeIssue issue) {
  final l = AppLocalizations.of(context);
  final lang = Localizations.localeOf(context).languageCode;
  final e = issue.error;
  // Server matni (o'zbekcha keladi, ru/en uchun tarjima qilinadi), kod emas.
  final detail = e == null ? '' : localizeServerText(e.serverText, lang);
  return switch (issue.kind) {
    // Web: `errDetail(e) || tc("rateLimited")` — 429 matnida kutish vaqti bo'ladi.
    CodeIssueKind.rateLimited => detail.isNotEmpty ? detail : l.commonRateLimited,
    CodeIssueKind.channelDown => issue.method == null
        ? l.commonOtpChannelUnavailable
        : l.profileOtpChannelUnavailable(otpMethodName(l, issue.method!)),
    CodeIssueKind.invalidMethod => l.profileOtpChannelInvalid,
    CodeIssueKind.sessionExpired => l.profileOtpChannelSessionExpired,
    CodeIssueKind.offline => l.commonOffline,
    CodeIssueKind.incorrect => l.profileOtpChannelIncorrect,
    CodeIssueKind.notFound => l.profileOtpChannelNotFound,
    CodeIssueKind.failed => detail.isNotEmpty ? detail : l.profileOtpChannelError,
    CodeIssueKind.resendFailed => l.profileOtpResendError,
    CodeIssueKind.startFailed => l.profileTfaErrStart,
    CodeIssueKind.verifyFailed => l.profileTfaErrVerify,
    CodeIssueKind.mandatory => l.profileTfaMandatory,
  };
}
