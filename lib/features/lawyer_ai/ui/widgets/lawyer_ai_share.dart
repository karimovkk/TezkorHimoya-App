import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';

/// TH AI matnini nusxalaydi (ekrandagidek — ilova yozuvida) va "Nusxa olindi".
Future<void> copyLawyerAiText(BuildContext context, String text) async {
  final copied = AppLocalizations.of(context).commonCopied;
  final plain = serverText(context, text);
  await HapticFeedback.selectionClick();
  await Clipboard.setData(ClipboardData(text: plain));
  if (context.mounted) showSnack(context, copied);
}

/// TH AI matnini tizim oynasi bilan ulashadi ([anchor] — iPad'da oyna joyi).
/// Ilova qulfi turganda ochilmaydi; oyna ochilmasa — nusxalanadi.
Future<void> shareLawyerAiText(BuildContext anchor, String text) async {
  final l = AppLocalizations.of(anchor);
  final plain = serverText(anchor, text);
  final box = anchor.findRenderObject();
  final origin = box is RenderBox && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null;
  if (AppLockTrip.blocking) return;
  AppLockTrip.expectReturn();
  try {
    await SharePlus.instance.share(ShareParams(text: plain, subject: l.lawyerAiTitle, sharePositionOrigin: origin));
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: plain));
    if (anchor.mounted) showSnack(anchor, l.commonCopied);
  }
}
