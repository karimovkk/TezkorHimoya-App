import 'dart:convert';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/features/documents/ui/document_request_screen.dart';
import 'package:tezkor_himoya_app/features/documents/ui/document_requests_screen.dart';
import 'package:tezkor_himoya_app/features/documents/ui/documents_catalog_screen.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_catalog_filters.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_flow_tile.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_my_documents_card.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_template_tile.dart';

import 'doc_test_app.dart';

// Katalog, "Yuridik hujjatlarim" va so'rov sahifasi (faqat ko'rish). Shablon
// sahifasining testlari — `doc_template_screen_test.dart`.

Object? _sample(String name) => jsonDecode(File('docs/backend_samples/$name.json').readAsStringSync());

final l = lookupAppLocalizations(const Locale('uz'));

/// Daraxt yopiladi: providerlar va ularning taymerlari tozalanadi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Vidjetni ko'rinadigan joyga keltirib (yangi joylashuv bilan), bosadi.
Future<void> _tapVisible(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
}

/// Hech qanday oyna o'zi ochilmagan (Material dialog ham, pastki oyna ham).
void _expectNoPopups() {
  expect(find.byType(AlertDialog), findsNothing);
  expect(find.byType(Dialog), findsNothing);
  expect(find.byType(BottomSheet), findsNothing);
}

/// Ilovadagi ildiz navigator kaliti bilan (fayl ko'ruvchisi `FileOpener` orqali
/// shu navigatorda ochiladi).
Widget _rootApp(FakeApi api, Widget child) => ProviderScope(
  retry: (retryCount, error) => null,
  overrides: [apiClientProvider.overrideWithValue(api), userSocketProvider.overrideWithValue(UserSocket(api))],
  child: MaterialApp(
    navigatorKey: rootNavigatorKey,
    theme: AppTheme.light(),
    locale: const Locale('uz'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    home: child,
  ),
);

void main() {
  testWidgets('catalog: capsule filter (all + categories), quiet rows; filter and search re-query', (tester) async {
    final api = FakeApi({
      'GET /document-template-categories': (_) => _sample('document-template-categories'),
      'GET /document-templates-catalog': (_) => _sample('document-templates-catalog'),
    });
    await tester.pumpWidget(docTestApp(api, const DocumentsCatalogScreen()));
    await tester.pumpAndSettle();

    expect(find.text(l.documentsTemplatesCount(989)), findsOneWidget);
    expect(find.byType(DocTemplateTile), findsWidgets);
    expect(find.byType(DocMyDocumentsCard), findsOneWidget);
    expect(api.queries['GET /document-templates-catalog'], containsPair('limit', 48));
    expect(api.queries['GET /document-templates-catalog'], containsPair('offset', 0));
    // Namunada bitta til — til tanlagichi yo'q.
    expect(find.byType(DocLanguageButton), findsOneWidget);
    expect(find.text(l.documentsAllLanguages), findsNothing);

    // Kapsulalar: "Hammasi" (tanlangan) va yo'nalishlar.
    Finder pill(String label) => find.descendant(of: find.byType(DocCatalogFilters), matching: find.text(label));
    expect(pill(l.commonAll), findsOneWidget);
    final civil = pill(l.documentsCatCivil);
    expect(civil, findsOneWidget);
    expect(tester.getSemantics(pill(l.commonAll)), isSemantics(isSelected: true));
    await tester.tap(civil);
    await tester.pumpAndSettle();
    expect(api.queries['GET /document-templates-catalog'], containsPair('category', 'legal-doc-civil'));
    expect(tester.getSemantics(civil), isSemantics(isSelected: true));

    // "Hammasi" — filtr olinadi.
    await tester.tap(pill(l.commonAll));
    await tester.pumpAndSettle();
    expect(api.queries['GET /document-templates-catalog']?['category'] ?? '', '');
    await tester.tap(civil);
    await tester.pumpAndSettle();

    // Qidiruv 300 ms kutib yuboriladi; filtr saqlanadi.
    final before = api.count('GET /document-templates-catalog');
    await tester.enterText(find.byType(TextField), '  ariza ');
    await tester.pump(const Duration(milliseconds: 100));
    expect(api.count('GET /document-templates-catalog'), before);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(api.count('GET /document-templates-catalog'), before + 1);
    expect(api.queries['GET /document-templates-catalog'], containsPair('q', 'ariza'));
    expect(api.queries['GET /document-templates-catalog'], containsPair('category', 'legal-doc-civil'));
    // Qidiruv paytida "Yuridik hujjatlarim" kartasi yig'iladi — natijalar klaviatura ustida;
    // kapsulalar joyida (tanlangan yo'nalish ko'rinib turadi).
    expect(find.byType(DocMyDocumentsCard), findsNothing);
    expect(find.byType(DocCatalogFilters), findsOneWidget);
    await _close(tester);
  });

  testWidgets('catalog: several languages — a language picker (app sheet), not chips', (tester) async {
    final categories = [
      {
        'key': 'legal-doc-civil',
        'title': 'Legal Doc Civil',
        'templates_count': 3,
        'languages': ['uz-cyrl', 'uz-latn'],
      },
    ];
    final api = FakeApi({
      'GET /document-template-categories': (_) => categories,
      'GET /document-templates-catalog': (_) => _sample('document-templates-catalog'),
    });
    await tester.pumpWidget(docTestApp(api, const DocumentsCatalogScreen()));
    await tester.pumpAndSettle();

    expect(find.byType(ChoiceChip), findsNothing);
    await tester.tap(find.text(l.documentsAllLanguages));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(sheet, findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text(l.documentsCatalogLanguage)), findsOneWidget);
    await tester.tap(find.descendant(of: sheet, matching: find.text(l.documentsLangUzLatn)));
    await tester.pumpAndSettle();
    expect(api.queries['GET /document-templates-catalog'], containsPair('language', 'uz-latn'));
    expect(find.text(l.documentsLangUzLatn), findsOneWidget);
    await _close(tester);
  });

  testWidgets('catalog: an error offers "Retry"; an empty search offers clearing it', (tester) async {
    var fail = true;
    final api = FakeApi({
      'GET /document-template-categories': (_) => _sample('document-template-categories'),
      'GET /document-templates-catalog': (_) {
        if (fail) throw ApiError(500);
        return {'items': <Object>[], 'total': 0};
      },
    });
    await tester.pumpWidget(docTestApp(api, const DocumentsCatalogScreen()));
    await tester.pumpAndSettle();
    expect(find.text(l.commonRetry), findsOneWidget);

    fail = false;
    await tester.tap(find.text(l.commonRetry));
    await tester.pumpAndSettle();
    expect(find.text(l.documentsEmptyCategory), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'nikoh');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text(l.documentsNoMatch('nikoh')), findsOneWidget);
    await tester.tap(find.text(l.documentsClearSearch).last);
    await tester.pumpAndSettle();
    expect(api.queries['GET /document-templates-catalog']?['q'] ?? '', '');
    await _close(tester);
  });

  testWidgets('request: a closed request shows its state only — no way to start anything', (tester) async {
    final api = FakeApi({
      'GET /document-requests/r1': (_) => {'id': 'r1', 'title': 'Ijara shartnomasi', 'status': 'closed'},
    });
    await tester.pumpWidget(docRouterApp(api, const DocumentRequestScreen(requestId: 'r1')));
    await tester.pumpAndSettle();

    expect(find.text(l.documentsClosedTitle), findsOneWidget);
    expect(find.text(l.documentsClosedText), findsOneWidget);
    // Yopilgan so'rovda 4 qadamli yo'l chizilmaydi va tugma yo'q.
    expect(find.byType(CaseStepTrack), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
    expect(find.text(l.documentsBrowse), findsNothing);
    await _close(tester);
  });

  testWidgets('request: a draft or a request still waiting on the website is not shown', (tester) async {
    for (final status in ['questionnaire', 'awaiting_payment']) {
      final api = FakeApi({
        'GET /document-requests/r1': (_) => {'id': 'r1', 'title': 'Ijara shartnomasi', 'status': status},
      });
      await tester.pumpWidget(docTestApp(api, const DocumentRequestScreen(requestId: 'r1')));
      await tester.pumpAndSettle();
      expect(find.text(l.documentsNotFound), findsOneWidget, reason: status);
      expect(find.text('Ijara shartnomasi'), findsNothing, reason: status);
      expect(find.byType(FilledButton), findsNothing, reason: status);
      _expectNoPopups();
      await _close(tester);
    }
  });

  testWidgets('request: a document being prepared — status and "Check status" only; the page never POSTs', (
    tester,
  ) async {
    final api = FakeApi({
      'GET /document-requests/r1': (_) => {
        'id': 'r1',
        'title': 'Ijara shartnomasi',
        'status': 'ready_to_generate',
        'work_id': 'LGD-1',
      },
    });
    await tester.pumpWidget(docTestApp(api, const DocumentRequestScreen(requestId: 'r1')));
    await tester.pumpAndSettle();
    expect(find.text(l.documentsGeneratingTitle), findsOneWidget);
    expect(find.text(l.documentsCheckStatus), findsOneWidget);
    expect(find.byType(CaseStepTrack), findsOneWidget);
    await _tapVisible(tester, find.text(l.documentsCheckStatus));
    await tester.pumpAndSettle();
    expect(find.text(l.documentsStillPending), findsOneWidget);
    expect(api.calls.where((c) => !c.startsWith('GET ')), isEmpty);
    await _close(tester);
  });

  testWidgets('request: a ready file — "View the document" and "Share"', (tester) async {
    final api = FakeApi({
      'GET /document-requests/r1': (_) => {
        'id': 'r1',
        'template_id': 't1',
        'title': 'Ijara shartnomasi',
        'status': 'file_ready',
        'contract_file': {'file_name': 'Ijara.pdf'},
      },
    });
    await tester.pumpWidget(docTestApp(api, const DocumentRequestScreen(requestId: 'r1')));
    await tester.pumpAndSettle();

    expect(find.text(l.documentsReady), findsOneWidget);
    expect(find.text(l.documentsKeptInCabinet), findsOneWidget);
    expect(find.text('Ijara.pdf'), findsOneWidget);
    // "Hujjatni ko'rish" (ilova ichida) va "Ulashish".
    expect(find.text(l.documentsDoneView), findsOneWidget);
    expect(find.text(l.documentsShare), findsOneWidget);
    await _close(tester);
  });

  testWidgets('request: the file is not open for the account (402) — one calm line, nothing else', (tester) async {
    final api = FakeApi({
      'GET /document-requests/r1': (_) => {'id': 'r1', 'title': 'Ijara shartnomasi', 'status': 'file_ready'},
      'DOWNLOAD /document-requests/r1/file': (_) => throw ApiError(402, code: 'feature_limit_exhausted'),
    });
    await tester.pumpWidget(docRouterApp(api, const DocumentRequestScreen(requestId: 'r1')));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.text(l.documentsDoneView));
    await tester.pumpAndSettle();
    expect(find.text(l.documentsFeatureOff), findsOneWidget);
    _expectNoPopups();
    expect(find.textContaining('route:'), findsNothing);
    await _close(tester);
  });

  testWidgets('request: "View the document" downloads the file with the token and opens it in the app viewer', (
    tester,
  ) async {
    final api = FakeApi({
      'GET /document-requests/r1': (_) => {
        'id': 'r1',
        'template_id': 't1',
        'title': 'Ijara shartnomasi',
        'status': 'file_ready',
        'contract_file': {'file_name': 'Ijara.pdf'},
      },
    });
    await tester.pumpWidget(_rootApp(api, const DocumentRequestScreen(requestId: 'r1')));
    await tester.pumpAndSettle();

    await _tapVisible(tester, find.text(l.documentsDoneView));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(api.count('DOWNLOAD /document-requests/r1/file'), 1);
    expect(find.byType(DocViewerScreen), findsOneWidget);
    _expectNoPopups();
    // Foydalanuvchining o'z fayli — himoyasiz (ulashish mumkin).
    expect(tester.widget<DocViewerScreen>(find.byType(DocViewerScreen)).args!.protected, isFalse);
    await _close(tester);
  });

  testWidgets('request: lawyer is working — the lawyer in the case card, chat opens the room from GET …/chat', (
    tester,
  ) async {
    final api = FakeApi({
      'GET /document-requests/r1': (_) => {
        'id': 'r1',
        'title': 'Da\'vo arizasi',
        'status': 'lawyer_review',
        'work_id': 'LGD-20261110-B07F12',
        'assigned_lawyer': {'name': 'Dilshod Rahimov'},
        'lawyer_request_active': true,
      },
      'GET /document-requests/r1/chat': (_) => {
        'available': true,
        'room': {'id': 'room-7'},
      },
    });
    await tester.pumpWidget(docRouterApp(api, const DocumentRequestScreen(requestId: 'r1')));
    await tester.pumpAndSettle();

    expect(find.text(l.documentsClaimedTitle), findsOneWidget);
    expect(find.text('Dilshod Rahimov'), findsOneWidget);
    expect(find.text(l.documentsFlowLawyer), findsOneWidget);
    expect(find.text('#LGD-20261110-B07F12'), findsOneWidget);
    // Advokat oqimida birinchi qadam — "So'rov", ikkinchisi — "Qabul".
    expect(find.text(l.documentsFlowStepRequest), findsOneWidget);
    expect(find.text(l.documentsFlowStepAccept), findsOneWidget);
    await _tapVisible(tester, find.text(l.documentsChatOpen));
    await tester.pumpAndSettle();
    expect(find.text('route:/c/chats/room-7'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('request: 404 is a terminal state, not an endless wait', (tester) async {
    final api = FakeApi({});
    await tester.pumpWidget(docTestApp(api, const DocumentRequestScreen(requestId: 'gone')));
    await tester.pumpAndSettle();
    expect(find.text(l.documentsNotFound), findsOneWidget);
    await _close(tester);
  });

  testWidgets('my documents: visible rows only; case cards and compact rows; capsules re-query by mode', (
    tester,
  ) async {
    final api = FakeApi({
      'GET /document-requests/service-flow': (_) => {
        'items': [
          {
            'id': 'r1',
            'mode': 'self',
            'title': 'Ijara shartnomasi.docx',
            'status': 'file_ready',
            'status_label': 'Tayyor',
            'work_id': 'LGD-20260928-F9D03095',
            'file': {'ready': true, 'format': 'pdf'},
            'created_at': '2026-09-28T09:00:00Z',
          },
          {
            'id': 'r2',
            'mode': 'lawyer',
            'title': 'Da\'vo arizasi',
            'status': 'open_pool',
            'payment_gate': {'status': 'pending'},
            'lawyer_request_active': true,
            'created_at': '2026-09-29T09:00:00Z',
          },
          {'id': 'r3', 'mode': 'self', 'title': 'Ishonchnoma', 'status': 'questionnaire'},
          {
            'id': 'r4',
            'mode': 'lawyer',
            'title': 'Shikoyat',
            'status': 'claimed',
            'assigned_lawyer': {'name': 'Dilshod Rahimov'},
            'secure_chat_room_id': 'room-4',
          },
        ],
        'total': 4,
      },
    });
    // Hamma karta quriladi (baland ekran).
    tester.view.physicalSize = const Size(1200, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(docRouterApp(api, const DocumentRequestsScreen()));
    await tester.pumpAndSettle();

    // Qoralama va hali rasmiylashtirilmagan qator ko'rsatilmaydi.
    expect(find.byType(DocFlowTile), findsNWidgets(2));
    expect(find.text('Ijara shartnomasi'), findsOneWidget);
    expect(find.text('Shikoyat'), findsOneWidget);
    expect(find.text('Ishonchnoma'), findsNothing);
    expect(find.text('Da\'vo arizasi'), findsNothing);
    // Jarayondagisida 4 qadamli yo'l va chat; tayyori — ixcham karta.
    expect(find.byType(CaseStepTrack), findsOneWidget);
    expect(find.text(l.documentsDoneView), findsOneWidget);
    expect(api.queries['GET /document-requests/service-flow'], containsPair('limit', 20));

    await _tapVisible(tester, find.text(l.documentsChatOpen));
    await tester.pumpAndSettle();
    expect(find.text('route:/c/chats/room-4'), findsOneWidget);
    GoRouter.of(tester.element(find.text('route:/c/chats/room-4'))).pop();
    await tester.pumpAndSettle();

    // Kapsulalar bitta qatorda (C2): "Advokat bilan" ekran chetida bo'lishi mumkin — avval ko'rinishga suriladi.
    await _tapVisible(tester, find.text(l.documentsTabLawyer));
    await tester.pumpAndSettle();
    expect(api.queries['GET /document-requests/service-flow'], containsPair('mode', 'lawyer'));
    await _close(tester);
  });

  testWidgets('my documents: empty, error and the empty filter state', (tester) async {
    var fail = true;
    final api = FakeApi({
      'GET /document-requests/service-flow': (_) {
        if (fail) throw ApiError(500);
        return {'items': <Object>[], 'total': 0};
      },
    });
    await tester.pumpWidget(docTestApp(api, const DocumentRequestsScreen()));
    await tester.pumpAndSettle();
    expect(find.text(l.commonRetry), findsOneWidget);
    // Filtr har holatda ko'rinadi.
    expect(find.text(l.documentsTabManual), findsOneWidget);

    fail = false;
    await tester.tap(find.text(l.commonRetry));
    await tester.pumpAndSettle();
    expect(find.text(l.documentsEmpty), findsOneWidget);

    await tester.tap(find.text(l.documentsTabAi));
    await tester.pumpAndSettle();
    expect(find.text(l.documentsFlowEmptyMode), findsOneWidget);
    expect(api.queries['GET /document-requests/service-flow'], containsPair('mode', 'ai'));
    await _close(tester);
  });
}
