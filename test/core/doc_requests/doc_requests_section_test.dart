import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_request_card.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_request_sheet.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_request_track.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_requests_poller.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_requests_section.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'doc_requests_fakes.dart';
import 'doc_requests_test_app.dart';

const _list = 'GET /workspace/document-requests';

Future<AppLocalizations> _pump(
  WidgetTester tester,
  DrFakeApi api, {
  String client = 'u-c',
  bool canRequest = true,
  bool enabled = true,
}) async {
  await tester.binding.setSurfaceSize(const Size(400, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    drRouterApp(
      Scaffold(
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DocRequestsSection.seller(clientUserId: client, clientName: 'Aziz Karimov', canRequest: canRequest),
            const Text('below'),
          ],
        ),
      ),
      overrides: drOverrides(api, seller: true, enabled: enabled),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  return AppLocalizations.of(tester.element(find.text('below')));
}

void main() {
  testWidgets('only this client\'s requests (max 3), pending first; "Barchasi" opens the seller page', (tester) async {
    final api = DrFakeApi({
      _list: (_) => [
        drJson('a', client: 'u-c', title: 'Sud qarori', status: 'fulfilled', file: drFile()),
        drJson('b', client: 'u-c', title: 'Pasport nusxasi'),
        drJson('c', client: 'u-other', title: 'Ijara shartnomasi'),
        drJson('d', client: 'u-c', title: 'Mehnat shartnomasi', created: '2026-11-21T12:00:00Z'),
        drJson('e', client: 'u-c', title: 'Eski', status: 'fulfilled', created: '2026-11-01T12:00:00Z'),
      ],
    });
    final l = await _pump(tester, api);
    expect(find.text(l.docRequestsSectionTitle), findsOneWidget);
    expect(find.byType(DocRequestCard), findsNWidgets(3));
    expect(find.text(l.docRequestsPresetLease), findsNothing, reason: 'another client');
    final titles = tester.widgetList<DocRequestCard>(find.byType(DocRequestCard)).map((c) => c.request.id).toList();
    expect(titles, ['d', 'b', 'a']);
    expect(find.text('${l.docRequestsSummaryWaiting(2)} · ${l.docRequestsSummarySent(2)}'), findsOneWidget);
    // Bo'lim ichida qadamlar yo'q — har qatorda bitta holat qatori (kutilayotganida — so'ralgan vaqti bilan).
    expect(find.byType(DocRequestTrack), findsNothing);
    final waiting = find.byWidgetPredicate(
      (w) => w is Text && (w.data ?? '').startsWith('${l.docRequestsStepWaiting}\u00A0· ${l.docRequestsAskedAt('')}'),
    );
    expect(waiting, findsNWidgets(2));
    expect(find.text(l.docRequestsStepSent), findsOneWidget, reason: 'sent without a date in the fixture');
    // Bo'lim ichida "Ko'rish" — ixcham havola; yagona keng tugma — "Hujjat so'rash".
    expect(find.widgetWithText(InlineAction, l.docRequestsView), findsOneWidget);
    expect(find.byType(WideButton), findsOneWidget);
    await tester.tap(find.text(l.docRequestsAll));
    await tester.pumpAndSettle();
    expect(find.text('route:/s/doc-requests?client=u-c'), findsOneWidget);
  });

  testWidgets('three or fewer: everything is shown, no "Barchasi"', (tester) async {
    final api = DrFakeApi({
      _list: (_) => [drJson('a', client: 'u-c'), drJson('b', client: 'u-c', title: 'Sud qarori')],
    });
    final l = await _pump(tester, api);
    expect(find.byType(DocRequestCard), findsNWidgets(2));
    expect(find.text(l.docRequestsAll), findsNothing);
  });

  testWidgets('empty: one muted line and the tonal "Hujjat so\'rash" — opens the sheet', (tester) async {
    final api = DrFakeApi({_list: (_) => []});
    final l = await _pump(tester, api);
    expect(find.text(l.docRequestsSectionNone), findsOneWidget);
    expect(find.text(l.docRequestsSectionEmpty), findsOneWidget);
    final ask = find.widgetWithText(WideButton, l.docRequestsAsk);
    expect(tester.widget<WideButton>(ask).kind, WideButtonKind.tonal);
    await tester.tap(ask);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(DocRequestSheet), findsOneWidget);
  });

  testWidgets('closed order: no button', (tester) async {
    final api = DrFakeApi({_list: (_) => []});
    final l = await _pump(tester, api, canRequest: false);
    expect(find.text(l.docRequestsAsk), findsNothing);
  });

  testWidgets('no client id, disabled or unavailable — nothing at all', (tester) async {
    var api = DrFakeApi({_list: (_) => []});
    await _pump(tester, api, client: '');
    expect(find.byType(InfoCapsule), findsNothing);
    await _pump(tester, api, enabled: false);
    expect(find.byType(InfoCapsule), findsNothing);
    api = DrFakeApi({_list: (_) => throw ApiError(403)});
    await _pump(tester, api);
    expect(find.byType(InfoCapsule), findsNothing);
  });

  testWidgets('error: compact retry inside the capsule', (tester) async {
    var fail = true;
    final api = DrFakeApi({_list: (_) => fail ? throw ApiError(500) : []});
    final l = await _pump(tester, api);
    expect(find.text(l.commonRetry), findsOneWidget);
    fail = false;
    await tester.tap(find.text(l.commonRetry));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text(l.docRequestsSectionEmpty), findsOneWidget);
  });

  testWidgets('polling every 15 s only while something is pending; stops when it is sent', (tester) async {
    var sent = false;
    final api = DrFakeApi({
      _list: (_) => [drJson('b', client: 'u-c', status: sent ? 'fulfilled' : 'requested')],
    });
    final l = await _pump(tester, api);
    final poller = tester.state(find.byType(DocRequestsPoller)) as dynamic;
    expect(poller.debugRunning as bool, isTrue);
    final before = api.count(_list);
    await tester.pump(const Duration(seconds: 15));
    await tester.pump(const Duration(milliseconds: 50));
    expect(api.count(_list), before + 1);
    sent = true;
    await tester.pump(const Duration(seconds: 15));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text(l.docRequestsSummarySent(1)), findsOneWidget);
    expect(poller.debugRunning as bool, isFalse);
    final after = api.count(_list);
    await tester.pump(const Duration(seconds: 31));
    expect(api.count(_list), after);
  });
}
