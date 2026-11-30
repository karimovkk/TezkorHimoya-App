import 'dart:async';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_request.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_requests_controller.dart';
import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'doc_requests_fakes.dart';

const _list = 'GET /workspace/document-requests';
const _create = 'POST /workspace/document-requests';

/// Sessiyani test ichida almashtirish uchun.
class _SwitchSession extends DrClientSession {
  void leave() => state = const SessionState(status: AuthStatus.signedOut);

  void other() => state = SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u-other', 'role': 'client', 'name': 'Boshqa'}),
  );
}

ProviderContainer _container(DrFakeApi api, {bool seller = false, bool limited = false, DrSocket? socket}) {
  final c = ProviderContainer(
    retry: (_, _) => null,
    overrides: drOverrides(api, seller: seller, limited: limited, socket: socket),
  );
  addTearDown(c.dispose);
  return c;
}

late PickedDocFile _pdf;

void main() {
  group('role gating', () {
    test('client: incoming is fetched, outgoing never', () async {
      final api = DrFakeApi({
        _list: (_) => [drJson('r1')],
      });
      final c = _container(api);
      final list = await c.read(incomingDocRequestsProvider.future);
      expect(list.items.map((r) => r.id), ['r1']);
      expect((await c.read(outgoingDocRequestsProvider.future)).items, isEmpty);
      expect(api.calls, [_list]);
      expect(api.queries[_list], isNull);
      expect(c.read(incomingPendingCountProvider), 1);
    });

    test('approved seller: outgoing (?role=requester) is fetched, incoming never', () async {
      final api = DrFakeApi({
        _list: (_) => {
          'items': [drJson('r1', client: 'u-c')],
        },
      });
      final c = _container(api, seller: true);
      expect((await c.read(outgoingDocRequestsProvider.future)).items, hasLength(1));
      expect((await c.read(incomingDocRequestsProvider.future)).items, isEmpty);
      expect(api.calls, [_list]);
      expect(api.queries[_list], {'role': 'requester'});
    });

    test('limited seller and guests: nothing is requested', () async {
      final api = DrFakeApi();
      final c = _container(api, seller: true, limited: true);
      expect((await c.read(outgoingDocRequestsProvider.future)).items, isEmpty);
      final guest = ProviderContainer(retry: (_, _) => null, overrides: drOverrides(api, signedIn: false));
      addTearDown(guest.dispose);
      expect((await guest.read(incomingDocRequestsProvider.future)).items, isEmpty);
      expect(api.calls, isEmpty);
    });

    test('disabled (widget tests of other features): nothing is requested', () async {
      final api = DrFakeApi();
      final c = ProviderContainer(retry: (_, _) => null, overrides: drOverrides(api, enabled: false));
      addTearDown(c.dispose);
      expect((await c.read(incomingDocRequestsProvider.future)).items, isEmpty);
      expect(api.calls, isEmpty);
    });

    test('sign-out and account switch clear the list', () async {
      var rows = [drJson('r1')];
      final api = DrFakeApi({_list: (_) => rows});
      final session = _SwitchSession();
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: drOverrides(api, session: () => session),
      );
      addTearDown(c.dispose);
      expect((await c.read(incomingDocRequestsProvider.future)).items, hasLength(1));
      session.leave();
      expect((await c.read(incomingDocRequestsProvider.future)).items, isEmpty);
      rows = [drJson('r9')];
      session.other();
      expect((await c.read(incomingDocRequestsProvider.future)).items.map((r) => r.id), ['r9']);
    });
  });

  group('unavailable is sticky', () {
    for (final status in [403, 404, 405]) {
      test('GET $status → hidden, no automatic retry; only a forced retry asks again', () async {
        var fail = true;
        final api = DrFakeApi({
          _list: (_) => fail ? throw ApiError(status, message: status == 404 ? 'Not Found' : null) : [drJson('r1')],
        });
        final c = _container(api);
        final list = await c.read(incomingDocRequestsProvider.future);
        expect(list.unavailable, isTrue);
        expect(c.read(incomingPendingCountProvider), 0);
        await c.read(incomingDocRequestsProvider.notifier).refresh();
        await c.read(incomingDocRequestsProvider.notifier).refreshIfStale(Duration.zero);
        expect(api.count(_list), 1, reason: 'no automatic retry');
        fail = false;
        expect(await c.read(incomingDocRequestsProvider.notifier).refresh(force: true), isNull);
        expect(api.count(_list), 2);
        expect(c.read(incomingDocRequestsProvider).value!.unavailable, isFalse);
        expect(c.read(incomingPendingCountProvider), 1);
      });
    }

    test('other errors are not sticky; a failed background refresh keeps the old rows', () async {
      var fail = false;
      final api = DrFakeApi({
        _list: (_) => fail ? throw ApiError(500) : [drJson('r1')],
      });
      final c = _container(api);
      await c.read(incomingDocRequestsProvider.future);
      fail = true;
      final err = await c.read(incomingDocRequestsProvider.notifier).refresh();
      expect(err, isA<ApiError>());
      expect(c.read(incomingDocRequestsProvider).value!.items, hasLength(1));
      fail = false;
      expect(await c.read(incomingDocRequestsProvider.notifier).refresh(), isNull);
      expect(api.count(_list), 3);
    });
  });

  group('create', () {
    test('success: the response row is inserted with the client id; one POST', () async {
      final api = DrFakeApi({_list: (_) => [], _create: (_) => drJson('r1', title: 'Pasport nusxasi')});
      final c = _container(api, seller: true);
      await c.read(outgoingDocRequestsProvider.future);
      final r = await c
          .read(outgoingDocRequestsProvider.notifier)
          .create(clientUserId: 'u-c', title: 'Pasport nusxasi');
      expect(r.id, 'r1');
      expect(r.clientUserId, 'u-c');
      expect(c.read(outgoingForClientProvider('u-c')).value!.items.map((x) => x.id), ['r1']);
      expect(c.read(outgoingForClientProvider('u-other')).value!.items, isEmpty);
      expect(api.count(_create), 1);
    });

    test('one flight at a time', () async {
      final gate = Completer<Object?>();
      final api = DrFakeApi({_list: (_) => [], _create: (_) => gate.future});
      final c = _container(api, seller: true);
      await c.read(outgoingDocRequestsProvider.future);
      final n = c.read(outgoingDocRequestsProvider.notifier);
      final a = n.create(clientUserId: 'u-c', title: 'Sud qarori');
      final b = n.create(clientUserId: 'u-c', title: 'Sud qarori');
      gate.complete(drJson('r1', title: 'Sud qarori'));
      expect((await a).id, 'r1');
      expect((await b).id, 'r1');
      expect(api.count(_create), 1);
    });

    for (final status in [0, 408, 502, 504]) {
      test('no answer ($status): refetch finds the new row — success without a second POST', () async {
        var created = false;
        final api = DrFakeApi({
          _list: (_) => [drJson('old', title: 'Sud qarori'), if (created) drJson('new', title: 'Sud qarori')],
          _create: (_) {
            created = true;
            throw status == 0 ? ApiError.network() : ApiError(status);
          },
        });
        final c = _container(api, seller: true);
        await c.read(outgoingDocRequestsProvider.future);
        final r = await c.read(outgoingDocRequestsProvider.notifier).create(clientUserId: 'u-c', title: 'Sud qarori');
        expect(r.id, 'new', reason: 'the row that existed before is not taken');
        expect(api.count(_create), 1);
        expect(c.read(outgoingForClientProvider('u-c')).value!.items.map((x) => x.id), ['new']);
      });
    }

    test('no answer and nothing found: the error is shown, still one POST', () async {
      final api = DrFakeApi({_list: (_) => [], _create: (_) => throw ApiError.network()});
      final c = _container(api, seller: true);
      await c.read(outgoingDocRequestsProvider.future);
      await expectLater(
        c.read(outgoingDocRequestsProvider.notifier).create(clientUserId: 'u-c', title: 'Sud qarori'),
        throwsA(isA<ApiError>()),
      );
      expect(api.count(_create), 1);
      expect(api.count(_list), 2);
    });

    test('a clear refusal (422) is not retried and does not refetch', () async {
      final api = DrFakeApi({_list: (_) => [], _create: (_) => throw ApiError(422)});
      final c = _container(api, seller: true);
      await c.read(outgoingDocRequestsProvider.future);
      await expectLater(
        c.read(outgoingDocRequestsProvider.notifier).create(clientUserId: 'u-c', title: 'X'),
        throwsA(isA<ApiError>()),
      );
      expect(api.count(_create), 1);
      expect(api.count(_list), 1);
    });

    test('2xx without an item: the new row is found in the list', () async {
      var created = false;
      final api = DrFakeApi({
        // Yangi qator so'rovdan keyin yaratilgan bo'lishi kerak — sana qattiq yozilsa, vaqt o'tib test yiqiladi.
        _list: (_) => [
          if (created) drJson('r5', title: 'Ijara shartnomasi', created: DateTime.now().toUtc().toIso8601String()),
        ],
        _create: (_) {
          created = true;
          return null;
        },
      });
      final c = _container(api, seller: true);
      await c.read(outgoingDocRequestsProvider.future);
      final r = await c
          .read(outgoingDocRequestsProvider.notifier)
          .create(clientUserId: 'u-c', title: 'Ijara shartnomasi');
      expect(r.id, 'r5');
      expect(c.read(outgoingForClientProvider('u-c')).value!.items, hasLength(1));
    });
  });

  group('fulfil', () {
    const up = 'UPLOAD /workspace/document-requests/r1/fulfill';
    late Directory tmp;
    setUp(() {
      tmp = Directory.systemTemp.createTempSync('dr_fulfil');
      final f = File('${tmp.path}/scan.pdf')..writeAsBytesSync(List.filled(10, 0x25));
      _pdf = PickedDocFile(path: f.path, name: 'Pasport nusxasi.pdf', size: 10, source: DocPickSource.scan);
    });
    tearDown(() => tmp.deleteSync(recursive: true));

    test('success: the row becomes "Yuborildi"', () async {
      final api = DrFakeApi({
        _list: (_) => [drJson('r1')],
        up: (_) => drJson('r1', status: 'fulfilled', file: drFile()),
      });
      final c = _container(api);
      await c.read(incomingDocRequestsProvider.future);
      final progress = <double>[];
      final r = await c.read(incomingDocRequestsProvider.notifier).fulfil('r1', _pdf, onProgress: progress.add);
      expect(r.fulfilled, isTrue);
      expect(progress, [0.5, 1]);
      expect(c.read(incomingDocRequestsProvider).value!.items.single.fulfilled, isTrue);
      expect(c.read(incomingPendingCountProvider), 0);
    });

    test('no answer, but the row is fulfilled on refetch → success', () async {
      var sent = false;
      final api = DrFakeApi({
        _list: (_) => [drJson('r1', status: sent ? 'fulfilled' : 'requested')],
      });
      api.onUpload = (_, _, _) async {
        sent = true;
        throw ApiError.network();
      };
      final c = _container(api);
      await c.read(incomingDocRequestsProvider.future);
      final r = await c.read(incomingDocRequestsProvider.notifier).fulfil('r1', _pdf);
      expect(r.fulfilled, isTrue);
      expect(api.count(up), 1);
    });

    test('cancel: nothing changes, nothing refetched', () async {
      final api = DrFakeApi({
        _list: (_) => [drJson('r1')],
      });
      api.onUpload = (_, _, _) async => throw ApiError.aborted();
      final c = _container(api);
      await c.read(incomingDocRequestsProvider.future);
      await expectLater(c.read(incomingDocRequestsProvider.notifier).fulfil('r1', _pdf), throwsA(isA<ApiError>()));
      expect(c.read(incomingDocRequestsProvider).value!.items.single.pending, isTrue);
      expect(api.count(_list), 1);
    });

    test('409 (already sent): the list is refreshed and the error is shown', () async {
      final api = DrFakeApi({
        _list: (_) => [drJson('r1')],
      });
      api.onUpload = (_, _, _) async => throw ApiError(409);
      final c = _container(api);
      await c.read(incomingDocRequestsProvider.future);
      await expectLater(c.read(incomingDocRequestsProvider.notifier).fulfil('r1', _pdf), throwsA(isA<ApiError>()));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(api.count(_list), 2);
    });

    test('one upload per request at a time', () async {
      final gate = Completer<Object?>();
      final api = DrFakeApi({
        _list: (_) => [drJson('r1')],
      });
      api.onUpload = (_, _, _) => gate.future;
      final c = _container(api);
      await c.read(incomingDocRequestsProvider.future);
      final n = c.read(incomingDocRequestsProvider.notifier);
      final a = n.fulfil('r1', _pdf);
      final b = n.fulfil('r1', _pdf);
      gate.complete(drJson('r1', status: 'fulfilled'));
      await a;
      await b;
      expect(api.count(up), 1);
    });
  });

  test('socket: a document notification → one debounced refresh; chat/order ones → none; reconnect → refresh', () {
    fakeAsync((async) {
      final socket = DrSocket();
      final api = DrFakeApi({
        _list: (_) => [drJson('r1')],
      });
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: drOverrides(api, socket: socket),
      );
      c.listen(incomingDocRequestsProvider, (_, _) {});
      async.flushMicrotasks();
      async.elapse(const Duration(milliseconds: 10));
      expect(api.count(_list), 1);
      // Chat va buyurtma bildirishnomalari — so'rov yo'q.
      socket.emit({
        'event': 'notification.created',
        'notification': {'id': 'c1', 'event': 'secure_chat_message', 'category': 'chat'},
      });
      socket.emit({
        'event': 'notification.created',
        'data': {'id': 'o1', 'event': 'order_assigned'},
      });
      socket.emit({'event': 'secure_chat.message_created', 'data': {}});
      async.elapse(const Duration(milliseconds: 600));
      expect(api.count(_list), 1, reason: 'not about documents');
      socket.emit({
        'event': 'notification.created',
        'data': {'id': 'n1', 'category': 'documents'},
      });
      socket.emit({
        'event': 'notification.created',
        'notification': {'id': 'n2', 'event': 'client_document_requested'},
      });
      async.elapse(const Duration(milliseconds: 300));
      expect(api.count(_list), 1, reason: 'debounced (400 ms)');
      async.elapse(const Duration(milliseconds: 200));
      expect(api.count(_list), 2);
      socket.emit({'event': 'workspace_document_requested', 'data': {}});
      async.elapse(const Duration(milliseconds: 500));
      expect(api.count(_list), 3);
      socket.reconnect();
      async.elapse(const Duration(milliseconds: 10));
      expect(api.count(_list), 4);
      c.dispose();
    });
  });

  test('order: pending first (newest on top), then sent, then closed', () {
    final rows = DocRequestList.sorted([
      DocRequest.fromJson(drJson('sent', status: 'fulfilled', created: '2026-11-20T10:00:00Z')),
      DocRequest.fromJson(drJson('closed', status: 'cancelled')),
      DocRequest.fromJson(drJson('old', created: '2026-11-19T10:00:00Z')),
      DocRequest.fromJson(drJson('new', created: '2026-11-21T10:00:00Z')),
    ]);
    expect(rows.map((r) => r.id), ['new', 'old', 'sent', 'closed']);
  });

  test('forClient: by client id; without any client ids — the ids created in this session', () {
    final withIds = [DocRequest.fromJson(drJson('a', client: 'u1')), DocRequest.fromJson(drJson('b', client: 'u2'))];
    expect(OutgoingDocRequests.forClient(withIds, 'u1', const {}).map((r) => r.id), ['a']);
    final noIds = [DocRequest.fromJson(drJson('a')), DocRequest.fromJson(drJson('b'))];
    expect(OutgoingDocRequests.forClient(noIds, 'u1', const {}), isEmpty);
    expect(OutgoingDocRequests.forClient(noIds, 'u1', const {'b': 'u1'}).map((r) => r.id), ['b']);
    expect(OutgoingDocRequests.forClient(noIds, '', const {'b': ''}), isEmpty);
  });
}
