import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Soxta server: har ulanish uchun yangi [_Channel] (tarmoqsiz, soxta vaqt bilan).
class _Server {
  final channels = <_Channel>[];

  /// Ping'ga `pong` qaytaradi (false — ulanish jim uzilgan, "yarim uzilgan").
  bool answers = true;

  /// Qo'l berish darhol tugaydi (false — `ready` qotib qoladi).
  bool opens = true;

  WebSocketChannel connect(Uri uri) {
    final ch = _Channel(this);
    channels.add(ch);
    if (opens) ch.open();
    return ch;
  }
}

class _Channel implements WebSocketChannel {
  _Channel(this.server);

  final _Server server;
  final _ready = Completer<void>();
  final _incoming = StreamController<dynamic>();
  final sent = <Map<String, dynamic>>[];
  bool closed = false;

  void open() {
    if (!_ready.isCompleted) _ready.complete();
  }

  void push(Map<String, dynamic> frame) {
    if (!_incoming.isClosed) _incoming.add(jsonEncode(frame));
  }

  /// Server yopdi ([code] — masalan 1008, siyosat buzilishi).
  void serverClose([int? code]) {
    closeCode = code;
    _incoming.close();
  }

  int get pings => sent.where((m) => m['event'] == 'ping').length;

  @override
  int? closeCode;

  @override
  Future<void> get ready => _ready.future;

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

Uri _fakeUrl() => Uri.parse('ws://fake.test/ws');

void _dispose(FakeAsync async, WsClient ws) {
  unawaited(ws.dispose());
  async.flushMicrotasks();
}

void main() {
  /// Haqiqiy lokal WebSocket server bilan WsClient tekshiruvi.
  group('real local server', () {
    late HttpServer server;
    late List<WebSocket> sockets;

    setUp(() async {
      sockets = [];
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((req) async {
        final ws = await WebSocketTransformer.upgrade(req);
        sockets.add(ws);
        ws.listen((data) {
          final m = jsonDecode(data as String) as Map<String, dynamic>;
          if (m['event'] == 'ping') ws.add(jsonEncode({'event': 'pong'}));
          if (m['event'] == 'echo') ws.add(jsonEncode({'event': 'echoed', 'n': m['n']}));
        });
      });
    });

    tearDown(() async {
      for (final s in sockets) {
        await s.close();
      }
      await server.close(force: true);
    });

    Uri url() => Uri.parse('ws://127.0.0.1:${server.port}/ws');

    Future<void> until(bool Function() test) async {
      for (var i = 0; i < 100 && !test(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    }

    test('connects, receives events, ignores pong', () async {
      final ws = WsClient(() async => url());
      final events = <Map<String, dynamic>>[];
      ws.events.listen(events.add);
      await ws.connect();
      expect(ws.isOpen, isTrue);
      expect(ws.send({'event': 'ping'}), isTrue);
      expect(ws.send({'event': 'echo', 'n': 1}), isTrue);
      await until(() => events.isNotEmpty);
      expect(events.single['event'], 'echoed');
      await ws.dispose();
    });

    test('reconnectNow on an OPEN socket opens a new connection and fires reconnected', () async {
      final ws = WsClient(() async => url());
      var reconnected = 0;
      ws.reconnected.listen((_) => reconnected++);
      final events = <Map<String, dynamic>>[];
      ws.events.listen(events.add);
      await ws.connect();
      expect(sockets.length, 1);

      await ws.reconnectNow();
      await until(() => sockets.length == 2 && reconnected == 1);
      expect(sockets.length, 2, reason: 'yangi ulanish ochilishi kerak');
      expect(ws.isOpen, isTrue);
      expect(reconnected, 1);

      expect(ws.send({'event': 'echo', 'n': 2}), isTrue);
      await until(() => events.isNotEmpty);
      expect(events.single['n'], 2, reason: 'yangi kanal orqali xabar keladi');
      await ws.dispose();
    });

    test('server close triggers an automatic reconnect', () async {
      final ws = WsClient(() async => url(), backoff: WsBackoff.exponential);
      await ws.connect();
      await sockets.first.close();
      await until(() => sockets.length == 2);
      expect(sockets.length, 2);
      await until(() => ws.isOpen);
      expect(ws.isOpen, isTrue);
      await ws.dispose();
    });

    test('close() stops reconnecting; null URL means stay closed', () async {
      final ws = WsClient(() async => url());
      await ws.connect();
      await ws.close();
      expect(ws.isOpen, isFalse);
      expect(ws.send({'event': 'ping'}), isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      expect(sockets.length, 1);
      await ws.dispose();

      final none = WsClient(() async => null);
      await none.connect();
      expect(none.status, WsStatus.closed);
      await none.dispose();
    });
  });

  group('watchdog and timeouts (fake time)', () {
    WsClient pinged(_Server server) => WsClient(
      () async => _fakeUrl(),
      backoff: WsBackoff.ladder,
      pingInterval: const Duration(seconds: 25),
      connector: server.connect,
    );

    test('defaults (MOBILE §7.1): ping every 25 s, a 10 s pong timeout; no ping — no timeout', () {
      expect(WsClient.keepAliveEvery, const Duration(seconds: 25));
      expect(WsClient.defaultPongTimeout, const Duration(seconds: 10));
      final ws = pinged(_Server());
      expect(ws.pongTimeout, const Duration(seconds: 10));
      expect(ws.staleAfter, const Duration(seconds: 60));
      final quiet = WsClient(() async => _fakeUrl());
      expect(quiet.pongTimeout, isNull);
      expect(quiet.staleAfter, isNull);
    });

    test('pongs stop: no frame within 10 s after a ping — drop and reconnect at once', () {
      fakeAsync((async) {
        final server = _Server();
        final ws = pinged(server);
        var reconnected = 0;
        ws.reconnected.listen((_) => reconnected++);
        unawaited(ws.connect());
        async.flushMicrotasks();
        expect(ws.isOpen, isTrue);

        // Server javob berib turibdi — 10 daqiqada ham qayta ulanmaydi.
        async.elapse(const Duration(minutes: 10));
        expect(server.channels, hasLength(1));
        expect(server.channels.single.pings, 24);

        // Ulanish jim uzildi: keyingi ping 625 s da, 10 s ichida javob yo'q.
        server.answers = false;
        async.elapse(const Duration(seconds: 34));
        expect(server.channels, hasLength(1), reason: 'ping 625 s da — 10 s hali to\'lmagan');
        async.elapse(const Duration(seconds: 1));
        expect(server.channels, hasLength(2), reason: 'pong 10 s da kelmadi — yangi ulanish');
        expect(server.channels.first.closed, isTrue, reason: 'o\'lik kanal yopiladi');
        expect(ws.isOpen, isTrue);
        expect(reconnected, 1, reason: 'o\'tkazib yuborilganini REST bilan yangilash signali');
        _dispose(async, ws);
      });
    });

    test('the 60 s silence watchdog stays as a second check (pong counts as a frame)', () {
      fakeAsync((async) {
        final server = _Server();
        final ws = WsClient(
          () async => _fakeUrl(),
          backoff: WsBackoff.ladder,
          pingInterval: const Duration(seconds: 25),
          pongTimeout: const Duration(hours: 1),
          connector: server.connect,
        );
        unawaited(ws.connect());
        async.elapse(const Duration(minutes: 10));
        server.answers = false;
        async.elapse(const Duration(seconds: 59));
        expect(server.channels, hasLength(1), reason: '60 s to\'lmagan');
        async.elapse(const Duration(seconds: 1));
        expect(server.channels, hasLength(2), reason: 'kadrsiz 60 s — yangi ulanish');
        _dispose(async, ws);
      });
    });

    test('any event frame after a ping counts as alive too (pong is not an event)', () {
      fakeAsync((async) {
        final server = _Server();
        final ws = pinged(server);
        final events = <Map<String, dynamic>>[];
        ws.events.listen(events.add);
        unawaited(ws.connect());
        async.elapse(const Duration(seconds: 25));
        server.answers = false;
        async.elapse(const Duration(seconds: 3));
        for (var i = 0; i < 6; i++) {
          // Ping har 25 s da; hodisa ping'dan 3 s keyin — 10 s ichida.
          async.elapse(const Duration(seconds: 25));
          server.channels.last.push({'event': 'notification.created', 'n': i});
          async.flushMicrotasks();
        }
        expect(server.channels, hasLength(1));
        expect(events.map((e) => e['n']), [0, 1, 2, 3, 4, 5], reason: 'pong hodisa sifatida berilmaydi');
        _dispose(async, ws);
      });
    });

    test('1008 (token or rights): no automatic reconnect; reconnectNow still connects', () {
      fakeAsync((async) {
        final server = _Server();
        final ws = pinged(server);
        var reconnected = 0;
        ws.reconnected.listen((_) => reconnected++);
        unawaited(ws.connect());
        async.flushMicrotasks();
        server.channels.single.serverClose(WsClient.policyViolation);
        async.flushMicrotasks();
        expect(ws.status, WsStatus.closed);
        expect(ws.lastCloseCode, 1008);
        async.elapse(const Duration(minutes: 5));
        expect(server.channels, hasLength(1), reason: 'rad etilgan ulanish aylanib qolmaydi');
        unawaited(ws.reconnectIfActive());
        async.elapse(const Duration(seconds: 5));
        expect(server.channels, hasLength(1), reason: 'tarmoq almashishi ham ulamaydi');

        // Token yangilandi — aniq qayta ulanish.
        unawaited(ws.reconnectNow());
        async.flushMicrotasks();
        expect(server.channels, hasLength(2));
        expect(ws.isOpen, isTrue);
        expect(reconnected, 1);

        // Boshqa kod bilan yopilsa — odatdagidek o'zi qayta ulanadi.
        server.channels.last.serverClose(1011);
        async.elapse(const Duration(seconds: 2));
        expect(server.channels, hasLength(3));
        _dispose(async, ws);
      });
    });

    test('a server that never answers pong gets no watchdog (no reconnect loop)', () {
      fakeAsync((async) {
        final server = _Server()..answers = false;
        final ws = pinged(server);
        unawaited(ws.connect());
        async.elapse(const Duration(minutes: 10));
        expect(server.channels, hasLength(1));
        ws.checkAlive();
        async.elapse(const Duration(seconds: 10));
        expect(server.channels, hasLength(1), reason: 'pong ko\'rilmagan — tekshiruv xulosa qilmaydi');
        _dispose(async, ws);
      });
    });

    test('a socket without ping has no watchdog and no pong timeout', () {
      fakeAsync((async) {
        final server = _Server();
        final ws = WsClient(() async => _fakeUrl(), connector: server.connect);
        unawaited(ws.connect());
        async.elapse(const Duration(hours: 1));
        expect(ws.staleAfter, isNull);
        expect(server.channels, hasLength(1));
        expect(server.channels.single.sent, isEmpty, reason: 'ping berilmagan socketga ping qo\'shilmaydi');
        ws.checkAlive();
        async.flushMicrotasks();
        expect(server.channels.single.sent, isEmpty);
        _dispose(async, ws);
      });
    });

    test('connect timeout: a hung handshake is dropped after 12 s and retried', () {
      fakeAsync((async) {
        final server = _Server()..opens = false;
        final ws = pinged(server);
        final statuses = <WsStatus>[];
        ws.statusChanges.listen(statuses.add);
        unawaited(ws.connect());
        async.elapse(const Duration(seconds: 11));
        expect(ws.status, WsStatus.connecting);
        expect(server.channels, hasLength(1));
        async.elapse(const Duration(seconds: 1));
        expect(ws.status, WsStatus.closed);
        expect(server.channels.single.closed, isTrue);

        // Zinapoya: 1–1,5 s dan keyin yangi urinish.
        server.opens = true;
        async.elapse(const Duration(milliseconds: 1500));
        expect(server.channels, hasLength(2));
        expect(ws.isOpen, isTrue);
        expect(statuses, [WsStatus.connecting, WsStatus.closed, WsStatus.connecting, WsStatus.open]);

        // Tashlangan kanal kech ochilsa ham hech narsani buzmaydi.
        server.channels.first.open();
        async.flushMicrotasks();
        expect(ws.isOpen, isTrue);
        expect(server.channels, hasLength(2));
        _dispose(async, ws);
      });
    });

    test('reconnectNow while a connection is still opening restarts it at once', () {
      fakeAsync((async) {
        final server = _Server()..opens = false;
        final ws = pinged(server);
        unawaited(ws.connect());
        async.elapse(const Duration(seconds: 2));
        expect(server.channels, hasLength(1));

        server.opens = true;
        unawaited(ws.reconnectNow());
        async.flushMicrotasks();
        expect(server.channels, hasLength(2), reason: '12 s kutilmaydi');
        expect(server.channels.first.closed, isTrue, reason: 'qotgan urinish yopiladi');
        expect(ws.isOpen, isTrue);

        // Bekor qilingan urinish kech ochilsa ham holatga tegmaydi.
        server.channels.first.open();
        async.elapse(const Duration(seconds: 30));
        expect(server.channels, hasLength(2));
        expect(ws.isOpen, isTrue);
        _dispose(async, ws);
      });
    });

    test('close() resets the first-connection flag: the next connect is not "reconnected"', () {
      fakeAsync((async) {
        final server = _Server();
        final ws = WsClient(() async => _fakeUrl(), connector: server.connect);
        var reconnected = 0;
        ws.reconnected.listen((_) => reconnected++);
        unawaited(ws.connect());
        async.flushMicrotasks();
        unawaited(ws.close());
        async.flushMicrotasks();
        expect(ws.status, WsStatus.closed);

        // Masalan chiqib, qayta kirish.
        unawaited(ws.connect());
        async.flushMicrotasks();
        expect(ws.isOpen, isTrue);
        expect(reconnected, 0);

        // Server uzsa — haqiqiy qayta ulanish.
        server.channels.last.serverClose();
        async.elapse(const Duration(seconds: 2));
        expect(server.channels, hasLength(3));
        expect(reconnected, 1);
        _dispose(async, ws);
      });
    });

    test('checkAlive: no frame within 5 s means reconnect; a pong keeps the socket', () {
      fakeAsync((async) {
        final server = _Server();
        final ws = pinged(server);
        unawaited(ws.connect());
        async.elapse(const Duration(seconds: 25));

        ws.checkAlive();
        async.elapse(const Duration(seconds: 6));
        expect(server.channels, hasLength(1));
        expect(server.channels.single.pings, 2);

        server.answers = false;
        ws.checkAlive();
        async.elapse(const Duration(milliseconds: 4900));
        expect(server.channels, hasLength(1));
        async.elapse(const Duration(milliseconds: 100));
        expect(server.channels, hasLength(2));
        expect(ws.isOpen, isTrue);
        _dispose(async, ws);
      });
    });

    test('reconnectIfActive restarts a running socket and leaves a closed one alone', () {
      fakeAsync((async) {
        final server = _Server();
        final ws = WsClient(() async => _fakeUrl(), connector: server.connect);
        unawaited(ws.reconnectIfActive());
        async.flushMicrotasks();
        expect(server.channels, isEmpty, reason: 'hali ulanmagan');

        unawaited(ws.connect());
        async.flushMicrotasks();
        unawaited(ws.reconnectIfActive());
        async.flushMicrotasks();
        expect(server.channels, hasLength(2));
        expect(ws.isOpen, isTrue);

        unawaited(ws.close());
        async.flushMicrotasks();
        unawaited(ws.reconnectIfActive());
        async.elapse(const Duration(seconds: 5));
        expect(server.channels, hasLength(2), reason: 'chiqilgan — ulanmaydi');
        expect(ws.isOpen, isFalse);
        _dispose(async, ws);
      });
    });
  });
}
