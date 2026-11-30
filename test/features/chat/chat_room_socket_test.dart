import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_entry.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_room_controller.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_rooms_controller.dart';

import 'chat_fakes.dart';

/// Xona socketi — haqiqiy [WsClient], lokal WebSocket serverga.
class LoopbackSocketFactory extends ChatSocketFactory {
  LoopbackSocketFactory(this.url) : super(offlineApi());

  final Uri Function() url;
  int refreshes = 0;

  @override
  WsClient room(String roomId) => WsClient(() async => url());

  @override
  Future<String?> refreshToken() async {
    refreshes++;
    return 'fresh';
  }
}

/// Ilova fondan qaytganda va socket 401 yuborganda xona socketi haqiqatan
/// yangi ulanish ochadi: "ochiq ko'rinadi, lekin o'lik" holat qaytmasin.
void main() {
  late HttpServer server;
  late List<WebSocket> sockets;
  late List<Map<String, dynamic>> received;
  var reject401 = false;

  setUp(() async {
    sockets = [];
    received = [];
    reject401 = false;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      final ws = await WebSocketTransformer.upgrade(req);
      sockets.add(ws);
      ws.listen((data) {
        received.add(jsonDecode(data as String) as Map<String, dynamic>);
        if (reject401) {
          reject401 = false;
          // Backend 401 ni socketni yopmasdan, xato kadri bilan aytadi.
          ws.add(jsonEncode({'event': 'error', 'status_code': 401}));
        }
      });
    });
  });

  tearDown(() async {
    // O'lik ulanishning yopilishini kutib qolmaslik uchun — muddat bilan.
    for (final s in sockets) {
      await s.close().timeout(const Duration(seconds: 2), onTimeout: () => null);
    }
    await server.close(force: true);
  });

  late FakeChatRepository repo;
  late LoopbackSocketFactory factory;

  Future<void> until(bool Function() test) async {
    for (var i = 0; i < 150 && !test(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  SecureMessage msg(String id, String text, int minute) => SecureMessage.fromJson({
    'id': id,
    'sender_user_id': 'u2',
    'content': text,
    'created_at': DateTime.utc(2026, 11, 12, 10, minute).toIso8601String(),
  });

  WsStatus? connection(ProviderContainer c) => c.read(chatRoomProvider('r1')).value?.connection;

  List<MessageEntry> messages(ProviderContainer c) =>
      c.read(chatRoomProvider('r1')).value!.entries.whereType<MessageEntry>().toList();

  List<String> keys(ProviderContainer c) => messages(c).map((e) => e.key).toList();

  Future<ProviderContainer> openRoom() async {
    repo = FakeChatRepository();
    factory = LoopbackSocketFactory(() => Uri.parse('ws://127.0.0.1:${server.port}/ws/secure-chats/r1'));
    final c = ProviderContainer(
      overrides: [
        sessionProvider.overrideWith(() => FakeSession(signedIn())),
        badgesProvider.overrideWith(FakeBadges.new),
        userSocketProvider.overrideWithValue(FakeUserSocket(offlineApi())),
        chatRepositoryProvider.overrideWithValue(repo),
        chatSocketFactoryProvider.overrideWithValue(factory),
      ],
      retry: (_, _) => null,
    );
    addTearDown(c.dispose);
    repo.history = [msg('h1', 'Assalomu alaykum', 0)];
    c.listen(chatRoomsProvider, (_, _) {});
    await c.read(chatRoomsProvider.future);
    c.listen(chatRoomProvider('r1'), (_, _) {});
    await c.read(chatRoomProvider('r1').future);
    await until(() => sockets.length == 1 && connection(c) == WsStatus.open);
    expect(connection(c), WsStatus.open);
    return c;
  }

  test('resume: the open room socket reconnects for real, re-reads history and keeps sending over it', () async {
    final c = await openRoom();
    final ctrl = c.read(chatRoomProvider('r1').notifier);

    // Ilova fonda turganda kelgan xabar — faqat tarixda.
    repo.history = [...repo.history, msg('h2', 'Hujjatni yubordim', 5)];
    ctrl.reconnectNow();
    await until(() => sockets.length == 2 && connection(c) == WsStatus.open && keys(c).contains('h2'));
    expect(sockets, hasLength(2), reason: 'yangi ulanish ochilishi kerak');
    expect(connection(c), WsStatus.open);
    expect(keys(c), ['h1', 'h2']);

    // Yangi kanal tinglanadi, matn esa socket orqali ketadi (REST emas).
    sockets.last.add(
      jsonEncode({
        'id': 'p1',
        'sender_user_id': 'u2',
        'content': 'Oldim',
        'created_at': DateTime.utc(2026, 11, 12, 10, 6).toIso8601String(),
      }),
    );
    expect(ctrl.sendText('Rahmat'), ChatSendResult.sent);
    await until(() => received.isNotEmpty && keys(c).contains('p1'));
    expect(received.single['content'], 'Rahmat');
    expect(repo.restTexts, isEmpty);
    expect(keys(c), containsAllInOrder(['h1', 'h2', 'p1']));
  }, timeout: const Timeout(Duration(seconds: 30)));

  test('the room socket pings every 25 s and waits 10 s for the pong (MOBILE §7.1)', () {
    final ws = ChatSocketFactory(offlineApi()).room('r1');
    addTearDown(ws.dispose);
    expect(ws.pingInterval, const Duration(seconds: 25));
    expect(ws.pongTimeout, const Duration(seconds: 10));
    expect(ws.backoff, WsBackoff.exponential);
  });

  test('a real room socket answers ping with pong: it stays open and nothing reaches the chat', () async {
    final pings = <Map<String, dynamic>>[];
    final server2 = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server2.close(force: true));
    final open = <WebSocket>[];
    server2.listen((req) async {
      final ws = await WebSocketTransformer.upgrade(req);
      open.add(ws);
      ws.listen((data) {
        final m = jsonDecode(data as String) as Map<String, dynamic>;
        pings.add(m);
        if (m['event'] == 'ping') ws.add(jsonEncode({'event': 'pong', 'room_id': 'r1', 'created_at': 'now'}));
      });
    });
    final client = WsClient(
      () async => Uri.parse('ws://127.0.0.1:${server2.port}/ws/secure-chats/r1'),
      pingInterval: const Duration(milliseconds: 60),
    );
    final frames = <Map<String, dynamic>>[];
    client.events.listen(frames.add);
    await client.connect();
    await until(() => pings.length >= 3);
    expect(client.isOpen, isTrue);
    expect(open, hasLength(1), reason: 'pong kelib turibdi — qayta ulanmaydi');
    expect(frames, isEmpty, reason: 'pong xabar sifatida berilmaydi');
    await client.dispose();
    for (final s in open) {
      await s.close().timeout(const Duration(seconds: 2), onTimeout: () => null);
    }
  }, timeout: const Timeout(Duration(seconds: 30)));

  test('401 frame: refreshes the token, opens a new socket and stores the rejected text over REST', () async {
    final c = await openRoom();
    final ctrl = c.read(chatRoomProvider('r1').notifier);
    reject401 = true;
    expect(ctrl.sendText('Saqlansin'), ChatSendResult.sent);
    await until(() => sockets.length == 2 && connection(c) == WsStatus.open && repo.restTexts.isNotEmpty);
    expect(factory.refreshes, 1);
    expect(sockets, hasLength(2), reason: 'yangi token bilan yangi ulanish');
    expect(connection(c), WsStatus.open);
    expect(repo.restTexts, ['Saqlansin']);
    final mine = messages(c).singleWhere((e) => e.message.content == 'Saqlansin');
    expect(mine.key, 'srv-1');
    expect(mine.isPending, isFalse);
  }, timeout: const Timeout(Duration(seconds: 30)));
}
