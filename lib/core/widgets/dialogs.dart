import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
import '../theme/app_icons.dart';
import '../utils/error_text.dart';
import 'action_sheet.dart';

/// Qisqa xabar (SnackBar).
void showSnack(BuildContext context, String message) {
  if (message.isEmpty) return;
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Xato uchun SnackBar.
void showErrorSnack(BuildContext context, Object? error, {Map<String, String>? codes}) =>
    showSnack(context, errorText(context, error, codes: codes));

/// Tasdiqlash oynasi. Natija: true — tasdiqlandi.
///
/// 2026-11-23 dan — pastki oyna ([ActionSheet]; egasi: "g'alati modalkalarni
/// olib tashlash", Material `AlertDialog` emas): jonli belgi ([icon],
/// standart — ogohlantirish), sarlavha, izoh ([message]), asosiy tugma va
/// "Bekor qilish". [danger] — qaytarib bo'lmaydigan amal: belgi va tugma qizil.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  String? confirmLabel,
  bool danger = false,
  IconData? icon,
}) async {
  final l = AppLocalizations.of(context);
  final ok = await showActionSheet<bool>(
    context,
    builder: (sheet) => ActionSheet(
      icon: icon ?? AppIcons.duoWarning,
      title: title,
      lead: message ?? '',
      danger: danger,
      confirmLabel: confirmLabel ?? l.commonConfirm,
      onConfirm: () => Navigator.of(sheet).pop(true),
      cancelLabel: l.commonCancel,
      onCancel: () => Navigator.of(sheet).pop(false),
    ),
  );
  return ok ?? false;
}
