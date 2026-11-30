import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/calls/data/call_signal_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

// Qo'ng'iroq signal socketi (backend 2026-11-21, MOBILE §7.1): token bilan
// ochiladi; 403 + 1008 — token bir marta yangilanib qayta ulanadi, ikkinchi
// 403 da socket yopiladi va hech narsa yuborilmaydi; 25 s ping, 10 s pong.
// Tarmoq yo'q: soxta kanal va soxta token yangilash.

class _Tokens extends SecureStore {
  String access = 'tok-1';

  @override
  Future<String?> readAccess() async => access;
}

/// Token yangilash — tarmoqsiz (production'ga so'rov ketmaydi).
class _Api extends ApiClient {
  _Api() : super(tokens: _Tokens());

  int refreshes = 0;

  @override
  Future<String?> refreshAccessToken(String failedToken) async {
    refreshes++;
    final fresh = 'tok-${refreshes + 1}';
    (tokens as _Tokens).access = fresh;
    return fresh;
  }
}

class _Server {
  final channels = <_Channel>[];
  final urls = <Uri>[];

  /// Ping'ga `pong` qaytaradi.
  bool answers = true;

  WebSocketChannel connect(Uri uri) {
    urls.add(uri);
    final ch = _Channel(this);
    channels.add(ch);
    return ch;
  }
}

class _Channel implements WebSocketChannel {
  _Channel(this.server);

  final _Server server;
  final _incoming = StreamController<dynamic>();
  final sent = <Map<String, dynamic>>[];
  bool closed = false;

  @override
  int? closeCode;

  void push(Map<String, dynamic> frame) {
    if (!_incoming.isClosed) _incoming.add(jsonEncode(frame));
  }

  /// Backend: `{"event":"error","status_code":403}`, keyin 1008 bilan yopish.
  void reject403() {
    push({'event': 'error', 'status_code': 403});
    closeCode = 1008;
    unawaited(_incoming.close());
  }

  List<String> get events => [for (final m in sent) '${m['event']}'];

  @override
  Future<void> get ready async {}

  @override
  Stream<dynamic> get stream => _incoming.stream;

  @override
  late final WebSocketSink sink = _Sink(this);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Sink implements WebSocketSink {
  _Sink(this.ch);

  final _Channel ch;

  @override
  void add(dynamic data) {
    if (ch.closed) throw StateError('closed');
    final m = jsonDecode(data as String) as Map<String, dynamic>;
    ch.sent.add(m);
    if (m['event'] == 'ping' && ch.server.answers) ch.push({'event': 'pong'});
  }

  @override
  Future<void> close([int? closeCode, String? closeReason]) async => ch.closed = true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Api api;
  late _Server server;

  CallSignalSocket open(FakeAsync async) {
    api = _Api();
    server = _Server();
    final s = CallSignalSocket(api, roomId: 'room 1', callId: 'call-1', connector: server.connect)..joined = true;
    s.connect();
    async.flushMicrotasks();
    return s;
  }

  test('connects with the token like the room socket and says call.join', () {
    fakeAsync((async) {
      final s = open(async);
      expect(server.urls.single.path, '/ws/secure-chats/room%201/calls/call-1');
      expect(server.urls.single.queryParameters['token'], 'tok-1');
      expect(server.channels.single.events, ['call.join']);
      unawaited(s.dispose());
      async.flushMicrotasks();
    });
  });

  test('ping every 25 s; no pong within 10 s — a new connection, call.join again', () {
    fakeAsync((async) {
      final s = open(async);
      async.elapse(const Duration(seconds: 25));
      expect(server.channels.single.events, ['call.join', 'ping']);
      server.answers = false;
      async.elapse(const Duration(seconds: 25));
      expect(server.channels, hasLength(1));
      async.elapse(const Duration(seconds: 10));
      expect(server.channels, hasLength(2), reason: 'pong 10 s da kelmadi');
      expect(server.channels.last.events, ['call.join']);
      unawaited(s.dispose());
      async.flushMicrotasks();
    });
  });

  test('403 + 1008: one token refresh and one reconnect; the second 403 closes it for good', () {
    fakeAsync((async) {
      final s = open(async);
      server.channels.single.reject403();
      async.flushMicrotasks();
      expect(api.refreshes, 1);
      expect(server.channels, hasLength(2), reason: 'yangi token bilan qayta ulanish');
      expect(server.urls.last.queryParameters['token'], 'tok-2');
      expect(server.channels.last.events, ['call.join']);

      server.channels.last.reject403();
      async.flushMicrotasks();
      expect(api.refreshes, 1, reason: 'ikkinchi marta yangilanmaydi');
      async.elapse(const Duration(minutes: 5));
      expect(server.channels, hasLength(2), reason: 'yopildi — aylanib qolmaydi');
      expect(s.send('call.leave'), isFalse, reason: 'call.join / leave yuborilmaydi');
      s.connect();
      async.flushMicrotasks();
      expect(server.channels, hasLength(2));
      unawaited(s.dispose());
      async.flushMicrotasks();
    });
  });

  test('an accepted connection (a call.* frame) earns one more refresh for a later 403', () {
    fakeAsync((async) {
      final s = open(async);
      final types = <String>[];
      s.types.listen(types.add);
      server.channels.single.reject403();
      async.flushMicrotasks();
      expect(server.channels, hasLength(2));
      server.channels.last.push({'event': 'call.paused', 'call_id': 'call-1'});
      async.flushMicrotasks();
      expect(types, ['call.paused']);

      server.channels.last.reject403();
      async.flushMicrotasks();
      expect(api.refreshes, 2);
      expect(server.channels, hasLength(3));
      unawaited(s.dispose());
      async.flushMicrotasks();
    });
  });

  test('401 frame: refresh and reconnect as before; frames keep their payload', () {
    fakeAsync((async) {
      final s = open(async);
      final frames = <Map<String, dynamic>>[];
      s.frames.listen(frames.add);
      server.channels.single.push({'event': 'error', 'status_code': 401});
      async.flushMicrotasks();
      expect(api.refreshes, 1);
      expect(server.channels, hasLength(2));
      server.channels.last.push({
        'event': 'call.resumed',
        'room_id': 'room 1',
        'call_id': 'call-1',
        'call': {'id': 'call-1'},
      });
      async.flushMicrotasks();
      expect(frames.single['event'], 'call.resumed');
      expect(frames.single['call'], {'id': 'call-1'});
      unawaited(s.dispose());
      async.flushMicrotasks();
    });
  });

  test('the keepalive defaults are the documented ones', () {
    expect(WsClient.keepAliveEvery, const Duration(seconds: 25));
    expect(WsClient.defaultPongTimeout, const Duration(seconds: 10));
    expect(WsClient.policyViolation, 1008);
  });
}
