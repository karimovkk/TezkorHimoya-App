import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show BuildContext;
import 'package:tezkor_himoya_app/core/router/routes.dart';

import 'doc_request_routes.dart';
import 'doc_requests_controller.dart';

/// Mijozning "So'ralgan hujjatlar" sahifasiga olib boradigan kirish nuqtasi
/// (profil qatori) ko'rinadimi: imkoniyat yoqilgan, backend "ishlamayapti"
/// demagan (GET 403/404/405 — sessiya oxirigacha) va sahifa yo'li router'da
/// bor (`app_router.dart` da 2026-11-21 dan; yo'lsiz test routerida — yo'q).
bool docRequestsClientEntryVisible(WidgetRef ref, BuildContext context) {
  if (!ref.watch(docRequestsEnabledProvider)) return false;
  if (ref.watch(incomingDocRequestsProvider).value?.unavailable ?? false) return false;
  return DocRequestRoutes.registered(context, Routes.requestedDocs);
}
