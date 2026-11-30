import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_errors.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_flow_controller.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_request_controller.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_request_state.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_stage.dart';

import 'doc_test_app.dart';

/// So'rov kontrolleri tirik turishi uchun tinglovchi bilan o'qiladi.
Future<DocRequestController> _open(ProviderContainer c, String id) async {
  c.listen(docRequestProvider(id), (_, _) {});
  await c.read(docRequestProvider(id).future);
  return c.read(docRequestProvider(id).notifier);
}

ProviderContainer _container(FakeApi api) {
  final c = ProviderContainer(
    retry: (retryCount, error) => null,
    overrides: [apiClientProvider.overrideWithValue(api), userSocketProvider.overrideWithValue(UserSocket(api))],
  );
  addTearDown(c.dispose);
  return c;
}

Map<String, dynamic> _ready({Map<String, dynamic>? contractFile}) => {
  'id': 'r1',
  'template_id': 't1',
  'title': 'Ijara shartnomasi',
  'status': 'file_ready',
  'contract_file': ?contractFile,
};

void main() {
  test('file: a nameless file gets a safe name; the page never POSTs', () async {
    final api = FakeApi({
      'GET /document-requests/r1': (_) => _ready(),
      'DOWNLOAD /document-requests/r1/file': (_) =>
          const DownloadedFile(bytes: [37, 80, 68, 70], fileName: '', contentType: 'application/pdf'),
    });
    final c = _container(api);
    final n = await _open(c, 'r1');

    final f = await n.fetchFile();
    expect(f, isNotNull);
    expect(f!.fileName, 'hujjat-r1.pdf');
    expect(api.count('DOWNLOAD /document-requests/r1/file'), 1);
    expect(api.calls.where((x) => !x.startsWith('GET ') && !x.startsWith('DOWNLOAD ')), isEmpty);
    expect(c.read(docRequestProvider('r1')).value!.busy, DocBusy.none);
  });

  test('file: 402 and 409 are rethrown as is; the stage does not change', () async {
    var code = 402;
    final api = FakeApi({
      'GET /document-requests/r1': (_) => _ready(),
      'DOWNLOAD /document-requests/r1/file': (_) => throw ApiError(code, code: 'feature_limit_exhausted'),
    });
    final c = _container(api);
    final n = await _open(c, 'r1');

    await expectLater(n.fetchFile(), throwsA(predicate((e) => isDocFeatureOff(e))));
    expect(c.read(docRequestProvider('r1')).value!.stage, DocStage.done);
    code = 409;
    await expectLater(n.fetchFile(), throwsA(predicate((e) => e is ApiError && e.status == 409)));
    expect(c.read(docRequestProvider('r1')).value!.busy, DocBusy.none);
  });

  test('refresh: a prepared document moves to done with one notice; "still pending" otherwise', () async {
    var status = 'ready_to_generate';
    final api = FakeApi({
      'GET /document-requests/r1': (_) => {'id': 'r1', 'template_id': 't1', 'title': 'Ijara', 'status': status},
    });
    final c = _container(api);
    final n = await _open(c, 'r1');
    expect(c.read(docRequestProvider('r1')).value!.stage, DocStage.generating);

    await n.refresh();
    expect(c.read(docRequestProvider('r1')).value!.notice, DocNotice.stillPending);

    status = 'file_ready';
    await n.refresh();
    final s = c.read(docRequestProvider('r1')).value!;
    expect(s.stage, DocStage.done);
    expect(s.notice, DocNotice.ready);
    expect(api.calls.where((x) => !x.startsWith('GET ')), isEmpty);
  });

  test('a request still waiting on the website is hidden', () async {
    final api = FakeApi({
      'GET /document-requests/r1': (_) => {'id': 'r1', 'status': 'questionnaire'},
    });
    final c = _container(api);
    await _open(c, 'r1');
    expect(c.read(docRequestProvider('r1')).value!.stage, DocStage.hidden);
  });

  test('file: older rows fall back to contract_file.file_base64', () async {
    final api = FakeApi({
      'GET /document-requests/r1': (_) => _ready(
        contractFile: {
          'file_name': 'Ijara.pdf',
          'mime_type': 'application/pdf',
          'file_base64': 'data:application/pdf;base64,${base64Encode([1, 2, 3])}',
        },
      ),
      'DOWNLOAD /document-requests/r1/file': (_) => throw ApiError(500),
    });
    final c = _container(api);
    final n = await _open(c, 'r1');

    final f = await n.fetchFile();
    expect(f!.bytes, [1, 2, 3]);
    expect(f.fileName, 'Ijara.pdf');
    expect(f.contentType, 'application/pdf');
  });

  test('chat: a room only once a lawyer has claimed the work', () async {
    var available = false;
    final api = FakeApi({
      'GET /document-requests/r1': (_) => _ready(),
      'GET /document-requests/r1/chat': (_) => {'available': available, 'room_id': available ? 'room-1' : null},
    });
    final c = _container(api);
    final n = await _open(c, 'r1');

    expect(await n.chatRoom(), isNull);
    available = true;
    expect(await n.chatRoom(), 'room-1');
  });

  test('my documents: only the newest refresh is applied; a page from before it is dropped', () async {
    const path = 'GET /document-requests/service-flow';
    final slowRefresh = Completer<Object?>();
    final slowPage = Completer<Object?>();
    var firstPages = 0;
    late final FakeApi api;
    Map<String, dynamic> page(String tag, int from) => {
      'items': [
        for (var i = from; i < from + 20; i++) {'id': '$tag-$i', 'title': 'Hujjat $i', 'status': 'file_ready'},
      ],
      'total': 40,
    };
    api = FakeApi({
      path: (_) {
        if (api.queries[path]?['offset'] != 0) return slowPage.future;
        // 1 — ochilish, 2 — sekin (eski) yangilanish, 3 — yangisi.
        return switch (++firstPages) {
          1 => page('old', 0),
          2 => slowRefresh.future,
          _ => page('new', 0),
        };
      },
    });
    final c = _container(api);
    c.listen(docFlowProvider(''), (_, _) {});
    await c.read(docFlowProvider('').future);
    final n = c.read(docFlowProvider('').notifier);
    List<String> ids() => c.read(docFlowProvider('')).value!.items.map((x) => x.id).toList();

    final more = n.loadMore();
    final older = n.refresh();
    await n.refresh();
    expect(ids(), [for (var i = 0; i < 20; i++) 'new-$i']);

    slowRefresh.complete(page('stale', 0));
    slowPage.complete(page('old', 20));
    await older;
    await more;
    final s = c.read(docFlowProvider('')).value!;
    expect(ids(), [for (var i = 0; i < 20; i++) 'new-$i']);
    expect(s.loadingMore, isFalse);
    expect(s.hasMore, isTrue);
  });

  test('my documents: hidden rows are left out; a page of only hidden rows reads the next one', () async {
    const path = 'GET /document-requests/service-flow';
    late final FakeApi api;
    api = FakeApi({
      path: (_) => switch (api.queries[path]?['offset']) {
        0 => {
          'items': [
            for (var i = 0; i < 20; i++) {'id': 'h-$i', 'status': 'questionnaire'},
          ],
          'total': 23,
        },
        _ => {
          'items': [
            {'id': 'v-1', 'status': 'file_ready'},
            {'id': 'h-x', 'status': 'questionnaire'},
            {'id': 'v-2', 'status': 'claimed'},
          ],
          'total': 23,
        },
      },
    });
    final c = _container(api);
    c.listen(docFlowProvider(''), (_, _) {});
    final s = await c.read(docFlowProvider('').future);
    expect(s.items.map((x) => x.id), ['v-1', 'v-2']);
    expect(s.next, 23);
    expect(s.hasMore, isFalse);
    expect(api.count(path), 2);
  });
}
