import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';

/// Amal xatosi: `Saqlab bo'lmadi: sabab` ko'rinishidagi qisqa xabar
/// (web `notify.error(title, {error})`). Bekor qilingan so'rov uchun hech narsa.
void showActionError(BuildContext context, String title, Object? error, {Map<String, String>? codes}) {
  final reason = errorText(context, error, codes: codes);
  if (reason.isEmpty) return;
  showSnack(context, reason == title ? title : '$title: $reason');
}
