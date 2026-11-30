import 'package:flutter/widgets.dart' show IconData;

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_method.dart';

/// OTP usulining nomi (server `title` emas — o'z tarjimamiz).
String otpMethodName(AppLocalizations l, OtpDeliveryMethod m) => switch (m) {
      OtpDeliveryMethod.telegramBot => l.profileOtpMethodTelegramBot,
      OtpDeliveryMethod.sms => l.profileOtpMethodSms,
      OtpDeliveryMethod.telegramGateway => l.profileOtpMethodGateway,
    };

/// OTP usulining qisqa izohi.
String otpMethodDesc(AppLocalizations l, OtpDeliveryMethod m) => switch (m) {
      OtpDeliveryMethod.telegramBot => l.profileOtpMethodTelegramBotDesc,
      OtpDeliveryMethod.sms => l.profileOtpMethodSmsDesc,
      OtpDeliveryMethod.telegramGateway => l.profileOtpMethodGatewayDesc,
    };

/// "Kod ... yuborildi" — [maskedPhone] yashirilgan ko'rinishda bo'lishi shart.
String otpSentText(AppLocalizations l, OtpDeliveryMethod m, String maskedPhone) => switch (m) {
      OtpDeliveryMethod.telegramBot => l.profileOtpSentTelegramBot,
      OtpDeliveryMethod.sms => l.profileOtpSentSms(maskedPhone),
      OtpDeliveryMethod.telegramGateway => l.profileOtpSentGateway(maskedPhone),
    };

/// OTP usuli belgisi (qator va kartalar uchun).
IconData otpMethodIcon(OtpDeliveryMethod m) => switch (m) {
      OtpDeliveryMethod.telegramBot => AppIcons.channelBot,
      OtpDeliveryMethod.sms => AppIcons.channelSms,
      OtpDeliveryMethod.telegramGateway => AppIcons.channelGateway,
    };

/// OTP usulining katta (ikki ohangli) belgisi.
IconData otpMethodBadgeIcon(OtpDeliveryMethod m) => switch (m) {
      OtpDeliveryMethod.telegramBot => AppIcons.duoTelegram,
      OtpDeliveryMethod.sms => AppIcons.duoSms,
      OtpDeliveryMethod.telegramGateway => AppIcons.duoGateway,
    };
