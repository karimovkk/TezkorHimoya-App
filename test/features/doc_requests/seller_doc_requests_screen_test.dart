import 'package:tezkor_himoya_app/core/utils/file_opener.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:flutter/services.dart';

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_request_card.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_request_sheet.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/features/doc_requests/ui/seller_doc_requests_screen.dart';

import '../../core/doc_requests/doc_requests_fakes.dart';
import '../../core/doc_requests/doc_requests_test_app.dart';

const _list = 'GET /workspace/document-requests';
const _clients = 'GET /lawyers/me/clients';

Future<AppLocalizations> _pump(WidgetTester tester, DrFakeApi api, {String client = ''}) async {
  await tester.binding.setSurfaceSize(const Size(400, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    drRouterApp(SellerDocRequestsScreen(client: client), overrides: drOverrides(api, seller: true)),
  );
  await _settle(tester);
  return AppLocalizations.of(tester.element(find.byType(SellerDocRequestsScreen)));
}

Future<void> _settle(WidgetTester tester, [int frames = 8]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder _pill(String label) =>
    find.descendant(of: find.byType(CapsuleFilterBar<SellerDocFilter>), matching: find.text(label));

void main() {
  final rows = [
    drJson('a', client: 'u1', clientName: 'Aziz Karimov'),
    drJson('b', client: 'u1', clientName: 'Aziz Karimov', status: 'fulfilled', file: drFile()),
    drJson('c', client: 'u2', clientName: 'Malika Sobirova', title: 'Sud qarori'),
  ];

  testWidgets('grouped by client, filter counts, switching filters', (tester) async {
    final api = DrFakeApi({_list: (_) => rows});
    final l = await _pump(tester, api);
    expect(api.queries[_list], {'role': 'requester'});
    expect(find.text('Aziz Karimov'), findsOneWidget);
    expect(find.text('Malika Sobirova'), findsOneWidget);
    expect(find.byType(DocRequestCard), findsNWidgets(3));
    expect(_pill(l.docRequestsFilterAll), findsOneWidget);
    expect(
      tester.widget<CapsuleFilterBar<SellerDocFilter>>(find.byType(CapsuleFilterBar<SellerDocFilter>)).value,
      SellerDocFilter.all,
      reason: '2026-11-24: entry is «Hammasi»',
    );
    await tester.ensureVisible(_pill(l.docRequestsFilterPending));
    await _settle(tester, 3);
    await tester.tap(_pill(l.docRequestsFilterPending));
    // Ro'yxat silliq almashadi (FilterSwitcher) — eski ro'yxat so'nib bo'lguncha.
    await _settle(tester, 6);
    expect(find.byType(DocRequestCard), findsNWidgets(2));
    await tester.ensureVisible(_pill(l.docRequestsFilterSent));
    await _settle(tester, 3);
    await tester.tap(_pill(l.docRequestsFilterSent));
    await _settle(tester, 6);
    expect(find.byType(DocRequestCard), findsOneWidget);
    expect(find.text(l.docRequestsView), findsOneWidget);
  });

  testWidgets('"Yangi so\'rov": choose a client (masked phone) → the request sheet for that client', (tester) async {
    final api = DrFakeApi({
      _list: (_) => rows,
      _clients: (_) => {
        'items': [
          {'id': 'u1', 'name': 'Aziz Karimov', 'phone': '+998901234567'},
          {'id': 'u3', 'name': 'Bobur Aliyev', 'phone': ''},
        ],
      },
    });
    final l = await _pump(tester, api);
    await tester.tap(find.text(l.docRequestsNew));
    await _settle(tester);
    expect(find.text(l.docRequestsPickClient), findsOneWidget);
    expect(find.text('+998 90 *** ** 67'), findsOneWidget, reason: 'the phone is masked');
    expect(find.textContaining('123'), findsNothing);
    await tester.tap(find.text('Bobur Aliyev'));
    await _settle(tester);
    expect(find.byType(DocRequestSheet), findsOneWidget);
    expect(find.text(l.docRequestsAskLead('Bobur Aliyev')), findsOneWidget);
  });

  testWidgets('?client: only that client and the sheet opens directly', (tester) async {
    final api = DrFakeApi({_list: (_) => rows});
    final l = await _pump(tester, api, client: 'u2');
    expect(find.byType(DocRequestCard), findsOneWidget);
    await tester.tap(find.text(l.docRequestsNew));
    await _settle(tester);
    expect(find.text(l.docRequestsAskLead('Malika Sobirova')), findsOneWidget);
    expect(api.count(_clients), 0);
  });

  testWidgets('empty and unavailable', (tester) async {
    var api = DrFakeApi({_list: (_) => []});
    var l = await _pump(tester, api);
    expect(find.text(l.docRequestsSellerEmpty), findsOneWidget);
    expect(find.text(l.docRequestsNew), findsOneWidget);

    api = DrFakeApi({_list: (_) => throw ApiError(404, message: 'Not Found')});
    l = await _pump(tester, api);
    expect(find.text(l.docRequestsUnavailable), findsOneWidget);
    expect(find.text(l.docRequestsNew), findsNothing);
  });

  // 2026-11-25 (egasi: "advokat mijoz yuklagan faylni ochmoqchi bo'lsa ochilmayapti").
  testWidgets('a fulfilled file opens: still "scanning" is not a blocker; no file id — taken from the link', (
    tester,
  ) async {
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
          'b',
          client: 'u1',
          clientName: 'Aziz Karimov',
          status: 'fulfilled',
          file: drFile(id: '', url: '/workspace/files/abc/download', mime: 'text/plain', scan: 'pending'),
        ),
      ],
      'DOWNLOAD /workspace/files/abc/download': (_) => throw ApiError(403),
      'POST /workspace/files/abc/signed-url': (_) => {'relative_url': '/workspace/files/storage/x.txt?sig=1'},
      'DOWNLOAD /workspace/files/storage/x.txt?sig=1': (_) =>
          const DownloadedFile(bytes: [104, 105], fileName: 'izoh.txt', contentType: 'text/plain'),
    });
    final l = await _pump(tester, api);
    await tester.tap(find.text(l.docRequestsView));
    // Soxta so'rovlar (soxta soat) va haqiqiy fayl yozish (haqiqiy vaqt) — navbat bilan.
    for (var i = 0; i < 30 && opened.isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    }
    expect(api.calls, contains('POST /workspace/files/abc/signed-url'));
    expect(opened, hasLength(1), reason: 'opened in the system viewer');
    // "Tekshirilmoqda" — faqat izoh (ochishni to'smaydi).
    expect(find.text(l.docRequestsScanPending), findsOneWidget);
  });
}
