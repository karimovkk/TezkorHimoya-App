import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_request.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_file_chip.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_request_card.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_request_track.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import '../../helpers/app_harness.dart';
import 'doc_requests_fakes.dart';

// So'rov kartasi (2026-11-21, tasdiqlangan mijoz uslubi): kutilayotgani — ish
// kartasi (qadamlar va bitta amal), yuborilgan va yopilgani — ixcham karta
// (holat doirasi va holat qatori), bo'lim ichida — hammasi ixcham qator.

DocRequest _req(String id, {String status = 'requested', Map<String, dynamic>? file, String created = ''}) =>
    DocRequest.fromJson(
      drJson(id, status: status, file: file, created: created.isEmpty ? '2026-11-21T09:05:00Z' : created),
    );

/// [request] ni ([value] orqali almashtirib bo'ladigan) kartada ko'rsatadi.
Future<AppLocalizations> _pump(
  WidgetTester tester,
  ValueNotifier<DocRequest> value, {
  bool seller = false,
  bool compact = false,
  bool reduceMotion = false,
}) async {
  await tester.binding.setSurfaceSize(const Size(400, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    appHarness(
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
          child: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ValueListenableBuilder<DocRequest>(
                  valueListenable: value,
                  builder: (_, r, _) =>
                      DocRequestCard(request: r, seller: seller, compact: compact, onUpload: () {}, onOpen: () {}),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return AppLocalizations.of(tester.element(find.byType(DocRequestCard)));
}

String _when(DateTime? d) => DocRequestTrack.whenOf(d!, 'uz');

CaseStepNode _node(WidgetTester tester) => tester.widget<CaseStepNode>(
  find.descendant(of: find.byType(DocRequestCard), matching: find.byType(CaseStepNode)).first,
);

void main() {
  testWidgets('pending, client: work card — steps, the lawyer\'s note and one blue upload button', (tester) async {
    final r = ValueNotifier(DocRequest.fromJson(drJson('p1', message: 'Ikkala tomoni ham')));
    final l = await _pump(tester, r);
    expect(find.byType(AppCard), findsOneWidget);
    expect(find.byType(DocRequestTrack), findsOneWidget);
    expect(find.text(l.docRequestsFrom('Dilnoza Rahimova')), findsOneWidget);
    expect(find.text('Ikkala tomoni ham'), findsOneWidget);
    final upload = tester.widget<WideButton>(find.widgetWithText(WideButton, l.docRequestsUpload));
    expect(upload.kind ?? WideButtonKind.primary, WideButtonKind.primary);
    expect(find.byType(WideButton), findsOneWidget);
  });

  testWidgets('pending, lawyer: steps only — no second "waiting" line under them', (tester) async {
    final r = ValueNotifier(_req('p1'));
    final l = await _pump(tester, r, seller: true);
    expect(find.byType(DocRequestTrack), findsOneWidget);
    expect(find.text(l.docRequestsStepWaiting), findsOneWidget, reason: 'said once, by the steps');
    expect(find.byType(WideButton), findsNothing);
    expect(
      find.text(l.docRequestsFrom('Dilnoza Rahimova')),
      findsNothing,
      reason: 'the client name is the group title',
    );
  });

  testWidgets('sent: compact card — dark status circle, "Yuborildi · date", the file and a tonal "Ko\'rish"', (
    tester,
  ) async {
    final r = ValueNotifier(
      DocRequest.fromJson(
        drJson('s1', status: 'fulfilled', file: {...drFile(), 'uploaded_at': '2026-11-21T10:00:00Z'}),
      ),
    );
    final l = await _pump(tester, r);
    expect(find.byType(DocRequestTrack), findsNothing);
    expect(_node(tester).state, CaseNodeState.passed);
    expect(_node(tester).closed, isFalse);
    expect(find.text('${l.docRequestsStepSent}\u00A0· ${_when(r.value.fulfilledAt)}'), findsOneWidget);
    expect(find.text(l.docRequestsFrom('Dilnoza Rahimova')), findsOneWidget);
    expect(find.byType(DocFileChip), findsOneWidget);
    final view = tester.widget<WideButton>(find.widgetWithText(WideButton, l.docRequestsView));
    expect(view.kind, WideButtonKind.tonal);
    expect(view.onPressed, isNotNull);
  });

  testWidgets('closed: compact card — grey ×; the client sees "Yopilgan", the lawyer also when it was asked', (
    tester,
  ) async {
    final r = ValueNotifier(_req('c1', status: 'cancelled'));
    final l = await _pump(tester, r);
    expect(find.byType(DocRequestTrack), findsNothing);
    expect(_node(tester).closed, isTrue);
    expect(find.text(l.docRequestsClosed), findsOneWidget, reason: '"… so\'radi" is already said above');
    expect(find.byType(WideButton), findsNothing);

    await _pump(tester, r, seller: true);
    expect(
      find.text('${l.docRequestsClosed}\u00A0· ${l.docRequestsAskedAt(_when(r.value.createdAt))}'),
      findsOneWidget,
    );
  });

  testWidgets('inside the order section: compact rows, pending — blue circle and "Kutilmoqda · So\'raldi: …"', (
    tester,
  ) async {
    final r = ValueNotifier(_req('p1'));
    final l = await _pump(tester, r, seller: true, compact: true);
    expect(find.byType(AppCard), findsNothing);
    expect(find.byType(DocRequestTrack), findsNothing);
    expect(_node(tester).state, CaseNodeState.current);
    expect(_node(tester).size, DocRequestCard.compactNode);
    expect(
      find.text('${l.docRequestsStepWaiting}\u00A0· ${l.docRequestsAskedAt(_when(r.value.createdAt))}'),
      findsOneWidget,
    );

    r.value = DocRequest.fromJson(drJson('p1', status: 'fulfilled', file: drFile()));
    await tester.pumpAndSettle();
    expect(find.text(l.docRequestsStepSent), findsOneWidget);
    expect(find.widgetWithText(InlineAction, l.docRequestsView), findsOneWidget, reason: 'a small link in the section');
  });

  testWidgets('status change: the old look fades out, the new one stays alone; reduce motion — at once', (
    tester,
  ) async {
    final r = ValueNotifier(_req('p1'));
    final l = await _pump(tester, r, seller: true);
    expect(find.byType(DocRequestTrack), findsOneWidget);

    r.value = DocRequest.fromJson(drJson('p1', status: 'fulfilled', file: drFile()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // O'tish paytida ikkalasi bor (biri so'nmoqda) ...
    expect(find.byType(DocRequestTrack), findsOneWidget);
    expect(find.text(l.docRequestsStepSent), findsOneWidget);
    await tester.pumpAndSettle();
    // ... keyin faqat yangisi.
    expect(find.byType(DocRequestTrack), findsNothing);
    expect(find.text(l.docRequestsStepSent), findsOneWidget);
    expect(find.byType(DocFileChip), findsOneWidget);

    final still = ValueNotifier(_req('p2'));
    await _pump(tester, still, seller: true, reduceMotion: true);
    still.value = DocRequest.fromJson(drJson('p2', status: 'fulfilled', file: drFile()));
    // Vaqt o'tmasdan (kadrlar orasida 0 ms) — eskisi darhol yo'q.
    await tester.pump();
    await tester.pump();
    expect(find.byType(DocRequestTrack), findsNothing);
    expect(find.byType(DocFileChip), findsOneWidget);
  });
}
