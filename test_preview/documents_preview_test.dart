// Huquqiy hujjatlar ko'rinishi: flutter test test_preview/documents_preview_test.dart
// → build/previews/documents_*.png
//
// Shablon sahifasi (faqat ko'rish): documents_template (to'liq sahifa), _dark,
// _320, _viewer ("Hujjatni ko'rish" — sahifadan ochilgan ko'ruvchi).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/features/documents/data/documents_repository.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_catalog_filter.dart';
import 'package:tezkor_himoya_app/features/documents/ui/document_template_screen.dart';
import 'package:tezkor_himoya_app/features/documents/ui/documents_catalog_screen.dart';

import 'fakes/base_fakes.dart';
import 'fakes/documents_fakes.dart';
import 'preview_harness.dart';

/// Qidiruvda "nikoh" yozilgan katalog (natija yo'q holati).
class _SearchFilter extends DocCatalogFilterController {
  @override
  DocCatalogFilter build() => (category: '', language: '', query: 'nikoh');
}

List<Override> _overrides({PreviewDocumentsRepository? repo, List<Override> extra = const []}) => [
  ...basePreviewOverrides(),
  // Standart soxta ma'lumot yoki uning varianti (bitta provayder ikki marta almashtirilmaydi).
  if (repo == null) ...documentsPreviewOverrides() else documentsRepositoryProvider.overrideWithValue(repo),
  ...extra,
];

/// Ko'rinishni saqlab, daraxtni yopadi (providerlar va taymerlar tozalanadi).
Future<void> _shot(
  WidgetTester tester,
  String name,
  Widget screen, {
  List<Override>? overrides,
  bool dark = false,
  Size size = const Size(393, 852),
}) async {
  await savePreview(tester, name, screen, overrides: overrides ?? _overrides(), dark: dark, size: size);
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Ekrandagi holatni (masalan, tanlash oynasi ochilgandan keyin) qayta rasmga oladi.
Future<void> _capture(WidgetTester tester, String name) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    await tester.pump(const Duration(milliseconds: 300));
  }
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byWidgetPredicate((w) => w is RepaintBoundary && w.key is GlobalKey).first,
  );
  final file = File('build/previews/$name.png');
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

/// Shablon sahifasi haqiqiy yo'l bilan (katalog ustida — "orqaga" ko'rinadi).
GoRouter _templateRouter() => GoRouter(
  initialLocation: Routes.documentTemplate(documentsPreviewTemplateId),
  routes: [
    GoRoute(
      path: Routes.documents,
      builder: (_, _) => const Scaffold(),
      routes: [
        GoRoute(
          path: ':id',
          builder: (_, s) => DocumentTemplateScreen(templateId: s.pathParameters['id']!),
        ),
      ],
    ),
    GoRoute(
      path: Routes.docViewer,
      builder: (_, s) => DocViewerScreen(args: s.extra is DocViewerArgs ? s.extra! as DocViewerArgs : null),
    ),
  ],
);

/// Shablon sahifasining ko'rinishi (daraxt yopilmaydi — keyin bosish mumkin).
Future<void> _template(
  WidgetTester tester,
  String name, {
  List<Override>? overrides,
  bool dark = false,
  Size size = const Size(393, 852),
}) async {
  final router = _templateRouter();
  addTearDown(router.dispose);
  await savePreview(
    tester,
    name,
    const SizedBox(),
    router: router,
    overrides: overrides ?? _overrides(),
    dark: dark,
    size: size,
  );
}

/// Ekrandagi narsani bosib (kerak bo'lsa ro'yxat suriladi), ochilgan oynani
/// [frames] kadrdan keyin rasmga oladi (robotli oyna kirishi ~1,5 s).
Future<void> _tapAndCapture(WidgetTester tester, Finder target, String name, {int frames = 8}) async {
  await tester.ensureVisible(target);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(target);
  for (var i = 0; i < frames; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump(const Duration(milliseconds: 250));
  }
  await _capture(tester, name);
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('catalog loading', (tester) async {
    await _shot(
      tester,
      'documents_catalog_loading',
      const DocumentsCatalogScreen(),
      overrides: _overrides(repo: PreviewDocumentsRepository(catalogPending: true)),
    );
  });

  testWidgets('catalog search: no results', (tester) async {
    await _shot(
      tester,
      'documents_catalog_search_empty',
      const DocumentsCatalogScreen(),
      overrides: _overrides(extra: [docCatalogFilterProvider.overrideWith(_SearchFilter.new)]),
    );
  });

  testWidgets('template', (tester) async {
    await _template(tester, 'documents_template', size: const Size(393, 960));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('template: dark', (tester) async {
    await _template(tester, 'documents_template_dark', dark: true);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('template: 320 pt', (tester) async {
    await _template(tester, 'documents_template_320', size: const Size(320, 1180));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('template: "View the document" — the viewer opened from the page', (tester) async {
    final l = lookupAppLocalizations(const Locale('uz'));
    await _template(tester, 'documents_template_viewer');
    await _tapAndCapture(tester, find.text(l.documentsViewerOpen), 'documents_template_viewer', frames: 4);
  });
}
