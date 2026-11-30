import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';

import 'package:tezkor_himoya_app/features/documents/logic/doc_errors.dart';

/// Xato xabari — bitta qator: xatoning o'zi aniq bo'lsa (server matni,
/// internet yo'q) — u, umumiy xato bo'lsa — amal nomi ([title]). Imkoniyat
/// hisobga ochiq bo'lmasa (402) — sokin neytral qator. Bekor qilingan so'rov
/// uchun hech narsa.
void showDocError(BuildContext context, String title, Object? error) {
  if (error is ApiError && error.isAborted) return;
  if (isDocFeatureOff(error)) {
    showSnack(context, AppLocalizations.of(context).documentsFeatureOff);
    return;
  }
  final detail = errorText(context, error);
  final generic = detail.isEmpty || detail == AppLocalizations.of(context).commonServerError;
  showSnack(context, generic ? title : detail);
}

/// Bearer bilan yuklangan faylni saqlab, ochadi ([FileOpener.open]).
Future<void> openDocFile(BuildContext context, DownloadedFile file, {String fallbackName = 'hujjat'}) async {
  final l = AppLocalizations.of(context);
  final ok = await FileOpener.open(file, fallbackName: fallbackName);
  if (!ok && context.mounted) showSnack(context, l.commonOpenFailed);
}

/// Bearer bilan yuklangan faylni saqlab, tizimning ulashish oynasini ochadi
/// ("Fayllarga saqlash" ham shu yerda).
Future<void> shareDocFile(BuildContext context, DownloadedFile file, {String fallbackName = 'hujjat'}) async {
  final l = AppLocalizations.of(context);
  var ok = false;
  try {
    ok = await FileOpener.share(file, fallbackName: fallbackName);
  } catch (_) {
    ok = false;
  }
  if (!ok && context.mounted) showSnack(context, l.documentsShareFailed);
}
