import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/reason_sheet.dart';

import 'package:tezkor_himoya_app/features/support/logic/support_text.dart';

/// Yakunlangan suhbatni qayta ochish oynasi (2026-11-23 — ilovaning yagona
/// sabab oynasi, [showReasonSheet]): jonli belgi, sarlavha, izoh (ixtiyoriy)
/// va ustma-ust tugmalar ("Qayta ochish", "Orqaga" — nomlar kesilmaydi).
/// [onReopen] oyna ichida bajariladi: so'rov paytida oyna yopilmaydi (fon,
/// "orqaga" va sudrash ham), xato — oynada; muvaffaqiyatda `true`. Yozilgan
/// izoh tasodifan yo'qolmasin — oyna sudrab yopilmaydi.
Future<bool> showSupportReopenSheet(
  BuildContext context, {
  required Future<void> Function(String reason) onReopen,
}) async {
  final l = AppLocalizations.of(context);
  final ok = await showReasonSheet(
    context,
    icon: AppIcons.duoChatText,
    title: l.supportReopenDo,
    label: l.sheetsReopenLabel,
    hint: l.supportReopenHint,
    helper: l.sheetsReopenHelp,
    maxLength: supportReasonMax,
    confirmLabel: l.supportReopen,
    busyLabel: l.sheetsReopenBusy,
    keepLabel: l.commonBack,
    submit: (_, reason) => onReopen(reason),
  );
  return ok ?? false;
}
