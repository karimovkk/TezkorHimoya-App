// Huquqiy hujjatlar katalogi, "Yuridik hujjatlarim" va so'rov sahifasi
// (faqat ko'rish, Buyurtmalar uslubida):
//
//   flutter test test_preview/documents_flow_preview_test.dart
//   → build/previews/documents_{catalog,catalog_dark,catalog_320,requests,requests_dark,requests_320_ru,
//     request_waiting,request_pool,request_generating,request_closed,request_done,request_done_dark}.png
//
// Ma'lumot — xotiradagi soxta ombor (`fakes/documents_fakes.dart`), tarmoq yo'q.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/features/documents/ui/document_request_screen.dart';
import 'package:tezkor_himoya_app/features/documents/ui/document_requests_screen.dart';
import 'package:tezkor_himoya_app/features/documents/ui/documents_catalog_screen.dart';

import 'fakes/base_fakes.dart';
import 'fakes/documents_fakes.dart';
import 'preview_harness.dart';

List<Override> _overrides() => [...basePreviewOverrides(), ...documentsPreviewOverrides()];

/// Ko'rinishni saqlab, daraxtni yopadi (providerlar va taymerlar tozalanadi).
Future<void> _shot(
  WidgetTester tester,
  String name,
  Widget screen, {
  bool dark = false,
  String lang = 'uz',
  Size size = const Size(393, 852),
}) async {
  await savePreview(tester, name, screen, overrides: _overrides(), dark: dark, lang: lang, size: size);
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('catalog', (tester) async {
    await _shot(tester, 'documents_catalog', const DocumentsCatalogScreen());
    await _shot(tester, 'documents_catalog_dark', const DocumentsCatalogScreen(), dark: true);
    await _shot(tester, 'documents_catalog_320', const DocumentsCatalogScreen(), size: const Size(320, 760));
  });

  testWidgets('my documents', (tester) async {
    await _shot(tester, 'documents_requests', const DocumentRequestsScreen(), size: const Size(393, 1900));
    await _shot(tester, 'documents_requests_dark', const DocumentRequestsScreen(), dark: true);
    await _shot(
      tester,
      'documents_requests_320_ru',
      const DocumentRequestsScreen(),
      lang: 'ru',
      size: const Size(320, 1900),
    );
  });

  testWidgets('request: every visible stage', (tester) async {
    await _shot(
      tester,
      'documents_request_waiting',
      const DocumentRequestScreen(requestId: documentsPreviewLawyerRequestId),
    );
    await _shot(
      tester,
      'documents_request_pool',
      const DocumentRequestScreen(requestId: documentsPreviewWaitRequestId),
    );
    await _shot(
      tester,
      'documents_request_generating',
      const DocumentRequestScreen(requestId: documentsPreviewGeneratingRequestId),
    );
    await _shot(
      tester,
      'documents_request_closed',
      const DocumentRequestScreen(requestId: documentsPreviewClosedRequestId),
    );
    await _shot(
      tester,
      'documents_request_done',
      const DocumentRequestScreen(requestId: documentsPreviewRequestId),
      size: const Size(393, 1000),
    );
    await _shot(
      tester,
      'documents_request_done_dark',
      const DocumentRequestScreen(requestId: documentsPreviewRequestId),
      dark: true,
    );
  });
}
