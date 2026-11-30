import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';

/// Ruxsat yo'q (mikrofon yoki kamera): pastki oyna — qulf belgisi, sabab va
/// "Sozlamalarni ochish". true — foydalanuvchi sozlamalarni ochishni tanladi
/// ([openSettings] chaqirildi).
Future<bool> showPermissionSheet(
  BuildContext context, {
  required String title,
  required String text,
  required Future<bool> Function() openSettings,
}) async {
  final l = AppLocalizations.of(context);
  final open = await showActionSheet<bool>(
    context,
    builder: (ctx) => ActionSheet(
      key: const ValueKey('voice-permission-sheet'),
      icon: AppIcons.duoLock,
      title: title,
      lead: text,
      confirmLabel: l.voiceNoteOpenSettings,
      onConfirm: () => Navigator.of(ctx).pop(true),
      cancelLabel: l.commonBack,
      onCancel: () => Navigator.of(ctx).pop(false),
    ),
  );
  if (open != true) return false;
  await openSettings();
  return true;
}

/// Mikrofon ruxsati rad etilgan: "Sozlamalarni ochish" oynasi.
Future<bool> showMicDeniedSheet(BuildContext context, {required Future<bool> Function() openSettings}) {
  final l = AppLocalizations.of(context);
  return showPermissionSheet(
    context,
    title: l.voiceNoteMicDeniedTitle,
    text: l.voiceNoteMicDeniedText,
    openSettings: openSettings,
  );
}
