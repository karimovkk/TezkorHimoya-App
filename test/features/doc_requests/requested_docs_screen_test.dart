import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_request_card.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_upload_sheet.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/features/doc_requests/ui/requested_docs_screen.dart';

import '../../core/doc_requests/doc_requests_fakes.dart';
import '../../core/doc_requests/doc_requests_test_app.dart';

const _list = 'GET /workspace/document-requests';

Future<AppLocalizations> _pump(WidgetTester tester, DrFakeApi api, {String focus = '', bool settle = true}) async {
  await tester.binding.setSurfaceSize(const Size(400, 1800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  // Avvalgi ProviderScope (va uning ro'yxati) tashlanadi.
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(drRouterApp(RequestedDocsScreen(focus: focus), overrides: drOverrides(api)));
  if (settle) {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
  return AppLocalizations.of(tester.element(find.byType(RequestedDocsScreen)));
}

void main() {
  testWidgets('groups: "Yuborish kerak", "Yuborilganlar", "Yopilganlar"; the page asks again on open', (tester) async {
    final api = DrFakeApi({
      _list: (_) => [
        drJson('s1', status: 'fulfilled', file: drFile()),
        drJson('p1', message: 'Ikkala tomoni ham aniq ko\'rinsin'),
        drJson('c1', status: 'cancelled', title: 'Eski so\'rov'),
      ],
    });
    final l = await _pump(tester, api);
    expect(find.text(l.docRequestsToSend), findsOneWidget);
    expect(find.text(l.docRequestsSentSection), findsOneWidget);
    expect(find.text(l.docRequestsClosedSection), findsOneWidget);
    expect(find.byType(DocRequestCard), findsNWidgets(3));
    expect(find.text(l.docRequestsUpload), findsOneWidget);
    expect(find.text(l.docRequestsView), findsOneWidget);
    expect(find.text(l.docRequestsFrom('Dilnoza Rahimova')), findsNWidgets(3));
    expect(find.text('Ikkala tomoni ham aniq ko\'rinsin'), findsOneWidget);
    expect(api.count(_list), 1, reason: 'the first open shares the initial load');
  });

  testWidgets('upload opens the sheet; view downloads with Bearer from the API path only', (tester) async {
    final temp = Directory.systemTemp.createTempSync('dr_open');
    const paths = MethodChannel('plugins.flutter.io/path_provider');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(paths, (_) async => temp.path);
    addTearDown(() {
      messenger.setMockMethodCallHandler(paths, null);
      temp.deleteSync(recursive: true);
    });
    final opened = <String>[];
    final old = FileOpener.systemOpen;
    FileOpener.systemOpen = (p) async {
      opened.add(p);
      return true;
    };
    addTearDown(() => FileOpener.systemOpen = old);
    final api = DrFakeApi({
      _list: (_) => [
        drJson(
          's1',
          status: 'fulfilled',
          file: drFile(url: 'https://evil.example.com/f', mime: 'application/zip'),
        ),
        drJson(
          's2',
          status: 'fulfilled',
          file: drFile(url: '/workspace/files/f2/download', mime: 'text/plain'),
        ),
        drJson('p1'),
      ],
      'DOWNLOAD /workspace/files/f2/download': (_) =>
          const DownloadedFile(bytes: [1, 2, 3], fileName: 'izoh.txt', contentType: 'text/plain'),
    });
    final l = await _pump(tester, api);
    await tester.tap(find.text(l.docRequestsUpload));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(DocUploadSheet), findsOneWidget);
    await tester.tap(find.text(l.commonBack));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Begona domen — yuklanmaydi, xabar chiqadi.
    await tester.tap(find.text(l.docRequestsView).first);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    expect(api.calls.where((c) => c.startsWith('DOWNLOAD')), isEmpty);
    expect(find.text(l.docRequestsOpenFailed), findsOneWidget);

    // API yo'li — Bearer bilan yuklanadi va ochiladi.
    await tester.tap(find.text(l.docRequestsView).last);
    // Haqiqiy fayl yozish (vaqtinchalik nusxa) — haqiqiy vaqt kerak.
    for (var i = 0; i < 10 && opened.isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
    }
    expect(api.calls, contains('DOWNLOAD /workspace/files/f2/download'));
    expect(opened, hasLength(1));
  });

  testWidgets('focus: scrolls to the request and outlines it once', (tester) async {
    final api = DrFakeApi({
      _list: (_) => [
        for (var i = 0; i < 6; i++) drJson('p$i', created: '2026-11-21T1$i:00:00Z'),
        drJson('target', status: 'fulfilled', title: 'Sud qarori', file: drFile()),
      ],
    });
    await _pump(tester, api, focus: 'target');
    final card = tester.widget<DocRequestCard>(
      find.byWidgetPredicate((w) => w is DocRequestCard && w.request.id == 'target'),
    );
    expect(card.highlight, isTrue);
    final rect = tester.getRect(find.byWidgetPredicate((w) => w is DocRequestCard && w.request.id == 'target'));
    expect(rect.top, lessThan(1800), reason: 'scrolled into view');
  });

  testWidgets('states: loading, error with retry, offline, empty, unavailable with retry', (tester) async {
    final gate = Completer<Object?>();
    var api = DrFakeApi({_list: (_) => gate.future});
    await _pump(tester, api, settle: false);
    await tester.pump();
    expect(find.byType(ErrorView), findsNothing);
    expect(find.byType(DocRequestCard), findsNothing);
    gate.complete([]);
    await tester.pump(const Duration(milliseconds: 300));

    var fail = true;
    api = DrFakeApi({
      _list: (_) => fail ? throw ApiError(500) : [drJson('p1')],
    });
    var l = await _pump(tester, api);
    expect(find.byType(ErrorView), findsOneWidget);
    fail = false;
    await tester.tap(find.text(l.commonRetry));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(DocRequestCard), findsOneWidget);

    api = DrFakeApi({_list: (_) => throw ApiError.network()});
    l = await _pump(tester, api);
    expect(find.text(l.commonOfflineTitle), findsOneWidget);

    api = DrFakeApi({_list: (_) => []});
    l = await _pump(tester, api);
    expect(find.text(l.docRequestsEmptyTitle), findsOneWidget);
    expect(find.text(l.docRequestsEmptyText), findsOneWidget);

    var blocked = true;
    api = DrFakeApi({
      _list: (_) => blocked ? throw ApiError(403) : [drJson('p1')],
    });
    l = await _pump(tester, api);
    expect(find.text(l.docRequestsUnavailable), findsOneWidget);
    expect(find.byType(EmptyView), findsOneWidget);
    final before = api.count(_list);
    blocked = false;
    await tester.tap(find.text(l.commonRetry));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(api.count(_list), before + 1);
    expect(find.byType(DocRequestCard), findsOneWidget);
  });
}
