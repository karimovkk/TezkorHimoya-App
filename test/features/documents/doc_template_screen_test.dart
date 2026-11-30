import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/protected_content.dart';
import 'package:tezkor_himoya_app/core/widgets/screen_privacy_scope.dart';
import 'package:tezkor_himoya_app/features/documents/ui/document_template_screen.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_template_desk.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import '../../core/doc_viewer/files/docx_fixture.dart' show buildDocx;
import 'doc_test_app.dart' show FakeApi;

// Shablon sahifasi (faqat ko'rish): sahifada namuna matni yo'q — himoyalangan
// birinchi varaq va bitta "Hujjatni ko'rish" (to'liq ekranli ko'ruvchi,
// himoyalangan). Sahifa hech narsa yaratmaydi va yubormaydi. Haqiqiy shriftlar
// bilan, 320–430 pt × uz / uz_Cyrl / ru / en × matn ×1 / ×1,3 / ×2. Tarmoq yo'q.

late AppLocalizations l;

const _sample = '''Sudga

Da'vogar: {Da'vogar F.I.Sh.}
Javobgar: {{defendant_name}}

DA'VO ARIZA

Xodim asossiz ishdan bo'shatildi, namunaviy matn shu yerda davom etadi.

Rahbar: _____________          Sana: _____________''';

Map<String, dynamic> _template({bool source = true}) => {
  'id': 't1',
  'title': "Noqonuniy ishdan bo'shatilgan xodimni ishga tiklash to'g'risida da'vo ariza",
  'description': "Xodim asossiz ishdan bo'shatilganda sudga beriladigan da'vo: xodim avvalgi lavozimiga tiklanadi.",
  'category': 'legal-doc-economic',
  'language': 'uz-latn',
  'has_source_file': source,
  'source_file_name': 'Ijara.docx',
  // Shablonning o'z matni yo'q: namuna faqat `render` dan.
  'template_text': '',
  'fields': [
    {'name': 'plaintiff', 'label': "Da'vogar F.I.Sh.", 'required': true, 'type': 'text', 'order': 1},
    {'name': 'defendant_name', 'label': 'Javobgar', 'required': true, 'type': 'text', 'order': 2},
  ],
};

/// Standart javoblar: shablon va namuna.
Map<String, Object? Function(Object? body)> _routes() => {
  'GET /document-templates/t1': (_) => _template(),
  'POST /document-templates/t1/render': (_) => {'rendered_text': _sample},
};

/// Shablon sahifasi GoRouter ichida: ko'ruvchi haqiqiy, boshqa yo'llar —
/// `route:<yo'l>` matni.
Future<void> _pump(
  WidgetTester tester,
  FakeApi api, {
  double width = 393,
  double height = 852,
  String lang = 'uz',
  double scale = 1,
  bool reduceMotion = true,
  List<Override> extraOverrides = const [],
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  Widget target(GoRouterState s) => Scaffold(body: Text('route:${s.uri}'));
  final router = GoRouter(
    initialLocation: '/test',
    routes: [
      GoRoute(
        path: '/test',
        builder: (_, _) => const DocumentTemplateScreen(templateId: 't1'),
      ),
      GoRoute(
        path: Routes.docViewer,
        builder: (_, s) => DocViewerScreen(args: s.extra is DocViewerArgs ? s.extra! as DocViewerArgs : null),
      ),
      GoRoute(path: '/:a', builder: (_, s) => target(s)),
      GoRoute(path: '/:a/:b', builder: (_, s) => target(s)),
      GoRoute(path: '/:a/:b/:c', builder: (_, s) => target(s)),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        apiClientProvider.overrideWithValue(api),
        userSocketProvider.overrideWithValue(UserSocket(api)),
        ...extraOverrides,
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        locale: previewLocale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: reduceMotion),
          child: child!,
        ),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Daraxt yopiladi: providerlar va ularning taymerlari tozalanadi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  // Uzun sahifada (katta matn) hali qurilmagan qator — ro'yxat suriladi.
  if (f.evaluate().isEmpty) {
    final page = find.descendant(of: find.byType(DocumentTemplateScreen), matching: find.byType(Scrollable));
    await tester.scrollUntilVisible(f, 200, scrollable: page.first);
  }
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan va hech narsa toshmagan
/// (matn maydonlari ichidagilar — [_expectFieldsWhole]).
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  final field = find.descendant(of: find.byType(InputDecorator), matching: find.byType(RichText)).evaluate().toSet();
  for (final e in find.byType(RichText).evaluate()) {
    if (field.contains(e)) continue;
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    l = await AppLocalizations.delegate.load(const Locale('uz'));
  });

  testWidgets('page: header, the protected first page and one "view" button — nothing to create', (tester) async {
    final api = FakeApi(_routes());
    await _pump(tester, api);

    // Bosh: nom, "Iqtisodiy · O'zbekcha (lotin)" va tavsif.
    expect(find.text("Noqonuniy ishdan bo'shatilgan xodimni ishga tiklash to'g'risida da'vo ariza"), findsOneWidget);
    expect(find.text('${l.documentsCatEconomic} · ${l.documentsLangUzLatn}'), findsOneWidget);

    // Namuna matni sahifada yo'q: faqat himoyalangan birinchi varaq (chizilgan) va tugma.
    expect(find.textContaining('namunaviy matn', findRichText: true), findsNothing);
    expect(find.descendant(of: find.byType(ProtectedContent), matching: find.byType(DocPageThumbnail)), findsOneWidget);
    expect(find.byType(ScreenPrivacyScope), findsOneWidget);
    expect(find.text(l.documentsViewerOpen), findsOneWidget);
    expect(find.text(l.documentsViewerCaption(l.docViewerPages(1))), findsOneWidget);
    expect(api.bodies['POST /document-templates/t1/render'], {'answers': <String, String>{}});
    expect(tester.getSize(find.widgetWithText(FilledButton, l.documentsViewerOpen)).height, greaterThanOrEqualTo(48));

    // Faqat ko'rish: boshqa tugma va yaratish so'rovi yo'q.
    expect(find.byType(FilledButton), findsOneWidget);
    expect(api.calls.where((c) => c.startsWith('POST ') && c != 'POST /document-templates/t1/render'), isEmpty);
    expect(api.calls.where((c) => c.contains('/document-requests')), isEmpty);
    await _close(tester);
  });

  testWidgets('"View the document" opens the protected viewer without actions', (tester) async {
    // Word fayli yo'q shablon: ko'ruvchi backend chizgan matnni ko'rsatadi.
    final api = FakeApi({..._routes(), 'GET /document-templates/t1': (_) => _template(source: false)});
    await _pump(tester, api);

    await _tap(tester, find.text(l.documentsViewerOpen));
    final viewer = find.byType(DocViewerScreen);
    expect(viewer, findsOneWidget);
    final args = tester.widget<DocViewerScreen>(viewer).args!;
    expect(args.protected, isTrue);
    expect(args.title, "Noqonuniy ishdan bo'shatilgan xodimni ishga tiklash to'g'risida da'vo ariza");
    expect(args.subtitle, l.documentsViewerSample);
    expect(args.initialMode, DocViewerMode.pages);
    // Hujjat matni o'girilmaydi; `{{field}}` yorliqlari anketadan.
    expect(
      args.source,
      const DocSource.text(_sample, labels: {'plaintiff': "Da'vogar F.I.Sh.", 'defendant_name': 'Javobgar'}),
    );
    expect(args.actions, isEmpty);
    // Ko'ruvchida hujjat himoyalangan qatlamda, sahifa — o'z himoya hududida.
    expect(find.descendant(of: viewer, matching: find.byType(ScreenPrivacyScope)), findsOneWidget);
    expect(find.descendant(of: viewer, matching: find.byType(ProtectedContent)), findsOneWidget);
    expect(find.text('${l.documentsViewerSample} · ${l.docViewerPages(1)}'), findsOneWidget);

    Navigator.of(tester.element(viewer)).pop();
    await tester.pumpAndSettle();
    expect(find.byType(DocumentTemplateScreen), findsOneWidget);
    expect(api.calls.where((c) => c.contains('/document-requests')), isEmpty);
    await _close(tester);
  });

  testWidgets('a template with a Word file: the viewer shows the original DOCX, still protected', (tester) async {
    final docx = buildDocx(
      body:
          '<w:p><w:pPr><w:jc w:val="center"/></w:pPr><w:r><w:rPr><w:b/></w:rPr><w:t>ASL WORD NUSXASI</w:t></w:r></w:p>'
          '<w:p><w:r><w:t>Ijara shartnomasi matni.</w:t></w:r></w:p>',
    );
    final api = FakeApi({
      ..._routes(),
      'DOWNLOAD /document-templates/t1/clean-source-file': (_) => DownloadedFile(
        bytes: docx,
        fileName: 'Ijara.docx',
        contentType: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      ),
    });
    await _pump(tester, api);
    await _tap(tester, find.text(l.documentsViewerOpen));
    // DOCX alohida isolate'da o'qiladi.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pumpAndSettle();

    final viewer = find.byType(DocViewerScreen);
    expect(viewer, findsOneWidget);
    expect(api.count('DOWNLOAD /document-templates/t1/clean-source-file'), 1);
    final args = tester.widget<DocViewerScreen>(viewer).args!;
    expect(args.protected, isTrue);
    expect(args.source, isA<DocLoadSource>());
    expect(find.bySemanticsLabel(RegExp('ASL WORD NUSXASI')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('namunaviy matn')), findsNothing);
    expect(find.descendant(of: viewer, matching: find.byType(ProtectedContent)), findsOneWidget);
    await _close(tester);
  });

  testWidgets('the Word file is not open (402): the viewer falls back to the text sample; asked only once', (
    tester,
  ) async {
    final api = FakeApi({
      ..._routes(),
      'DOWNLOAD /document-templates/t1/clean-source-file': (_) =>
          throw ApiError(402, code: 'manual_document_plan_required'),
    });
    await _pump(tester, api);
    await _tap(tester, find.text(l.documentsViewerOpen));
    expect(find.byType(DocViewerScreen), findsOneWidget);
    expect(find.text('${l.documentsViewerSample} · ${l.docViewerPages(1)}'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('namunaviy matn')), findsOneWidget);

    Navigator.of(tester.element(find.byType(DocViewerScreen))).pop();
    await tester.pumpAndSettle();
    await _tap(tester, find.text(l.documentsViewerOpen));
    expect(find.byType(DocViewerScreen), findsOneWidget);
    expect(api.count('DOWNLOAD /document-templates/t1/clean-source-file'), 1, reason: 'not asked again on this page');
    expect(tester.widget<DocViewerScreen>(find.byType(DocViewerScreen)).args!.source, isA<DocTextSource>());
    await _close(tester);
  });

  testWidgets('tapping the first page opens the viewer too; a second quick tap does not open two', (tester) async {
    await _pump(tester, FakeApi(_routes()));
    final page = find.byType(DocPageThumbnail);
    await tester.ensureVisible(page);
    await tester.pumpAndSettle();
    await tester.tap(page);
    await tester.tap(find.text(l.documentsViewerOpen), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(DocViewerScreen), findsOneWidget);
    await _close(tester);
  });

  testWidgets('sample failed: the desk says so; the viewer loads it again ("Retry")', (tester) async {
    var fail = true;
    final api = FakeApi({
      ..._routes(),
      'POST /document-templates/t1/render': (_) {
        if (fail) throw ApiError(500, message: 'boom');
        return {'rendered_text': _sample};
      },
    });
    await _pump(tester, api);
    expect(find.text(l.documentsPreviewError), findsOneWidget);
    expect(find.byType(DocPageThumbnail), findsNothing);

    await _tap(tester, find.text(l.documentsViewerOpen));
    expect(find.byType(DocViewerScreen), findsOneWidget);
    expect(find.byType(ErrorView), findsOneWidget);

    fail = false;
    await _tap(tester, find.text(l.commonRetry));
    expect(find.byType(ErrorView), findsNothing);
    expect(find.text('${l.documentsViewerSample} · ${l.docViewerPages(1)}'), findsOneWidget);
    // Sahifadagi varaq ham yangilandi.
    Navigator.of(tester.element(find.byType(DocViewerScreen))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(DocPageThumbnail), findsOneWidget);
    await _close(tester);
  });

  testWidgets('the app bar shows the name once the header scrolls away', (tester) async {
    // Sahifa qisqa (bosh va stol): ekran past bo'lsa, bosh surilib chiqadi.
    await _pump(tester, FakeApi(_routes()), height: 420);
    final bar = find.descendant(of: find.byType(AppBar), matching: find.textContaining('tiklash'));
    expect(bar, findsNothing);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(bar, findsOneWidget);
    await _close(tester);
  });

  // ── Joylashuv: hech narsa kesilmaydi va toshmaydi ─────────────────────

  const widths = [320.0, 375.0, 393.0, 430.0];
  const langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
  const scales = [1.0, 1.3, 2.0];

  for (final width in widths) {
    for (final lang in langs) {
      for (final scale in scales) {
        testWidgets('layout: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          // Hamma narsa bir ekranda qurilsin (katta matnda sahifa uzunroq).
          await _pump(tester, FakeApi(_routes()), width: width, height: 1100 * scale + 600, lang: lang, scale: scale);
          expect(find.byType(DocTemplateDesk), findsOneWidget);
          _expectWhole(tester, 'template page');
          await _close(tester);
        });
      }
    }
  }
}
