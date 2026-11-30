import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_request.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_request_not_found_net.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_requests_attention_card.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_requests_count_pill.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_upload_sheet.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'doc_requests_fakes.dart';
import 'doc_requests_test_app.dart';

const _list = 'GET /workspace/document-requests';

Future<AppLocalizations> _pump(WidgetTester tester, DrFakeApi api, Widget child, {bool seller = false}) async {
  await tester.binding.setSurfaceSize(const Size(400, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    drRouterApp(
      Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [child, const Text('end')]),
        ),
      ),
      overrides: drOverrides(api, seller: seller),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  return AppLocalizations.of(tester.element(find.text('end')));
}

void main() {
  group('DocRequestsAttentionCard', () {
    testWidgets('home, one request: title and a blue "Hujjatni yuklash" that opens the upload sheet', (tester) async {
      final api = DrFakeApi({
        _list: (_) => [drJson('r1'), drJson('r2', status: 'fulfilled')],
      });
      final l = await _pump(tester, api, const DocRequestsAttentionCard());
      // So'ragan bitta va ismi bor — ism bilan (advokat ham, yurist ham bo'lishi mumkin).
      expect(find.text(l.docRequestsAttentionOneFrom('Dilnoza Rahimova')), findsOneWidget);
      expect(find.text('«${l.docRequestsPresetPassport}»'), findsOneWidget);
      final up = find.widgetWithText(WideButton, l.docRequestsUpload);
      expect(tester.widget<WideButton>(up).kind, WideButtonKind.primary);
      await tester.tap(up);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(DocUploadSheet), findsOneWidget);
    });

    testWidgets('several: count, titles and "Hujjatlarni ko\'rish" → the page', (tester) async {
      final api = DrFakeApi({
        _list: (_) => [
          drJson('r1', created: '2026-11-21T09:00:00Z'),
          drJson('r2', title: 'Nikoh guvohnomasi', created: '2026-11-21T10:00:00Z'),
        ],
      });
      final l = await _pump(tester, api, const DocRequestsAttentionCard());
      expect(find.text(l.docRequestsAttentionManyFrom('Dilnoza Rahimova', 2)), findsOneWidget);
      expect(find.text('Nikoh guvohnomasi · ${l.docRequestsPresetPassport}'), findsOneWidget);
      await tester.tap(find.text(l.docRequestsOpenList));
      await tester.pumpAndSettle();
      expect(find.text('route:/c/requested-documents'), findsOneWidget);
    });

    testWidgets('title: one named requester — the name; several people or no name — neutral', (tester) async {
      final l = await AppLocalizations.delegate.load(const Locale('uz'));
      DocRequest r(String id, String by) => DocRequest.fromJson(drJson(id, by: by));
      expect(DocRequestsAttentionCard.titleOf(l, [r('a', 'Ali Valiyev')]), 'Ali Valiyev sizdan hujjat so\'radi');
      expect(DocRequestsAttentionCard.titleOf(l, [r('a', '')]), 'Sizdan hujjat so\'raldi');
      expect(DocRequestsAttentionCard.titleOf(l, [r('a', 'Ali'), r('b', 'Vali')]), 'Sizdan 2 ta hujjat so\'raldi');
      expect(DocRequestsAttentionCard.titleOf(l, [r('a', 'Ali'), r('b', 'Ali')]), 'Ali sizdan 2 ta hujjat so\'radi');
      expect(l.docRequestsAttentionOne.toLowerCase(), isNot(contains('advokat')));
    });

    testWidgets('order page: only this lawyer (by id, else by name); tonal button', (tester) async {
      final api = DrFakeApi({
        _list: (_) => [
          drJson('r1', byId: 'u-l1', by: 'Ali'),
          drJson('r2', byId: 'u-l2', by: 'Vali', title: 'Sud qarori'),
          drJson('r3', by: 'Dilnoza  Rahimova', title: 'Ijara shartnomasi'),
        ],
      });
      var l = await _pump(tester, api, const DocRequestsAttentionCard(lawyerUserId: 'u-l2', lawyerName: 'Vali'));
      expect(find.text('«${l.docRequestsPresetCourt}»'), findsOneWidget);
      expect(tester.widget<WideButton>(find.byType(WideButton)).kind, WideButtonKind.tonal);
      l = await _pump(tester, api, const DocRequestsAttentionCard(lawyerUserId: '', lawyerName: 'dilnoza rahimova'));
      expect(find.text('«${l.docRequestsPresetLease}»'), findsOneWidget);
      await _pump(tester, api, const DocRequestsAttentionCard(lawyerUserId: '', lawyerName: ''));
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('nothing pending, or unavailable: no card at all', (tester) async {
      await _pump(
        tester,
        DrFakeApi({
          _list: (_) => [drJson('r1', status: 'fulfilled')],
        }),
        const DocRequestsAttentionCard(),
      );
      expect(find.byType(AppCard), findsNothing);
      await _pump(tester, DrFakeApi({_list: (_) => throw ApiError(403)}), const DocRequestsAttentionCard());
      expect(find.byType(AppCard), findsNothing);
    });

    test('pendingFor rules', () {
      final rows = [
        DocRequest.fromJson(drJson('a', byId: 'x')),
        DocRequest.fromJson(drJson('b', by: 'Ali')),
        DocRequest.fromJson(drJson('c', status: 'fulfilled', byId: 'x')),
      ];
      expect(DocRequestsAttentionCard.pendingFor(rows).map((r) => r.id), ['a', 'b']);
      expect(DocRequestsAttentionCard.pendingFor(rows, lawyerUserId: 'x').map((r) => r.id), ['a']);
      expect(DocRequestsAttentionCard.pendingFor(rows, lawyerUserId: 'x', lawyerName: 'ALI').map((r) => r.id), [
        'a',
        'b',
      ]);
    });
  });

  testWidgets('count pill: number only when > 0, the chevron always', (tester) async {
    await _pump(
      tester,
      DrFakeApi({
        _list: (_) => [drJson('r1'), drJson('r2'), drJson('r3', status: 'fulfilled')],
      }),
      const DocRequestsCountPill(),
    );
    expect(find.text('2'), findsOneWidget);
    await _pump(tester, DrFakeApi({_list: (_) => []}), const DocRequestsCountPill());
    expect(find.text('0'), findsNothing);
    expect(find.byType(Icon), findsOneWidget);
  });

  testWidgets('404 safety net: an incoming workspace id is replaced by its own page', (tester) async {
    final api = DrFakeApi({
      _list: (_) => [drJson('w1')],
    });
    Future<void> pump(String id) async {
      await tester.pumpWidget(
        drRouterApp(
          DocRequestNotFoundNet(requestId: id, child: const Text('not found')),
          overrides: drOverrides(api),
        ),
      );
      await tester.pumpAndSettle();
    }

    await pump('w1');
    expect(find.text('route:/c/requested-documents?focus=w1'), findsOneWidget);
    await pump('other');
    expect(find.text('not found'), findsOneWidget);
  });
}
