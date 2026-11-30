import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_channel.dart';

/// Kanal nomi ilova tilida.
String otpChannelName(AppLocalizations l, OtpChannel c) => switch (c) {
      OtpChannel.telegramBot => l.authChannelTelegramBot,
      OtpChannel.sms => l.authChannelSms,
      OtpChannel.telegramGateway => l.authChannelGateway,
    };

/// Kod qanday kelishi haqida bir qator.
String otpChannelDescription(AppLocalizations l, OtpChannel c) => switch (c) {
      OtpChannel.telegramBot => l.authChannelTelegramBotDesc,
      OtpChannel.sms => l.authChannelSmsDesc,
      OtpChannel.telegramGateway => l.authChannelGatewayDesc,
    };

/// "Kod ... orqali yuborildi" — har doim server aytgan kanal bo'yicha
/// (Telegram deb taxmin qilinmaydi). [maskedPhone] — yashirilgan raqam.
String otpSentTo(AppLocalizations l, OtpChannel c, String maskedPhone) => switch (c) {
      OtpChannel.telegramBot => l.authSentToTelegramBot,
      OtpChannel.sms => l.authSentToSms(maskedPhone),
      OtpChannel.telegramGateway => l.authSentToGateway(maskedPhone),
    };

/// Kanal belgisi: Telegram logotipi, SMS xabari, rasmiy tasdiqlash muhri.
IconData otpChannelIcon(OtpChannel c) => switch (c) {
      OtpChannel.telegramBot => AppIcons.channelBot,
      OtpChannel.sms => AppIcons.channelSms,
      OtpChannel.telegramGateway => AppIcons.channelGateway,
    };

/// Katta (doira ichidagi) kanal belgisi — Duotone.
IconData otpChannelBadgeIcon(OtpChannel c) => switch (c) {
      OtpChannel.telegramBot => AppIcons.duoTelegram,
      OtpChannel.sms => AppIcons.duoSms,
      OtpChannel.telegramGateway => AppIcons.duoGateway,
    };
