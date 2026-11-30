import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Ichki socket o'rniga: [UserSocket] nimani chaqirganini yozadi.
class _SpyWs extends WsClient {
  _SpyWs() : super(() async => null);

  int reconnects = 0;
  int probes = 0;

  @override
  Future<void> reconnectIfActive() async => reconnects++;

  @override
  void checkAlive({Duration timeout = WsClient.aliveTimeout}) => probes++;
}

/// Token o'qishlarini sanaydi: haqiqiy socketning har ulanish urinishi —
/// bitta o'qish (token yo'q — tarmoqqa chiqilmaydi).
class _CountingTokens extends SecureStore {
  int reads = 0;

  @override
  Future<String?> readAccess() async {
    reads++;
    return null;
  }
}

/// Token: o'qish va yangilash — tarmoqsiz.
class _Tokens extends SecureStore {
  String access = 'tok';

  @override
  Future<String?> readAccess() async => access;
}

class _RefreshApi extends ApiClient {
  _RefreshApi(_Tokens tokens) : super(tokens: tokens);

  int refreshes = 0;

  @override
  Future<String?> refreshAccessToken(String failedToken) async {
    refreshes++;
    (tokens as _Tokens).access = 'fresh-$refreshes';
    return 'fresh-$refreshes';
  }
}

/// Soxta kanal: server yopishi (kod bilan) va hodisa yuborishi.
class _Channel implements WebSocketChannel {
  _Channel(this.uri);

  final Uri uri;
  final _incoming = StreamController<dynamic>();

  @override
  int? closeCode;

  void push(Map<String, dynamic> frame) => _incoming.add(jsonEncode(frame));

  void serverClose(int code) {
    closeCode = code;
    unawaited(_incoming.close());
  }

  @override
  Future<void> get ready async {}

  @override
  Stream<dynamic> get stream => _incoming.stream;

  @override
  late final WebSocketSink sink = _Sink();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Sink implements WebSocketSink {
  @override
  void add(dynamic data) {}

  @override
  Future<void> close([int? closeCode, String? closeReason]) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Session extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u-1', 'role': 'client', 'name': 'Aziz'}),
  );

  void leave() => state = const SessionState(status: AuthStatus.signedOut);
}

UserSocket _socket({Stream<List<ConnectivityResult>>? network, Stream<void>? resumes, required WsClient ws}) =>
    UserSocket(
      ApiClient(tokens: SecureStore()),
      network: network,
      resumes: resumes,
      client: ws,
    );

void main() {
  group('network changes', () {
    test('first event is the baseline; a change reconnects once, 1 s after the last event', () {
      fakeAsync((async) {
        final net = StreamController<List<ConnectivityResult>>();
        final ws = _SpyWs();
        final socket = _socket(network: net.stream, ws: ws);

        net.add([ConnectivityResult.wifi]);
        async.elapse(const Duration(seconds: 5));
        expect(ws.reconnects, 0, reason: 'tinglash boshidagi joriy holat — o\'zgarish emas');

        // Almashuv paytida bir necha hodisa ketma-ket — bitta qayta ulanish.
        net.add([ConnectivityResult.mobile]);
        async.elapse(const Duration(milliseconds: 600));
        net.add([ConnectivityResult.mobile, ConnectivityResult.vpn]);
        async.elapse(const Duration(milliseconds: 999));
        expect(ws.reconnects, 0);
        async.elapse(const Duration(milliseconds: 1));
        expect(ws.reconnects, 1);

        // Xuddi shu turlar (boshqa tartibda) — o'zgarish emas.
        net.add([ConnectivityResult.vpn, ConnectivityResult.mobile]);
        async.elapse(const Duration(seconds: 2));
        expect(ws.reconnects, 1);

        unawaited(socket.dispose());
        async.flushMicrotasks();
      });
    });

    test('internet lost: wait; internet back: reconnect without the 30 s ladder', () {
      fakeAsync((async) {
        final net = StreamController<List<ConnectivityResult>>();
        final ws = _SpyWs();
        final socket = _socket(network: net.stream, ws: ws);
        net.add([ConnectivityResult.wifi]);
        async.flushMicrotasks();

        net.add([ConnectivityResult.none]);
        async.elapse(const Duration(seconds: 5));
        expect(ws.reconnects, 0, reason: 'internet yo\'q — urinish befoyda');
        net.add([ConnectivityResult.wifi]);
        async.elapse(const Duration(seconds: 1));
        expect(ws.reconnects, 1);

        // Almashuv boshlanib, internet darhol yo'qolsa — ulanishga urinmaydi.
        net.add([ConnectivityResult.mobile]);
        async.elapse(const Duration(milliseconds: 300));
        net.add([ConnectivityResult.none]);
        async.elapse(const Duration(seconds: 3));
        expect(ws.reconnects, 1);

        unawaited(socket.dispose());
        async.flushMicrotasks();
      });
    });

    test('after dispose a late network event does nothing', () {
      fakeAsync((async) {
        final net = StreamController<List<ConnectivityResult>>.broadcast();
        final ws = _SpyWs();
        final socket = _socket(network: net.stream, ws: ws);
        net.add([ConnectivityResult.wifi]);
        net.add([ConnectivityResult.mobile]);
        async.flushMicrotasks();
        unawaited(socket.dispose());
        async.flushMicrotasks();
        net.add([ConnectivityResult.wifi]);
        async.elapse(const Duration(seconds: 3));
        expect(ws.reconnects, 0, reason: 'kutilayotgan qayta ulanish ham bekor');
      });
    });
  });

  test('resume after the app was hidden runs the quick alive check', () {
    fakeAsync((async) {
      final resumes = StreamController<void>();
      final ws = _SpyWs();
      final socket = _socket(resumes: resumes.stream, ws: ws);
      resumes.add(null);
      async.flushMicrotasks();
      expect(ws.probes, 1);
      resumes.add(null);
      async.flushMicrotasks();
      expect(ws.probes, 2);
      unawaited(socket.dispose());
      async.flushMicrotasks();
    });
  });

  test('userSocketProvider wires network changes to the real socket; signed out — ignored', () {
    fakeAsync((async) {
      final tokens = _CountingTokens();
      final net = StreamController<List<ConnectivityResult>>.broadcast();
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          apiClientProvider.overrideWithValue(ApiClient(tokens: tokens)),
          networkChangesProvider.overrideWithValue(net.stream),
          appResumesProvider.overrideWithValue(const Stream.empty()),
          sessionProvider.overrideWith(_Session.new),
        ],
      );
      container.read(userSocketProvider);
      async.flushMicrotasks();
      expect(tokens.reads, 1, reason: 'kirgan — ulanishga urinadi');

      net.add([ConnectivityResult.wifi]);
      async.elapse(const Duration(seconds: 2));
      expect(tokens.reads, 1);
      net.add([ConnectivityResult.mobile]);
      async.elapse(const Duration(seconds: 1));
      expect(tokens.reads, 2, reason: 'Wi-Fi → mobil: darhol qayta ulanish');

      (container.read(sessionProvider.notifier) as _Session).leave();
      async.flushMicrotasks();
      net.add([ConnectivityResult.wifi]);
      async.elapse(const Duration(seconds: 3));
      expect(tokens.reads, 2, reason: 'chiqilgan — socket to\'xtatilgan');

      container.dispose();
      async.flushMicrotasks();
    });
  });

  test('1008 (the server refused the token): one refresh and one reconnect, then it stays closed', () {
    fakeAsync((async) {
      final channels = <_Channel>[];
      final tokens = _Tokens();
      final api = _RefreshApi(tokens);
      final ws = WsClient(
        () async => Uri.parse('wss://fake.test/ws/users/me?token=${await tokens.readAccess()}'),
        backoff: WsBackoff.ladder,
        pingInterval: UserSocket.pingEvery,
        connector: (uri) {
          final ch = _Channel(uri);
          channels.add(ch);
          return ch;
        },
      );
      final socket = UserSocket(api, client: ws);
      socket.start();
      async.flushMicrotasks();
      expect(channels, hasLength(1));
      channels.last.serverClose(1008);
      async.flushMicrotasks();
      expect(api.refreshes, 1);
      expect(channels, hasLength(2), reason: 'yangi token bilan bir marta');
      expect(channels.last.uri.queryParameters['token'], 'fresh-1');
      channels.last.serverClose(1008);
      async.elapse(const Duration(minutes: 2));
      expect(api.refreshes, 1);
      expect(channels, hasLength(2), reason: 'ikkinchi 1008 — aylanib qolmaydi');

      // Qayta ulanish (masalan ilova qaytganda) — ishlaydi; hodisa kelgach yana bir urinish mumkin.
      unawaited(socket.reconnectNow());
      async.flushMicrotasks();
      expect(channels, hasLength(3));
      channels.last.push({'event': 'notification.created'});
      async.flushMicrotasks();
      channels.last.serverClose(1008);
      async.flushMicrotasks();
      expect(api.refreshes, 2);
      expect(channels, hasLength(4));

      // O'zimiz to'xtatsak — hech narsa qilinmaydi.
      socket.stop();
      async.elapse(const Duration(minutes: 1));
      expect(api.refreshes, 2);
      unawaited(socket.dispose());
      async.flushMicrotasks();
    });
  });

  test('keepalive (MOBILE §7.1): ping every 25 s — the same as the room and call sockets', () {
    expect(UserSocket.pingEvery, const Duration(seconds: 20));
  });

  test('under flutter test the platform streams are empty (no plugin channel)', () async {
    final container = ProviderContainer(retry: (_, _) => null);
    addTearDown(container.dispose);
    expect(container.read(socketWatchEnabledProvider), isFalse);
    expect(await container.read(networkChangesProvider).isEmpty, isTrue);
    expect(await container.read(appResumesProvider).isEmpty, isTrue);
  });

  testWidgets('appResumes fires only when the app comes back from hidden, not for the notification shade', (
    tester,
  ) async {
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [socketWatchEnabledProvider.overrideWithValue(true)],
    );
    addTearDown(container.dispose);
    var resumes = 0;
    final sub = container.read(appResumesProvider).listen((_) => resumes++);
    addTearDown(sub.cancel);
    void go(List<AppLifecycleState> states) {
      for (final s in states) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
    }

    // Bildirishnomalar pardasi / tizim oynasi: faqat inactive.
    go([AppLifecycleState.inactive, AppLifecycleState.resumed]);
    await tester.pump();
    expect(resumes, 0);

    // Fonga o'tib, qaytdi.
    go([AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]);
    go([AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]);
    await tester.pump();
    expect(resumes, 1);

    go([AppLifecycleState.inactive, AppLifecycleState.resumed]);
    await tester.pump();
    expect(resumes, 1, reason: 'bir yashirinish — bitta tekshiruv');
  });
}
