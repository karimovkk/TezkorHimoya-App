import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_upload.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_document_request_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_documents_list_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_compact_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/doc_delivery_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/doc_job_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/doc_pool_card.dart';

import '../../../helpers/app_harness.dart';
import 'work_fakes.dart';

// Hujjat so'rovlari (2026-11-21, advokat v3 "A"): alohida ro'yxat (Yangi ·
// Faol · Yakunlangan) va so'rov sahifasi (ish kartasi, "Hujjatni topshirish"
// qadamlari, kapsulalar). Tarmoq — soxta ApiClient.

const _record = '/lawyers/me/document-requests';

Map<String, dynamic> _pool(String id, String title) => {
  'id': id,
  'status': 'open_pool',
  'title': title,
  'flow': 'template_lawyer_assisted',
  'client': {'name': 'Shahzoda Ergasheva'},
  'need': "Kvartirani 1 yilga ijaraga beraman, depozit bo'lsin",
  'created_at': '2026-11-20T10:00:00Z',
};

Map<String, dynamic> _claimed() => {
  'id': 'lr-1',
  'status': 'claimed',
  'flow': 'template_lawyer_assisted',
  'title': 'Bosh ishonchnoma',
  'need': 'Notarial ishonchnoma kerak',
  'client': {'name': 'Olimova Sevara', 'phone': '+998977771234', 'phone_visible': true},
  'answers': {'full_name': 'Olimova Sevara Akmalovna'},
  'template_file': {'has_file': true, 'file_name': 'shablon.docx', 'download_url': '/files/tpl-1'},
  'meeting_url': '$_record/lr-1/meeting',
  'secure_chat_room': {'id': 'room-d1'},
  'can_open_editor': true,
  'request': {'id': 'req-31', 'status': 'in_review', 'work_id': 'DOC-31'},
};

Map<String, dynamic> _legacy() => {
  'id': 'lr-2',
  'status': 'lawyer_review_requested',
  'title': 'Oldi-sotdi shartnomasi',
  'client': {'name': 'Kamola Ismoilova'},
};

Map<String, dynamic> _done() => {
  'id': 'lr-3',
  'status': 'completed',
  'title': 'Mehnat shartnomasi',
  'client': {'name': 'Doniyor'},
  'request': {
    'id': 'req-19',
    'status': 'file_ready',
    'work_id': 'DOC-19',
    'contract_file': {'file_name': 'xulosa.docx', 'download_url': '/files/doc-19'},
  },
};

Map<String, dynamic> _open() => {
  'id': 'lr-4',
  'status': 'open_pool',
  'title': 'Ishonchnoma',
  'client': {'name': 'Aziz'},
};

Map<String, dynamic> _blocked() => {
  'id': 'lr-5',
  'status': 'claimed',
  'title': 'Shartnoma',
  'can_open_editor': false,
  'can_claim': false,
  'editor_block_reason': 'Muharrir vaqtincha yopiq',
};

FakeWorkApi _api({Map<String, WorkRoute> extra = const {}}) => FakeWorkApi({
  'GET /call-center/document-requests/open': (_, _) => {
    'items': [_pool('p-1', 'Ijara shartnomasi'), _pool('p-2', "Da'vo arizasi")],
  },
  'GET $_record': (_, q) => {
    'items': switch (q?['status']) {
      'completed' => [_done()],
      _ => [_claimed(), _legacy(), _done()],
    },
  },
  for (final r in [_claimed(), _legacy(), _done(), _open(), _blocked()]) 'GET $_record/${r['id']}': (_, _) => r,
  'GET $_record/lr-1/editor': (_, _) => const <String, dynamic>{},
  'GET $_record/lr-4/editor': (_, _) => throw ApiError.fromResponse(409, {
    'detail': 'claim first',
    'claim_url': '/call-center/document-requests/lr-4/claim',
  }),
  ...extra,
});

/// Taymerlar va animatsiyalar — pumpAndSettle o'rniga kadrlar.
Future<void> _frames(WidgetTester tester, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<AppLocalizations> _pump(
  WidgetTester tester,
  Widget screen,
  FakeWorkApi api, {
  List<String> hidden = const [],
}) async {
  await tester.binding.setSurfaceSize(const Size(400, 3200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(appHarness(screen, overrides: workOverrides(api, hidden: hidden)));
  await _frames(tester);
  return AppLocalizations.of(tester.element(find.byType(screen.runtimeType)));
}

/// Ro'yxat va sahifa ilovadagidek yo'llar bilan (olish → sahifa ochiladi).
Future<GoRouter> _pumpRouter(WidgetTester tester, FakeWorkApi api) async {
  await tester.binding.setSurfaceSize(const Size(400, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final router = GoRouter(
    initialLocation: Routes.sellerDocumentsList,
    routes: [
      GoRoute(
        path: Routes.sellerDocumentsList,
        builder: (_, _) => const SellerDocumentsListScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, s) => SellerDocumentRequestScreen(requestId: s.pathParameters['id']!),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: workOverrides(api),
      child: MaterialApp.router(
        theme: AppTheme.light(),
        locale: const Locale('uz'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        routerConfig: router,
      ),
    ),
  );
  await _frames(tester);
  return router;
}

void main() {
  tearDown(() => DocDeliveryCard.debugPicker = null);

  group('list', () {
    testWidgets('2026-11-24: entry is «Hammasi» — the queue, active and completed records in one list', (tester) async {
      final l = await _pump(tester, const SellerDocumentsListScreen(), _api());
      final bar = tester.widget<CapsuleFilterBar<DocJobFilter>>(find.byType(CapsuleFilterBar<DocJobFilter>));
      expect(bar.value, DocJobFilter.all, reason: 'no auto-picked filter');
      expect(find.byType(FilterSwitcher), findsOneWidget);
      expect(find.byType(DocPoolCard), findsNWidgets(2));
      expect(tester.widgetList<DocJobCard>(find.byType(DocJobCard)).map((c) => c.request.id), ['lr-1', 'lr-2']);
      expect(find.byType(CaseCompactCard), findsOneWidget, reason: 'the sent record, compact');
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(top('${l.sellerWorkStageNew}\u00A0· 2'), lessThan(top('${l.sellerWorkStageActive}\u00A0· 2')));
      expect(top('${l.sellerWorkStageActive}\u00A0· 2'), lessThan(top('${l.sellerWorkStageCompleted}\u00A0· 1')));
      expect(tester.takeException(), isNull);
    });

    testWidgets('"New" pool cards with "Take the case"; one row of capsules; the pool count', (tester) async {
      final l = await _pump(tester, const SellerDocumentsListScreen(), _api());
      final bar = tester.widget<CapsuleFilterBar<DocJobFilter>>(find.byType(CapsuleFilterBar<DocJobFilter>));
      expect(bar.items.map((i) => i.label), [
        l.commonAll,
        l.sellerWorkStageNew,
        l.sellerWorkStageActive,
        l.sellerWorkStageCompleted,
      ]);
      expect(bar.items[1].count, 2);
      final fresh = find.descendant(
        of: find.byType(CapsuleFilterBar<DocJobFilter>),
        matching: find.text(l.sellerWorkStageNew),
      );
      await tester.ensureVisible(fresh);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(fresh);
      await _frames(tester);
      expect(find.byType(DocJobCard), findsNothing);
      expect(find.byType(DocPoolCard), findsNWidgets(2));
      expect(find.text(l.sellerWorkDocClaim), findsNWidgets(2));
      expect(find.text(l.sellerKitDocHint), findsNWidgets(2));
      expect(find.text('Ijara shartnomasi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('"Active": own records (not sent) as case cards; "Completed": compact', (tester) async {
      final api = _api();
      final l = await _pump(tester, const SellerDocumentsListScreen(), api);
      await tester.tap(find.text(l.sellerWorkStageActive));
      await _frames(tester);
      final ids = tester.widgetList<DocJobCard>(find.byType(DocJobCard)).map((c) => c.request.id).toList();
      expect(ids, ['lr-1', 'lr-2'], reason: 'the sent record is not among the active ones');
      // Eski yozuv ham advokat tilida: "Hujjatni tayyorlang" (mijozning "Advokat
      // tekshiruviga yuborildi" holati emas) va bitta amal — topshirish sahifasi.
      expect(find.text(l.sellerWorkV3DocPrepare), findsNWidgets(2));
      expect(find.text(l.sellerWorkV3DocLegacyText), findsOneWidget);
      expect(find.text(l.sellerWorkOpenChat), findsOneWidget, reason: 'chat only where there is a room');
      expect(find.text(l.sellerWorkV3DocSteps), findsOneWidget, reason: 'no room: the delivery page is the one action');
      expect(find.byType(CaseStepTrack), findsOneWidget, reason: 'the old record has no pool steps');

      await tester.tap(find.text(l.sellerWorkStageCompleted));
      await _frames(tester);
      expect(api.queries['GET $_record']!.last, {'status': 'completed'});
      expect(find.byType(DocJobCard), findsNothing);
      expect(find.byType(CaseCompactCard), findsOneWidget);
      expect(find.text(l.sellerWorkDocBadgeSent), findsOneWidget);
    });

    testWidgets('claim taken by another lawyer (409): a note, the card goes away', (tester) async {
      final api = _api(
        extra: {
          'POST /call-center/document-requests/p-1/claim': (_, _) =>
              throw ApiError.fromResponse(409, {'detail': 'taken'}),
        },
      );
      await _pumpRouter(tester, api);
      final l = AppLocalizations.of(tester.element(find.byType(SellerDocumentsListScreen)));
      await tester.tap(find.text(l.sellerWorkDocClaim).first);
      await _frames(tester);
      expect(api.count('POST /call-center/document-requests/p-1/claim'), 1);
      expect(find.text(l.sellerWorkDocClaimedByOther), findsOneWidget);
      expect(find.byType(DocPoolCard), findsOneWidget);
    });

    testWidgets('claim refused (403): the button hides, the reason shows', (tester) async {
      final api = _api(
        extra: {
          'POST /call-center/document-requests/p-1/claim': (_, _) =>
              throw ApiError.fromResponse(403, {'detail': "Ruxsat yo'q"}),
        },
      );
      await _pumpRouter(tester, api);
      final l = AppLocalizations.of(tester.element(find.byType(SellerDocumentsListScreen)));
      await tester.tap(find.text(l.sellerWorkDocClaim).first);
      await _frames(tester);
      expect(find.text(l.sellerWorkDocClaim), findsOneWidget, reason: 'only the other card keeps its button');
      expect(find.descendant(of: find.byType(SnackBar), matching: find.text("Ruxsat yo'q")), findsOneWidget);
    });

    testWidgets('claim succeeds: "You took it" and the request page opens', (tester) async {
      final api = _api(
        extra: {
          'POST /call-center/document-requests/p-1/claim': (_, _) => {
            'lawyer_request': {'id': 'lr-1', 'status': 'claimed'},
          },
        },
      );
      final router = await _pumpRouter(tester, api);
      final l = AppLocalizations.of(tester.element(find.byType(SellerDocumentsListScreen)));
      await tester.tap(find.text(l.sellerWorkDocClaim).first);
      await _frames(tester, 16);
      expect(router.state.uri.path, Routes.sellerDocument('lr-1'));
      expect(find.byType(SellerDocumentRequestScreen), findsOneWidget);
      expect(find.text(l.sellerWorkDocClaimedOk), findsOneWidget);
    });

    testWidgets('the pool is closed for the account (403): the reason, not an error', (tester) async {
      final api = FakeWorkApi({
        'GET /call-center/document-requests/open': (_, _) =>
            throw ApiError.fromResponse(403, {'detail': 'Navbat siz uchun yopiq'}),
      });
      final l = await _pump(tester, const SellerDocumentsListScreen(), api);
      // «Hammasi»da yopiq navbat xato hisoblanmaydi (u yerda chizilmaydi) — "Yangi"da sababi.
      expect(find.text('Navbat siz uchun yopiq'), findsNothing);
      final fresh = find.descendant(
        of: find.byType(CapsuleFilterBar<DocJobFilter>),
        matching: find.text(l.sellerWorkStageNew),
      );
      await tester.ensureVisible(fresh);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(fresh);
      await _frames(tester);
      expect(find.text('Navbat siz uchun yopiq'), findsOneWidget);
      expect(find.text(l.commonRetry), findsNothing);
    });

    testWidgets('lawyer_document_requests hidden: lock, no request', (tester) async {
      final api = _api();
      final l = await _pump(tester, const SellerDocumentsListScreen(), api, hidden: const ['lawyer_document_requests']);
      expect(find.text(l.sellerWorkNotAvailable), findsOneWidget);
      expect(api.calls, isEmpty);
    });
  });

  group('page', () {
    testWidgets('claimed: the delivery steps — template, own DOCX, send with a note; no dialogs', (tester) async {
      final api = _api(
        extra: {
          'UPLOAD POST $_record/lr-1/fulfill-file': (_, _) => {
            'file': {'file_name': 'tayyor.docx', 'download_url': '/files/out-1'},
          },
        },
      );
      final l = await _pump(tester, const SellerDocumentRequestScreen(requestId: 'lr-1'), api);
      expect(find.text('Bosh ishonchnoma'), findsOneWidget);
      expect(find.byType(DocDeliveryCard), findsOneWidget);
      expect(find.text(l.sellerWorkV3DocStep1), findsOneWidget);
      expect(find.text(l.sellerWorkV3DocStep2), findsOneWidget);
      expect(find.text(l.sellerWorkV3DocStep3), findsOneWidget);
      expect(find.text('shablon.docx'), findsOneWidget, reason: 'the template to download');
      expect(find.text(l.sellerWorkDocEditorFile), findsOneWidget, reason: "the editor's draft file too");
      // Fayl tanlanmaguncha yuborib bo'lmaydi.
      final send = find.widgetWithText(FilledButton, l.sellerWorkDocFulfillSubmit);
      expect(tester.widget<FilledButton>(send).onPressed, isNull);

      // Faqat DOCX.
      DocDeliveryCard.debugPicker = () async => const [
        WorkUpload(name: 'rasm.png', size: 4, bytes: [1, 2, 3, 4]),
      ];
      await tester.tap(find.text(l.sellerWorkDocChooseFile));
      await _frames(tester, 4);
      expect(find.text(l.sellerWorkDocInvalidFileType), findsOneWidget);

      DocDeliveryCard.debugPicker = () async => const [
        WorkUpload(name: 'tayyor.docx', size: 4, bytes: [1, 2, 3, 4]),
      ];
      await tester.tap(find.text(l.sellerWorkDocChooseFile));
      await _frames(tester, 4);
      expect(find.text(l.sellerWorkDocInvalidFileType), findsNothing);
      await tester.enterText(find.widgetWithText(TextField, l.sellerWorkV3Note), 'Imzolab qaytaring');
      await tester.tap(find.widgetWithText(FilledButton, l.sellerWorkDocFulfillSubmit));
      await _frames(tester, 10);
      expect(api.uploads.single.path, '$_record/lr-1/fulfill-file');
      expect(find.byType(AlertDialog), findsNothing);
      // Yuborildi: qadamlar yo'q, kartada tayyor fayl.
      expect(find.byType(DocDeliveryCard), findsNothing);
      expect(find.text(l.sellerWorkDocFulfilled), findsOneWidget, reason: 'the snack bar');
      expect(find.text(l.sellerWorkDocDeliveredText), findsOneWidget);
      expect(find.text('tayyor.docx'), findsOneWidget);
    });

    testWidgets('not claimed yet (editor 409): "Take the case" in the card; taken by another — a note', (tester) async {
      final api = _api(
        extra: {
          'POST /call-center/document-requests/lr-4/claim': (_, _) => throw ApiError.fromResponse(409, {'detail': 'x'}),
        },
      );
      final l = await _pump(tester, const SellerDocumentRequestScreen(requestId: 'lr-4'), api);
      expect(find.text(l.sellerWorkDocNeedClaimTitle), findsOneWidget);
      expect(find.byType(DocDeliveryCard), findsNothing);
      await tester.tap(find.widgetWithText(FilledButton, l.sellerWorkDocClaim));
      await _frames(tester);
      expect(api.count('POST /call-center/document-requests/lr-4/claim'), 1);
      expect(find.text(l.sellerWorkDocClaimedByOther), findsOneWidget);
      expect(find.widgetWithText(FilledButton, l.sellerWorkDocClaim), findsNothing);
    });

    testWidgets('sent: the final file in the card, no steps, chat history read-only', (tester) async {
      final l = await _pump(tester, const SellerDocumentRequestScreen(requestId: 'lr-3'), _api());
      expect(find.text(l.sellerWorkDocDeliveredText), findsOneWidget);
      expect(find.text('xulosa.docx'), findsOneWidget);
      expect(find.byType(DocDeliveryCard), findsNothing);
    });

    testWidgets('editor closed: the server reason and "Retry", no steps', (tester) async {
      final l = await _pump(tester, const SellerDocumentRequestScreen(requestId: 'lr-5'), _api());
      expect(find.text(l.sellerWorkDocBlockedTitle), findsOneWidget);
      expect(find.text('Muharrir vaqtincha yopiq'), findsOneWidget);
      expect(find.text(l.commonRetry), findsOneWidget);
      expect(find.byType(DocDeliveryCard), findsNothing);
    });

    testWidgets('an old (pre-pool) record: the delivery steps, no editor or meeting', (tester) async {
      final l = await _pump(tester, const SellerDocumentRequestScreen(requestId: 'lr-2'), _api());
      expect(find.byType(DocDeliveryCard), findsOneWidget);
      expect(find.text(l.sellerWorkV3DocEditor), findsNothing);
      expect(find.text(l.sellerWorkV3DocMeeting), findsNothing);
      // Shablon fayli yo'q — "Shablonni yuklab oling" qadami umuman yo'q (bajarilgan deb ko'rinmaydi).
      expect(find.text(l.sellerWorkV3DocStep1), findsNothing);
      expect(find.text(l.sellerWorkV3DocStep2), findsOneWidget);
      expect(find.text(l.sellerWorkDocNoTemplate), findsNothing);
    });
  });

  group('2026-11-23: search, filters, 24 h badge, TH AI and the editor source', () {
    Future<void> openFilters(WidgetTester tester, AppLocalizations l) async {
      await tester.tap(find.byIcon(AppIcons.filters));
      await _frames(tester, 6);
    }

    testWidgets('search and the work-type filter narrow the pool; nothing found — the filter text', (tester) async {
      final api = _api(
        extra: {
          'GET /call-center/document-requests/open': (_, _) => {
            'items': [
              _pool('p-1', 'Ijara shartnomasi'),
              {
                ..._pool('p-2', "Da'vo arizasi"),
                'flow': 'custom_from_scratch',
                'client': {'name': 'Gulnora'},
              },
            ],
          },
        },
      );
      final l = await _pump(tester, const SellerDocumentsListScreen(), api);
      expect(find.byType(DocPoolCard), findsNWidgets(2));
      await tester.enterText(find.byType(TextField).first, 'gulnora');
      await _frames(tester, 4);
      expect(find.byType(DocPoolCard), findsOneWidget);
      expect(find.text("Da'vo arizasi"), findsOneWidget);
      // Kirill bilan ham (normallashtirish).
      await tester.enterText(find.byType(TextField).first, 'ижара');
      await _frames(tester, 4);
      expect(find.text('Ijara shartnomasi'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, '');
      await _frames(tester, 4);

      await openFilters(tester, l);
      await tester.tap(find.text(l.sellerWorkFlowScratch).last);
      await _frames(tester, 2);
      await tester.tap(find.text(l.aiWorkFilterShow));
      await _frames(tester, 6);
      expect(find.byType(DocPoolCard), findsOneWidget);
      expect(find.text("Da'vo arizasi"), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'yoq narsa');
      await _frames(tester, 4);
      expect(find.text(l.aiWorkEmptyFiltered), findsOneWidget);
      expect(api.count('GET /call-center/document-requests/open'), 1, reason: 'filters work on the loaded list');
    });

    testWidgets('a pool request older than 24 h shows "waiting over 24 hours"', (tester) async {
      final now = DateTime.now().toUtc();
      final api = _api(
        extra: {
          'GET /call-center/document-requests/open': (_, _) => {
            'items': [
              {..._pool('p-1', 'Eski'), 'created_at': now.subtract(const Duration(hours: 30)).toIso8601String()},
              {..._pool('p-2', 'Yangi'), 'created_at': now.subtract(const Duration(hours: 2)).toIso8601String()},
            ],
          },
        },
      );
      final l = await _pump(tester, const SellerDocumentsListScreen(), api);
      expect(find.text(l.aiWorkDocLate), findsOneWidget);
    });

    testWidgets('the list and the request page carry the TH AI entry (with the chat room on the page)', (tester) async {
      final l = await _pump(tester, const SellerDocumentRequestScreen(requestId: 'lr-1'), _api());
      expect(find.bySemanticsLabel(l.aiWorkAskAi), findsOneWidget);
      expect(find.text(l.lawyerAiTitle), findsOneWidget, reason: 'the "TH AI" capsule in the app bar');
    });

    testWidgets('editor source: available options only, the current one marked; picking re-reads the editor', (
      tester,
    ) async {
      final api = _api(
        extra: {
          'GET $_record/lr-1/editor/sources': (_, _) => {
            'record_id': 'lr-1',
            'current_source': 'template',
            'options': [
              {'source_type': 'template', 'title': 'Toza shablon'},
              {'source_type': 'blank'},
              {'source_type': 'ai_draft', 'available': false},
              {'source_type': 'attachment', 'attachment_id': 'att-9', 'title': 'pasport.docx', 'note': 'Mijoz yukladi'},
            ],
          },
          'POST $_record/lr-1/editor/source': (body, _) => {'record_id': 'lr-1', 'current_source': 'attachment'},
        },
      );
      final l = await _pump(tester, const SellerDocumentRequestScreen(requestId: 'lr-1'), api);
      await tester.ensureVisible(find.text(l.sellerWorkV3DocEditor));
      await tester.tap(find.text(l.sellerWorkV3DocEditor));
      await _frames(tester, 6);
      await tester.ensureVisible(find.text(l.aiWorkSourceEntry));
      await tester.tap(find.text(l.aiWorkSourceEntry));
      await _frames(tester, 8);
      expect(find.text(l.aiWorkSourceTitle), findsOneWidget);
      expect(find.text('Toza shablon'), findsOneWidget);
      expect(find.text(l.aiWorkSourceCurrent), findsOneWidget);
      expect(find.text(l.aiWorkSourceBlank), findsOneWidget);
      expect(find.text(l.aiWorkSourceAiDraft), findsNothing, reason: 'unavailable options are not shown');
      expect(find.text('pasport.docx'), findsOneWidget);
      expect(find.text(l.aiWorkSourceUpload), findsOneWidget);
      final editorReads = api.count('GET $_record/lr-1/editor');
      await tester.tap(find.text('pasport.docx'));
      await _frames(tester, 10);
      expect(api.bodies['POST $_record/lr-1/editor/source'], {'source_type': 'attachment', 'attachment_id': 'att-9'});
      expect(find.text(l.aiWorkSourceTitle), findsNothing, reason: 'the sheet closes');
      expect(find.text(l.aiWorkSourceChanged), findsOneWidget);
      expect(api.count('GET $_record/lr-1/editor'), greaterThan(editorReads), reason: 'the old session was closed');
    });

    testWidgets('editor source on an unclaimed record (409): "Take the case", then the options load', (tester) async {
      var claimed = false;
      final api = _api(
        extra: {
          'GET $_record/lr-1/editor/sources': (_, _) {
            if (!claimed) {
              throw ApiError.fromResponse(409, {
                'detail': {
                  'message': 'Editor ochishdan oldin ishni pooldan olish kerak',
                  'claim_url': '/call-center/document-requests/lr-1/claim',
                  'status': 'open_pool',
                },
              });
            }
            return {
              'options': [
                {'source_type': 'blank'},
              ],
            };
          },
          'POST /call-center/document-requests/lr-1/claim': (_, _) {
            claimed = true;
            return {'record_id': 'lr-1'};
          },
        },
      );
      final l = await _pump(tester, const SellerDocumentRequestScreen(requestId: 'lr-1'), api);
      await tester.ensureVisible(find.text(l.sellerWorkV3DocEditor));
      await tester.tap(find.text(l.sellerWorkV3DocEditor));
      await _frames(tester, 6);
      await tester.ensureVisible(find.text(l.aiWorkSourceEntry));
      await tester.tap(find.text(l.aiWorkSourceEntry));
      await _frames(tester, 8);
      expect(find.text(l.aiWorkSourceClaimFirst), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, l.sellerWorkDocClaim).last);
      await _frames(tester, 10);
      expect(api.count('POST /call-center/document-requests/lr-1/claim'), 1);
      expect(find.text(l.aiWorkSourceBlank), findsOneWidget, reason: 'the sources are read again');
    });
  });
}
