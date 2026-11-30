import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_request.dart';
import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_preset_grid.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_preset_tile.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_request_card.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_request_sheet.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_requests_attention_card.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_requests_section.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_upload_sheet.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/doc_requests/ui/requested_docs_screen.dart';
import 'package:tezkor_himoya_app/features/doc_requests/ui/seller_doc_requests_screen.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import '../../core/doc_requests/doc_requests_fakes.dart';

// "Mijozdan hujjat so'rash" haqiqiy shriftlar bilan: 320–430 pt × uz / uz_Cyrl /
// ru / en (+ yangi lotin) × tizim matni ×1 / ×1,3 / ×2 — hech narsa "…" bilan
// kesilmaydi, so'z o'rtasidan bo'linmaydi, toshmaydi; tugma va hujjat turi kartalari ≥ 48 pt.

final _incoming = [
  drJson('p1', message: 'Ikkala tomoni ham aniq ko\'rinsin, chetlari kesilmasin.', created: '2026-11-21T09:05:00Z'),
  drJson('p2', title: 'Ijara shartnomasi', created: '2026-11-21T08:00:00Z'),
  drJson(
    's1',
    title: 'Mehnat shartnomasi',
    status: 'fulfilled',
    file: {
      ...drFile(name: 'Mehnat_shartnomasi_2026-11-20_skan.pdf'),
      'uploaded_at': '2026-11-21T10:00:00Z',
    },
  ),
  drJson('c1', title: 'Nikoh guvohnomasi', status: 'cancelled'),
];

final _outgoing = [
  drJson('a1', client: 'u-c', clientName: 'Aziz Karimov'),
  drJson('a2', title: 'Sud qarori', status: 'fulfilled', client: 'u-c', clientName: 'Aziz Karimov', file: drFile()),
  drJson('a3', title: 'Ijara shartnomasi', client: 'u-2', clientName: 'Malika Sobirova'),
];

DrFakeApi _api() =>
    DrFakeApi({'GET /workspace/document-requests': (body) => const [], 'GET /platform/policies': (_) => {}});

DrFakeApi _incomingApi() => DrFakeApi({'GET /workspace/document-requests': (_) => _incoming});
DrFakeApi _outgoingApi() => DrFakeApi({'GET /workspace/document-requests': (_) => _outgoing});

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required double width,
  required String lang,
  required double scale,
  required List<Override> overrides,
  double height = 1400,
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final locale = previewLocale(lang);
  await initializeDateFormatting();
  Intl.defaultLocale = locale.scriptCode != null ? locale.toString() : null;
  addTearDown(() => Intl.defaultLocale = null);
  final router = GoRouter(
    initialLocation: '/test',
    routes: [
      GoRoute(path: '/test', builder: (_, _) => child),
      GoRoute(path: '/:a/:b', builder: (_, s) => Text('route:${s.uri}')),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: overrides,
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: c!,
        ),
      ),
    ),
  );
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Hech bir matn kesilmagan ("…" yo'q), so'z o'rtasidan bo'linmagan va hech narsa toshmagan.
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  for (final e in find.byType(RichText).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(text.contains('…'), isFalse, reason: '$where: "$text" has an ellipsis');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}

void _expectTargets(WidgetTester tester, String where) {
  for (final e in find.descendant(of: find.byType(WideButton), matching: find.byType(ButtonStyleButton)).evaluate()) {
    expect((e.renderObject! as RenderBox).size.height, greaterThanOrEqualTo(48), reason: '$where: button');
  }
  final cards = find.descendant(of: find.byType(DocPresetGrid), matching: find.byType(InkWell));
  for (final e in cards.evaluate()) {
    final size = (e.renderObject! as RenderBox).size;
    expect(size.height, greaterThanOrEqualTo(48), reason: '$where: card');
    expect(size.width, greaterThanOrEqualTo(48), reason: '$where: card');
  }
  // Hujjat turi kartalari: shrift va nom qatorlari hammasida bitta (bir xil balandlik).
  final tiles = find.byType(DocPresetTile).evaluate().map((e) => e.widget as DocPresetTile).toList();
  if (tiles.isNotEmpty) {
    expect(tiles.map((t) => t.scale).toSet(), hasLength(1), reason: '$where: one font size on all cards');
    expect(tiles.map((t) => t.lines).toSet(), hasLength(1), reason: '$where: one label height on all cards');
  }
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  setUpAll(loadPreviewFonts);

  const widths = [320.0, 375.0, 393.0, 430.0];
  const langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
  const scales = [1.0, 1.3, 2.0];

  for (final width in widths) {
    for (final lang in langs) {
      for (final scale in scales) {
        testWidgets('pages: client and seller ($width pt, $lang, text ×$scale)', (tester) async {
          final h = 2400 * scale + 600;
          await _pump(
            tester,
            const RequestedDocsScreen(),
            width: width,
            lang: lang,
            scale: scale,
            overrides: drOverrides(_incomingApi()),
            height: h,
          );
          expect(find.byType(DocRequestCard), findsNWidgets(4));
          _expectWhole(tester, 'client page');
          _expectTargets(tester, 'client page');
          await _close(tester);

          await _pump(
            tester,
            const SellerDocRequestsScreen(),
            width: width,
            lang: lang,
            scale: scale,
            overrides: drOverrides(_outgoingApi(), seller: true),
            height: h,
          );
          expect(find.byType(DocRequestCard), findsNWidgets(3));
          _expectWhole(tester, 'seller page');
          _expectTargets(tester, 'seller page');
          await _close(tester);
        });
      }
    }
  }

  for (final width in [320.0, 430.0]) {
    for (final lang in [...langs, 'uz_Latn']) {
      for (final scale in scales) {
        testWidgets('sheets, section and cards ($width pt, $lang, text ×$scale)', (tester) async {
          final tmp = Directory.systemTemp.createTempSync('dr_layout');
          addTearDown(() => tmp.deleteSync(recursive: true));
          final f = File('${tmp.path}/a.pdf')..writeAsBytesSync([0x25, 0x50, 0x44, 0x46]);
          final picked = PickedDocFile(
            path: f.path,
            name: 'Pasport_nusxasi_2026-11-21.pdf',
            size: 1992294,
            source: DocPickSource.scan,
            pages: 2,
          );
          final h = 1400 * scale + 400;

          // Advokat oynasi: "Boshqa hujjat" ochiq, allaqachon so'ralgan izohi bilan.
          await _pump(
            tester,
            Scaffold(
              body: SingleChildScrollView(
                child: DocRequestSheet(clientUserId: 'u-c', clientName: 'Aziz Karimov'),
              ),
            ),
            width: width,
            lang: lang,
            scale: scale,
            overrides: drOverrides(
              DrFakeApi({
                'GET /workspace/document-requests': (_) => [drJson('a1', client: 'u-c')],
              }),
              seller: true,
            ),
            height: h,
          );
          final l = AppLocalizations.of(tester.element(find.byType(DocRequestSheet)));
          await tester.tap(
            find.descendant(of: find.byType(DocPresetGrid), matching: find.text(l.docRequestsPresetPassport)),
          );
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.text(l.docRequestsAlreadyAsked), findsOneWidget);
          _expectWhole(tester, 'request sheet');
          _expectTargets(tester, 'request sheet');
          await tester.tap(
            find.descendant(of: find.byType(DocPresetGrid), matching: find.text(l.docRequestsPresetOther)),
          );
          await tester.pump(const Duration(milliseconds: 400));
          _expectWhole(tester, 'request sheet, other');
          await _close(tester);

          // Mijoz oynasi: 1-qadam (skaner bilan), 2-qadam (tanlangan fayl).
          final picker = FakeDocPicker(scanner: true, scanResult: picked);
          final request = DocRequest.fromJson(_incoming.first);
          await _pump(
            tester,
            Scaffold(
              body: SingleChildScrollView(child: DocUploadSheet(request: request)),
            ),
            width: width,
            lang: lang,
            scale: scale,
            overrides: drOverrides(_api(), picker: picker),
            height: h,
          );
          _expectWhole(tester, 'upload, choose');
          _expectTargets(tester, 'upload, choose');
          await tester.tap(find.text(l.docRequestsSourceScan));
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.text(l.docRequestsPreview), findsOneWidget);
          _expectWhole(tester, 'upload, picked');
          _expectTargets(tester, 'upload, picked');
          await _close(tester);

          // Buyurtma sahifasidagi bo'lim va mijozning kartasi.
          await _pump(
            tester,
            Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: const [
                  DocRequestsSection.seller(clientUserId: 'u-c', clientName: 'Aziz Karimov', canRequest: true),
                ],
              ),
            ),
            width: width,
            lang: lang,
            scale: scale,
            overrides: drOverrides(_outgoingApi(), seller: true),
            height: h,
          );
          expect(find.byType(DocRequestCard), findsNWidgets(2));
          _expectWhole(tester, 'section');
          _expectTargets(tester, 'section');
          await _close(tester);

          await _pump(
            tester,
            Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: const [
                  DocRequestsAttentionCard(),
                  SizedBox(height: 16),
                  DocRequestsAttentionCard(lawyerName: 'Dilnoza Rahimova'),
                ],
              ),
            ),
            width: width,
            lang: lang,
            scale: scale,
            overrides: drOverrides(_incomingApi()),
            height: h,
          );
          expect(find.text(l.docRequestsAttentionManyFrom('Dilnoza Rahimova', 2)), findsNWidgets(2));
          _expectWhole(tester, 'attention cards');
          _expectTargets(tester, 'attention cards');
          await _close(tester);
        });
      }
    }
  }
}
