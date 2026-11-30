import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/reason_sheet.dart';

/// Sabab so'raydigan pastki oyna (bekor qilish, bekor qilishni so'rash;
/// 2026-11-20 dan oddiy Material oyna o'rniga). [submit] muvaffaqiyatli
/// bo'lsa oyna `true` bilan yopiladi; xato oynada ko'rsatiladi. [onError]
/// xatoni o'zi hal qilsa (`true`), oyna `false` bilan yopiladi.
///
/// Maydon yorlig'i ([label]) qisqa (bir qatorli, kesilmasin); "ixtiyoriy"
/// kabi izoh — [helper] da (o'raladi). Oyna sudrab yopilmaydi; so'rov
/// ketayotganda fon va "orqaga" ham yopmaydi.
///
/// Umumiy [showReasonSheet] (core, 2026-11-20) ustida — tayyor sabablarsiz,
/// faqat matn maydoni (mijoz ko'rinishi o'zgarmagan).
Future<bool?> showOrderReasonSheet(
  BuildContext context, {
  required String title,
  required String lead,
  required String label,
  required String confirmLabel,
  required String busyLabel,
  required String keepLabel,
  required Future<void> Function(String reason) submit,
  IconData? icon,
  String? hint,
  String? helper,
  int minLength = 0,
  int maxLength = 500,
  String? tooShortText,
  bool danger = false,
  bool Function(Object error)? onError,
}) => showReasonSheet(
  context,
  title: title,
  lead: lead,
  label: label,
  confirmLabel: confirmLabel,
  busyLabel: busyLabel,
  keepLabel: keepLabel,
  submit: (_, reason) => submit(reason),
  icon: icon,
  hint: hint,
  helper: helper,
  minLength: minLength,
  maxLength: maxLength,
  tooShortText: tooShortText,
  danger: danger,
  onError: onError,
);
