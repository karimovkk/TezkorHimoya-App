// MD 2026-11-26 §8–9: "yozmoqda…" (xona socketi, 4 s da bir marta `start`, bo'shaganda va chiqishda
// `stop`, suhbatdoshniki 6 s da o'zi o'chadi, xabari kelsa — darhol) va onlayn holat (ishtirokchi
// maydonlari, `presence.changed`, eskirgan "onlayn" ko'rsatilmaydi, sarlavha matni). Tarmoq yo'q.
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations_en.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations_uz.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/peer_presence.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_participant.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_presence.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_room_controller.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_rooms_controller.dart';

import 'chat_fakes.dart';

class _Repo extends FakeChatRepository {
  int roomReads = 0;
  SecureRoom? detail;

  @override
  Future<SecureRoom?> room(String roomId) async {
    roomReads++;
    return detail;
  }
}

void main() {
  late _Repo repo;
  late FakeWs ws;
  late FakeUserSocket userSocket;

  setUp(() {
    repo = _Repo();
    ws = FakeWs();
    userSocket = FakeUserSocket(offlineApi());
  });

  List<Override> overrides() => [
    sessionProvider.overrideWith(() => FakeSession(signedIn())),
    badgesProvider.overrideWith(FakeBadges.new),
    userSocketProvider.overrideWithValue(userSocket),
    chatRepositoryProvider.overrideWithValue(repo),
    chatSocketFactoryProvider.overrideWithValue(FakeSocketFactory(ws)),
  ];

  Map<String, dynamic> roomJson({Map<String, dynamic> peer = const {}}) => {
    'id': 'r1',
    'status': 'active',
    'participants': [
      {'user_id': 'me', 'role': 'client', 'name': 'Men'},
      {'user_id': 'u2', 'role': 'advokat', 'name': 'Bekzod', ...peer},
    ],
  };

  ProviderContainer open(FakeAsync async, {Map<String, dynamic> peer = const {}}) {
    repo.roomList = [SecureRoom.fromJson(roomJson(peer: peer))];
    final c = ProviderContainer(overrides: overrides(), retry: (_, _) => null);
    addTearDown(c.dispose);
    c.listen(chatRoomsProvider, (_, _) {});
    c.listen(chatRoomProvider('r1'), (_, _) {});
    async.elapse(const Duration(milliseconds: 10));
    ws.setOpen(true);
    async.elapse(const Duration(milliseconds: 10));
    return c;
  }

  ChatRoomController ctrl(ProviderContainer c) => c.read(chatRoomProvider('r1').notifier);
  List<String> typing(ProviderContainer c) => c.read(chatRoomProvider('r1')).value!.typing;
  List<Map<String, dynamic>> typingSent() => ws.sent.where((m) => m['event'] == 'typing').toList();

  group('typing — sending', () {
    test('start at most once per 4 s while composing; stop when cleared; no text in the frame', () {
      fakeAsync((async) {
        final c = open(async);
        final t0 = DateTime(2026, 11, 26, 12);
        ctrl(c).composing(true, now: t0);
        ctrl(c).composing(true, now: t0.add(const Duration(seconds: 1)));
        ctrl(c).composing(true, now: t0.add(const Duration(seconds: 3)));
        expect(typingSent(), [
          {'event': 'typing', 'state': 'start'},
        ]);
        ctrl(c).composing(true, now: t0.add(const Duration(seconds: 4)));
        expect(typingSent().length, 2);
        ctrl(c).composing(false);
        expect(typingSent().last, {'event': 'typing', 'state': 'stop'});
        // Bo'sh maydonda qayta "stop" ketmaydi.
        ctrl(c).composing(false);
        expect(typingSent().length, 3);
        for (final m in typingSent()) {
          expect(m.keys.toSet(), {'event', 'state'});
        }
      });
    });

    test('leaving the room sends stop if typing was announced', () {
      fakeAsync((async) {
        final c = open(async);
        ctrl(c).composing(true);
        c.dispose();
        async.flushMicrotasks();
        expect(typingSent().last, {'event': 'typing', 'state': 'stop'});
      });
    });

    test('closed socket: nothing is sent', () {
      fakeAsync((async) {
        final c = open(async);
        ws.setOpen(false);
        async.flushMicrotasks();
        ctrl(c).composing(true);
        expect(typingSent(), isEmpty);
      });
    });
  });

  group('typing — receiving', () {
    Map<String, dynamic> frame(String user, String state, {String name = 'Bekzod', String room = 'r1'}) => {
      'event': 'chat.typing',
      'room_id': room,
      'user_id': user,
      'name': name,
      'state': state,
      'at': '2026-11-26T12:00:00Z',
    };

    test('shows the typer, refresh keeps it, expires after 6 s without refresh', () {
      fakeAsync((async) {
        final c = open(async);
        ws.frames.add(frame('u2', 'start'));
        async.flushMicrotasks();
        expect(typing(c), ['Bekzod']);
        async.elapse(const Duration(seconds: 4));
        ws.frames.add(frame('u2', 'start'));
        async.elapse(const Duration(seconds: 4));
        expect(typing(c), ['Bekzod'], reason: 'refreshed 4 s ago');
        async.elapse(const Duration(milliseconds: 2100));
        expect(typing(c), isEmpty);
      });
    });

    test('stop, own frames, other rooms and a message from the typer', () {
      fakeAsync((async) {
        final c = open(async);
        ws.frames.add(frame('me', 'start'));
        ws.frames.add(frame('u2', 'start', room: 'r9'));
        async.flushMicrotasks();
        expect(typing(c), isEmpty);
        ws.frames.add(frame('u2', 'start'));
        async.flushMicrotasks();
        ws.frames.add(frame('u2', 'stop'));
        async.flushMicrotasks();
        expect(typing(c), isEmpty);
        ws.frames.add(frame('u2', 'start'));
        async.flushMicrotasks();
        ws.frames.add({'id': 'm1', 'sender_user_id': 'u2', 'content': 'Salom', 'created_at': '2026-11-26T12:00:01Z'});
        async.flushMicrotasks();
        expect(typing(c), isEmpty);
      });
    });
  });

  group('presence', () {
    test('participant fields: absent — unknown; present — parsed', () {
      final none = SecureParticipant.fromJson({'user_id': 'u2', 'name': 'B'});
      expect(none.presence, isNull);
      final p = SecureParticipant.fromJson({
        'user_id': 'u2',
        'is_online': false,
        'last_seen_at': null,
        'last_seen_category': 'this_week',
      });
      expect(p.presence!.online, isFalse);
      expect(p.presence!.lastSeenAt, isNull);
      expect(p.presence!.category, 'this_week');
      final odd = PeerPresence.tryParse({'is_online': false, 'last_seen_category': 'yesterday'});
      expect(odd!.category, '', reason: 'unknown category = unavailable');
    });

    test('room participants seed the map; presence.changed updates only this room participants', () {
      fakeAsync((async) {
        final c = open(async, peer: {'is_online': false, 'last_seen_category': 'recently'});
        c.listen(chatPresenceProvider('r1'), (_, _) {});
        async.flushMicrotasks();
        expect(c.read(chatPresenceProvider('r1'))['u2']!.category, 'recently');
        userSocket.frames.add({'event': 'presence.changed', 'user_id': 'stranger', 'is_online': true});
        userSocket.frames.add({'event': 'presence.changed', 'user_id': 'u2', 'is_online': true});
        async.flushMicrotasks();
        final map = c.read(chatPresenceProvider('r1'));
        expect(map.containsKey('stranger'), isFalse);
        expect(map['u2']!.onlineAt(DateTime.now()), isTrue);
      });
    });

    test('refreshes the room every 60 s and drops presence the backend no longer gives', () {
      fakeAsync((async) {
        final c = open(async, peer: {'is_online': true});
        c.listen(chatPresenceProvider('r1'), (_, _) {});
        async.flushMicrotasks();
        expect(c.read(chatPresenceProvider('r1')), contains('u2'));
        repo.detail = SecureRoom.fromJson(roomJson());
        async.elapse(PeerPresence.refreshEvery);
        expect(repo.roomReads, 1);
        expect(c.read(chatPresenceProvider('r1')), isEmpty);
      });
    });

    test('stale online is not shown', () {
      final t = DateTime(2026, 11, 26, 12);
      final p = PeerPresence(online: true, receivedAt: t);
      expect(p.onlineAt(t.add(const Duration(seconds: 60))), isTrue);
      expect(p.onlineAt(t.add(const Duration(seconds: 91))), isFalse);
    });

    test('header text in uz and en', () {
      final uz = AppLocalizationsUz();
      final en = AppLocalizationsEn();
      final now = DateTime(2026, 11, 26, 18);
      PeerPresence seen(DateTime at) => PeerPresence(online: false, receivedAt: now, lastSeenAt: at);
      expect(chatPresenceText(uz, null, now: now), '');
      expect(chatPresenceText(uz, PeerPresence(online: true, receivedAt: now), now: now), 'onlayn');
      expect(chatPresenceText(uz, seen(DateTime(2026, 11, 26, 14, 5)), now: now), 'oxirgi marta 14:05');
      expect(chatPresenceText(uz, seen(DateTime(2026, 11, 25, 9, 30)), now: now), 'oxirgi marta kecha 09:30');
      expect(chatPresenceText(uz, seen(DateTime(2026, 11, 20, 9)), now: now), 'oxirgi marta 20.11.2026');
      expect(
        chatPresenceText(
          en,
          PeerPresence(online: false, receivedAt: now, category: 'long_ago'),
          now: now,
        ),
        'last seen a long time ago',
      );
      expect(chatPresenceText(en, PeerPresence(online: false, receivedAt: now), now: now), '');
    });
  });
}
