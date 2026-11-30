// Advokat ish sahifalari (2026-11-21, v3 "A"): Tezkor so'rovlar, Hujjat
// so'rovlari, Mening ishlarim — ro'yxat va sahifalar; 2026-11-23: qidiruv va
// filtrlar, ish AI vositalari, muharrir manbasi, "Faqat ko'rish", Buyurtmalar
// qidiruvi va bekor qilinganlar guruhi, TH AI kirishlari.
//   flutter test test_preview/seller_work_preview_test.dart → build/previews/seller_work_*.png
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/case_ai_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_pool_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/editor_source.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_upload.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_docs_repository.dart';
import 'package:tezkor_himoya_app/features/seller/ui/assigned_urgent_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/case_detail_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/cases_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/requests_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_document_request_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_documents_list_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_urgent_list_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/doc_pool_card.dart';

import 'fakes/base_fakes.dart';
import 'fakes/seller_work_fakes.dart';
import 'preview_harness.dart';

/// `app_router.dart` dagi yo'llar: ro'yxatlar menyu ustida ("orqaga" bilan),
/// sahifalar ularning ustida.
GoRouter _router(String location) => GoRouter(
  initialLocation: location,
  routes: [
    // Buyurtmalar tabi (pastki menyu ildizi; bu yerda — alohida yo'l).
    GoRoute(path: _ordersTab, builder: (_, _) => const RequestsScreen()),
    GoRoute(
      path: Routes.sellerRequests,
      builder: (_, _) => const Scaffold(),
      routes: [
        GoRoute(
          path: 'urgent',
          builder: (_, _) => const SellerUrgentListScreen(),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, s) => AssignedUrgentScreen(requestId: s.pathParameters['id']!),
            ),
          ],
        ),
        GoRoute(
          path: 'documents',
          builder: (_, _) => const SellerDocumentsListScreen(),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, s) => SellerDocumentRequestScreen(requestId: s.pathParameters['id']!),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/s',
      builder: (_, _) => const Scaffold(),
      routes: [
        GoRoute(
          path: 'cases',
          builder: (_, _) => const CasesScreen(),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, s) => CaseDetailScreen(caseId: s.pathParameters['id']!),
            ),
          ],
        ),
      ],
    ),
  ],
);

const _ordersTab = '/preview/orders-tab';

/// Tarmoqsiz ish AI vositasi.
class _CaseAi implements CaseAiApi {
  _CaseAi({this.error});

  final Object? error;

  @override
  Future<CaseAiResult> run(String caseId, CaseAiTool tool, {List<String> fileVersionIds = const []}) async {
    final e = error;
    if (e != null) throw e;
    return const CaseAiResult(
      id: 'r1',
      result:
          'Yetishmayotgan hujjatlar:\n'
          '1. Ishdan bo\'shatish to\'g\'risidagi buyruq nusxasi\n'
          '2. Mehnat daftarchasi yoki elektron mehnat daftaridan ko\'chirma\n'
          '3. Oxirgi 6 oylik ish haqi ma\'lumotnomasi\n'
          '4. Guvohlarning yozma tushuntirishlari',
    );
  }
}

/// Telefondagi tasdiqlangan natija (bittasi).
class _Store implements CaseAiStore {
  @override
  Future<CaseAiApproved?> read(String userId, String caseId, CaseAiTool tool) async => tool == CaseAiTool.chronology
      ? CaseAiApproved(text: 'Xronologiya', at: DateTime.now().subtract(const Duration(hours: 3)))
      : null;

  @override
  Future<CaseAiApproved> write(String userId, String caseId, CaseAiTool tool, String text, DateTime at) async =>
      CaseAiApproved(text: text, at: at);

  @override
  Future<void> wipe({String keep = ''}) async {}
}

/// Tarmoqsiz muharrir manbalari ([claim] — avval ishni olish kerak).
class _Sources implements EditorSourcesRepository {
  _Sources({this.claim = false});

  final bool claim;

  @override
  Future<EditorSources> sources(String recordId) async {
    if (claim) throw const DocClaimNeeded('/call-center/document-requests/x/claim');
    return EditorSources.fromJson({
      'current_source': 'template',
      'options': [
        {'source_type': 'template'},
        {'source_type': 'blank'},
        {'source_type': 'ai_draft'},
        {'source_type': 'ai_draft', 'available': false},
        {
          'source_type': 'attachment',
          'attachment_id': 'a1',
          'title': 'ishonchnoma_mijoz_varianti.docx',
          'note': 'Mijoz chatda yubordi',
        },
      ],
    }, recordId: recordId);
  }

  @override
  Future<EditorSources> pick(String recordId, EditorSource o) => sources(recordId);

  @override
  Future<EditorSources> upload(String recordId, WorkUpload file, {String note = ''}) => sources(recordId);
}

/// Navbatdagi hujjat so'rovi ([at] — yaratilgan vaqt; 24 soatdan eski —
/// "24 soatdan beri kutmoqda").
DocPoolItem _poolItem(String id, DateTime at) => DocPoolItem.fromJson({
  'id': id,
  'status': 'open_pool',
  'title': 'Mehnat shartnomasi',
  'requested_document_type': 'Mehnat shartnomasini tekshirish',
  'flow': 'review_existing_document',
  'client': {'name': 'Jasur Tursunov'},
  'need': 'Yangi ish joyidagi shartnomani tekshirib bering — sinov muddati va jarimalar bandi.',
  'created_at': at.toIso8601String(),
});

/// Bitta yo'lni chizib saqlaydi.
Future<void> _page(
  WidgetTester tester,
  String name,
  String location, {
  Size size = const Size(393, 852),
  bool dark = false,
  String lang = 'uz',
  bool loading = false,
  bool empty = false,
  double textScale = 1,
  CaseAiApi? caseAi,
  EditorSourcesRepository? sources,
}) async {
  final router = _router(location);
  addTearDown(router.dispose);
  await savePreview(
    tester,
    name,
    const SizedBox(),
    router: router,
    overrides: [
      ...sellerBasePreviewOverrides(),
      ...sellerWorkPreviewOverrides(loading: loading, empty: empty),
      caseAiStoreProvider.overrideWithValue(_Store()),
      editorSourcesRepositoryProvider.overrideWithValue(sources ?? _Sources()),
      caseAiApiProvider.overrideWithValue(caseAi ?? _CaseAi()),
    ],
    size: size,
    dark: dark,
    lang: lang,
    textScale: textScale,
  );
}

/// Daraxt yopiladi: taymerlar (sanoqlar) to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Taymerlar har soniyada yangilanadi — pumpAndSettle o'rniga kadrlar.
Future<void> _settle(WidgetTester tester, [int ms = 1200]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Sahifadagi hamma kapsulani ochadi.
Future<void> _openCapsules(WidgetTester tester) async {
  final capsules = find.byType(InfoCapsule);
  for (var i = 0; i < capsules.evaluate().length; i++) {
    final inks = find.descendant(of: capsules.at(i), matching: find.byType(InkWell));
    if (inks.evaluate().isEmpty) continue;
    final open = tester.widget<InfoCapsule>(capsules.at(i)).initiallyOpen;
    if (open) continue;
    await tester.ensureVisible(inks.first);
    await _settle(tester, 300);
    await tester.tap(inks.first);
    await _settle(tester, 500);
  }
}

void main() {
  setUpAll(loadPreviewFonts);
  final l = lookupAppLocalizations(const Locale('uz'));

  testWidgets('urgent: list, filters, pages, sheet', (tester) async {
    await _page(tester, 'seller_work_urgent_list', Routes.sellerUrgentList, size: const Size(393, 1900));
    await tester.tap(find.text(l.sellerWorkStageCompleted));
    await _settle(tester);
    await captureCurrent(tester, 'seller_work_urgent_list_closed');
    await _close(tester);
    await _page(tester, 'seller_work_urgent_live', Routes.sellerUrgent(sellerWorkPreviewUrgentId));
    await _close(tester);
    await _page(
      tester,
      'seller_work_urgent_live_full',
      Routes.sellerUrgent(sellerWorkPreviewUrgentId),
      size: const Size(393, 2300),
    );
    await _openCapsules(tester);
    await captureCurrent(tester, 'seller_work_urgent_live_full');
    await _close(tester);
    await _page(tester, 'seller_work_urgent_scheduled', Routes.sellerUrgent(sellerWorkPreviewScheduledUrgentId));
    await _close(tester);
    await _page(tester, 'seller_work_urgent_chat', Routes.sellerUrgent('urg-chat'));
    await tester.tap(find.text(l.sellerWorkUrgentCompleteChat));
    await _settle(tester, 1000);
    await captureCurrent(tester, 'seller_work_urgent_complete_sheet');
    await _close(tester);
    await _page(tester, 'seller_work_urgent_done', Routes.sellerUrgent('urg-done'), size: const Size(393, 1300));
    await _close(tester);
    await _page(tester, 'seller_work_urgent_cancelled', Routes.sellerUrgent('urg-cancelled'));
    await _close(tester);
    await _page(tester, 'seller_work_urgent_empty', Routes.sellerUrgentList, empty: true);
    await _close(tester);
    await _page(tester, 'seller_work_urgent_loading', Routes.sellerUrgentList, loading: true);
    await _close(tester);
  });

  testWidgets('documents: pool, active, done, pages', (tester) async {
    await _page(tester, 'seller_work_docs_pool', Routes.sellerDocumentsList, size: const Size(393, 1300));
    await tester.tap(find.text(l.sellerWorkStageActive));
    await _settle(tester);
    await captureCurrent(tester, 'seller_work_docs_active');
    await tester.tap(find.text(l.sellerWorkStageCompleted));
    await _settle(tester);
    await captureCurrent(tester, 'seller_work_docs_done');
    await _close(tester);
    await _page(tester, 'seller_work_doc_claimed', Routes.sellerDocument(sellerWorkPreviewDocumentId));
    await _close(tester);
    await _page(
      tester,
      'seller_work_doc_claimed_full',
      Routes.sellerDocument(sellerWorkPreviewDocumentId),
      size: const Size(393, 3000),
    );
    await _openCapsules(tester);
    await captureCurrent(tester, 'seller_work_doc_claimed_full');
    await _close(tester);
    await _page(tester, 'seller_work_doc_done', Routes.sellerDocument('doc-done'), size: const Size(393, 1100));
    await _close(tester);
    await _page(tester, 'seller_work_doc_legacy', Routes.sellerDocument('doc-legacy'), size: const Size(393, 1500));
    await _close(tester);
    await _page(
      tester,
      'seller_work_doc_claimed_320_text2',
      Routes.sellerDocument(sellerWorkPreviewDocumentId),
      size: const Size(320, 3600),
      textScale: 2,
    );
    await _close(tester);
  });

  testWidgets('cases: list, page, sheet', (tester) async {
    await _page(tester, 'seller_work_cases', Routes.cases, size: const Size(393, 1500));
    await _close(tester);
    await _page(
      tester,
      'seller_work_case_detail',
      Routes.caseDetail(sellerWorkPreviewCaseId),
      size: const Size(393, 1700),
    );
    await _openCapsules(tester);
    await captureCurrent(tester, 'seller_work_case_detail');
    await _close(tester);
    await _page(tester, 'seller_work_case_edit', Routes.caseDetail(sellerWorkPreviewCaseId));
    await tester.tap(find.text(l.sellerWorkV3CaseUpdate));
    await _settle(tester, 1000);
    await captureCurrent(tester, 'seller_work_case_edit');
    await _close(tester);
  });

  testWidgets('dark, russian, narrow and large text', (tester) async {
    await _page(
      tester,
      'seller_work_urgent_list_dark',
      Routes.sellerUrgentList,
      size: const Size(393, 1900),
      dark: true,
    );
    await _close(tester);
    await _page(tester, 'seller_work_doc_claimed_dark', Routes.sellerDocument(sellerWorkPreviewDocumentId), dark: true);
    await _close(tester);
    await _page(tester, 'seller_work_cases_dark', Routes.cases, size: const Size(393, 1500), dark: true);
    await _close(tester);
    await _page(
      tester,
      'seller_work_urgent_list_320_ru',
      Routes.sellerUrgentList,
      size: const Size(320, 1900),
      lang: 'ru',
    );
    await _close(tester);
    await _page(
      tester,
      'seller_work_case_detail_320_en_text13',
      Routes.caseDetail(sellerWorkPreviewCaseId),
      size: const Size(320, 1500),
      lang: 'en',
      textScale: 1.3,
    );
    await _close(tester);
    await _page(
      tester,
      'seller_work_urgent_live_320_text2',
      Routes.sellerUrgent(sellerWorkPreviewUrgentId),
      size: const Size(320, 1700),
      textScale: 2,
    );
    await _close(tester);
    // Kirill oxirida: u `Intl.defaultLocale` ni test oxirigacha o'zgartiradi (pul va sana yozuvi).
    await _page(
      tester,
      'seller_work_docs_pool_320_cyrl',
      Routes.sellerDocumentsList,
      size: const Size(320, 1500),
      lang: 'uz_Cyrl',
    );
    await _close(tester);
  });

  testWidgets('2026-11-23: search, filters, AI tools, editor source, read-only, orders tab', (tester) async {
    // Mening ishlarim: qidiruv va "Holat" oynasi.
    await _page(tester, 'seller_work_cases_search', Routes.cases, size: const Size(393, 1300));
    await tester.enterText(find.byType(TextField).first, 'aziz');
    await _settle(tester, 600);
    await captureCurrent(tester, 'seller_work_cases_search');
    await tester.enterText(find.byType(TextField).first, '');
    await _settle(tester, 600);
    await tester.tap(find.byIcon(AppIcons.filters));
    await _settle(tester, 1000);
    await captureCurrent(tester, 'seller_work_cases_status_sheet');
    await _close(tester);

    // Ish sahifasi: AI vositalari, natija oynasi va xatolar.
    await _page(tester, 'seller_work_case_ai', Routes.caseDetail(sellerWorkPreviewCaseId), size: const Size(393, 1500));
    await tester.ensureVisible(find.text(l.aiWorkCaseTools));
    await tester.tap(find.text(l.aiWorkCaseTools));
    await _settle(tester, 800);
    await captureCurrent(tester, 'seller_work_case_ai');
    await tester.tap(find.text(l.aiWorkCaseToolMissingDocs));
    await _settle(tester, 1200);
    await captureCurrent(tester, 'seller_work_case_ai_result');
    await _close(tester);
    await _page(
      tester,
      'seller_work_case_ai_quota',
      Routes.caseDetail(sellerWorkPreviewCaseId),
      size: const Size(393, 1500),
      caseAi: _CaseAi(error: ApiError(402)),
    );
    await tester.ensureVisible(find.text(l.aiWorkCaseTools));
    await tester.tap(find.text(l.aiWorkCaseTools));
    await _settle(tester, 800);
    await tester.tap(find.text(l.aiWorkCaseToolSummary));
    await _settle(tester, 800);
    await captureCurrent(tester, 'seller_work_case_ai_quota');
    await _close(tester);
    await _page(
      tester,
      'seller_work_case_ai_320_text2',
      Routes.caseDetail(sellerWorkPreviewCaseId),
      size: const Size(320, 2600),
      textScale: 2,
    );
    await tester.ensureVisible(find.text(l.aiWorkCaseTools));
    await tester.tap(find.text(l.aiWorkCaseTools));
    await _settle(tester, 800);
    await captureCurrent(tester, 'seller_work_case_ai_320_text2');
    await _close(tester);

    // Tezkor so'rovlar: filtrlar oynasi va "Faqat ko'rish".
    await _page(tester, 'seller_work_urgent_search', Routes.sellerUrgentList, size: const Size(393, 1500));
    await tester.tap(find.byIcon(AppIcons.filters));
    await _settle(tester, 1000);
    await captureCurrent(tester, 'seller_work_urgent_filters');
    await _close(tester);
    await _page(tester, 'seller_work_urgent_readonly', Routes.sellerUrgent('urg-chat'));
    await _close(tester);

    // Hujjat so'rovlari: 24 soat belgisi, qidiruv, filtrlar va muharrir manbasi.
    final now = DateTime.now().toUtc();
    await savePreview(
      tester,
      'seller_work_docs_late',
      Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DocPoolCard(item: _poolItem('pool-late', now.subtract(const Duration(hours: 26)))),
              const SizedBox(height: 12),
              DocPoolCard(item: _poolItem('pool-fresh', now.subtract(const Duration(minutes: 40)))),
            ],
          ),
        ),
      ),
      overrides: [...sellerBasePreviewOverrides(), ...sellerWorkPreviewOverrides()],
      size: const Size(393, 1000),
    );
    await _close(tester);
    await _page(tester, 'seller_work_docs_search', Routes.sellerDocumentsList, size: const Size(393, 1300));
    await tester.tap(find.byIcon(AppIcons.filters));
    await _settle(tester, 1000);
    await captureCurrent(tester, 'seller_work_docs_filters');
    await _close(tester);
    await _page(
      tester,
      'seller_work_doc_source',
      Routes.sellerDocument(sellerWorkPreviewDocumentId),
      size: const Size(393, 2600),
    );
    await tester.ensureVisible(find.text(l.sellerWorkV3DocEditor));
    await tester.tap(find.text(l.sellerWorkV3DocEditor));
    await _settle(tester, 800);
    await tester.ensureVisible(find.text(l.aiWorkSourceEntry));
    await tester.tap(find.text(l.aiWorkSourceEntry));
    await _settle(tester, 1200);
    await captureCurrent(tester, 'seller_work_doc_source_sheet');
    await _close(tester);
    await _page(
      tester,
      'seller_work_doc_source_claim',
      Routes.sellerDocument(sellerWorkPreviewDocumentId),
      size: const Size(393, 2600),
      dark: true,
      sources: _Sources(claim: true),
    );
    await tester.ensureVisible(find.text(l.sellerWorkV3DocEditor));
    await tester.tap(find.text(l.sellerWorkV3DocEditor));
    await _settle(tester, 800);
    await tester.ensureVisible(find.text(l.aiWorkSourceEntry));
    await tester.tap(find.text(l.aiWorkSourceEntry));
    await _settle(tester, 1200);
    await captureCurrent(tester, 'seller_work_doc_source_claim_dark');
    await _close(tester);

    // Buyurtmalar tabi: qidiruv va "Yakunlangan" ichida bekor qilinganlar.
    await _page(tester, 'seller_work_orders_tab', _ordersTab, size: const Size(393, 1500));
    await tester.tap(find.text(l.sellerWorkStageCompleted));
    await _settle(tester, 1000);
    await captureCurrent(tester, 'seller_work_orders_done_groups');
    await tester.enterText(find.byType(TextField).first, 'xyz');
    await _settle(tester, 600);
    await captureCurrent(tester, 'seller_work_orders_search_empty');
    await _close(tester);
  });
}
