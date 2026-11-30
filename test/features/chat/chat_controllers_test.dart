import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/chat_call.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/chat_order_lock.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_entry.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_notice.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_order_lock_provider.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_room_controller.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_rooms_controller.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_urgent_records_controller.dart';

import '../../helpers/real_timers.dart';
import 'chat_fakes.dart';

void main() {
  late FakeChatRepository repo;
  late FakeUserSocket userSocket;
  late FakeWs ws;
  late FakeBadges badges;

  ProviderContainer make(SessionState session) {
    repo = FakeChatRepository();
    userSocket = FakeUserSocket(offlineApi());
    ws = FakeWs();
    badges = FakeBadges();
    final c = ProviderContainer(
      overrides: [
        sessionProvider.overrideWith(() => FakeSession(session)),
        badgesProvider.overrideWith(() => badges),
        userSocketProvider.overrideWithValue(userSocket),
        chatRepositoryProvider.overrideWithValue(repo),
        chatSocketFactoryProvider.overrideWithValue(FakeSocketFactory(ws)),
      ],
      retry: (_, _) => null,
    );
    addTearDown(c.dispose);
    return c;
  }

  group('ChatRoomsController', () {
    test('loads, publishes the badge and follows user-socket events', () async {
      final c = make(signedIn());
      repo.roomList = [
        SecureRoom.fromJson({'id': 'r1', 'unread_count': 2, 'last_message_at': '2026-11-10T10:00:00Z'}),
        SecureRoom.fromJson({'id': 'r2', 'has_unread': true, 'last_message_at': '2026-11-11T10:00:00Z'}),
      ];
      c.listen(chatRoomsProvider, (_, _) {});
      final rooms = await c.read(chatRoomsProvider.future);
      await settle();
      expect(rooms.map((r) => r.id), ['r2', 'r1']);
      expect(c.read(badgesProvider).chats, 3);

      userSocket.frames.add({
        'event': 'secure_chat.message_created',
        'room_id': 'r1',
        'message': {'id': 'm1', 'sender_user_id': 'u2', 'content': 'Salom', 'created_at': '2026-11-12T10:00:00Z'},
      });
      await settle();
      var now = c.read(chatRoomsProvider).value!;
      expect(now.first.id, 'r1');
      expect(now.first.unreadCount, 3);
      expect(c.read(badgesProvider).chats, 4);

      // Boshqa odam o'qigani — mening hisoblagichim o'zgarmaydi.
      userSocket.frames.add({'event': 'secure_chat.read', 'room_id': 'r1', 'user_id': 'u2'});
      await settle();
      expect(c.read(chatRoomsProvider).value!.first.unreadCount, 3);

      userSocket.frames.add({'event': 'secure_chat.read', 'room_id': 'r1', 'user_id': 'me'});
      userSocket.frames.add({
        'event': 'secure_chat.read_only',
        'data': {'room_id': 'r2'},
      });
      await settle();
      now = c.read(chatRoomsProvider).value!;
      expect(now.firstWhere((r) => r.id == 'r1').unreadCount, 0);
      expect(now.firstWhere((r) => r.id == 'r2').readOnly, isTrue);
      expect(c.read(badgesProvider).chats, 1);

      // Qayta ulanganda ro'yxat qayta o'qiladi.
      final loads = repo.roomLoads;
      userSocket.reconnects.add(null);
      await settle();
      expect(repo.roomLoads, loads + 1);
    });

    test('the header badge recovers when the first load failed and a new message arrives', () async {
      // 2026-11-18: mijozda "Xabarlar" — sarlavhadagi tugma; ro'yxat ekrani ochilmasa ham son to'g'ri.
      final c = make(signedIn());
      repo.roomsError = ApiError(503);
      repo.roomList = [
        SecureRoom.fromJson({'id': 'r1', 'unread_count': 2, 'last_message_at': '2026-11-10T10:00:00Z'}),
      ];
      c.listen(chatRoomsProvider, (_, _) {});
      await expectLater(c.read(chatRoomsProvider.future), throwsA(isA<ApiError>()));
      await settle();
      expect(c.read(badgesProvider).chats, 0);

      userSocket.frames.add({
        'event': 'secure_chat.message_created',
        'room_id': 'r1',
        'message': {'id': 'm9', 'sender_user_id': 'u2', 'content': 'Salom', 'created_at': '2026-11-12T10:00:00Z'},
      });
      await waitTimers(const Duration(milliseconds: 700));
      await settle();
      expect(repo.roomLoads, 2);
      expect(c.read(chatRoomsProvider).value!.single.id, 'r1');
      expect(c.read(badgesProvider).chats, 2);
    });

    test('a pending seller without secure_chat never calls the API', () async {
      // `account_status: pending` — cheklangan rejim, kabinet hali yuklanmagan.
      final c = make(
        SessionState(
          status: AuthStatus.signedIn,
          user: AppUser.fromJson({'id': 'me', 'role': 'advokat', 'account_status': 'pending'}),
        ),
      );
      c.listen(chatRoomsProvider, (_, _) {});
      expect(await c.read(chatRoomsProvider.future), isEmpty);
      await settle();
      expect(repo.roomLoads, 0);
      expect(c.read(badgesProvider).chats, 0);
    });
  });

  group('ChatUrgentRecordsController', () {
    test('a client reads its own requests; records reload with the room list and on urgent events', () async {
      final c = make(signedIn());
      repo.records = {'r1': urgentRecord(roomId: 'r1')};
      c.listen(chatRoomsProvider, (_, _) {});
      c.listen(chatUrgentRecordsProvider, (_, _) {});
      await c.read(chatRoomsProvider.future);
      final records = await c.read(chatUrgentRecordsProvider.future);
      expect(records['r1']!.workId, 'LGT-20261112-AB12CD34');
      expect(repo.recordLoads, [(mine: true, assigned: false)]);

      await c.read(chatRoomsProvider.notifier).refresh();
      await settle();
      expect(repo.recordLoads, hasLength(2));

      userSocket.frames.add({'event': 'urgent_advokat.status_changed', 'record_id': 'u-1'});
      userSocket.frames.add({'event': 'urgent_advokat.completed', 'record_id': 'u-1'});
      await waitTimers(const Duration(milliseconds: 700));
      expect(repo.recordLoads, hasLength(3));
    });

    test('an advocate reads assigned records only while urgent_jobs is open', () async {
      final hidden = RolePolicyState(
        PolicyStatus.ready,
        RolePolicy.fromJson({
          'hidden_page_ids': ['urgent_jobs'],
        }),
      );
      final c = make(
        SessionState(
          status: AuthStatus.signedIn,
          user: AppUser.fromJson({'id': 'me', 'role': 'advokat'}),
          policy: hidden,
        ),
      );
      c.listen(chatUrgentRecordsProvider, (_, _) {});
      expect(await c.read(chatUrgentRecordsProvider.future), isEmpty);
      expect(repo.recordLoads, isEmpty);

      final open = make(signedIn(role: 'advokat'));
      open.listen(chatUrgentRecordsProvider, (_, _) {});
      await open.read(chatUrgentRecordsProvider.future);
      expect(repo.recordLoads, [(mine: false, assigned: true)]);
    });

    test('scope follows the session', () {
      expect(urgentRecordsScopeOf(const SessionState()), (userId: '', mine: false, assigned: false));
      expect(urgentRecordsScopeOf(signedIn(id: 'c1')), (userId: 'c1', mine: true, assigned: false));
      // Tasdiqlanmagan advokat: chat yopiq — hech narsa o'qilmaydi.
      final pending = SessionState(
        status: AuthStatus.signedIn,
        user: AppUser.fromJson({'id': 's1', 'role': 'yurist', 'account_status': 'pending'}),
      );
      expect(urgentRecordsScopeOf(pending), (userId: '', mine: false, assigned: false));
    });
  });

  group('ChatOrderLockController', () {
    const key = (orderId: 'o-1', roomId: 'r1');
    Future<void> settleLock() => waitTimers(ChatOrderLockController.settle + const Duration(milliseconds: 100));

    test('a completed order locks the chat at once and stays locked', () async {
      final c = make(signedIn());
      repo.lock = const ChatOrderLock(chatReadOnly: false, callsAllowed: true);
      c.listen(chatOrderLockProvider(key), (_, _) {});
      expect((await c.read(chatOrderLockProvider(key).future))!.chatReadOnly, isFalse);

      // Boshqa buyurtma — e'tiborsiz.
      userSocket.frames.add({'event': 'marketplace.order_completed', 'order_id': 'o-2'});
      await settle();
      expect(c.read(chatOrderLockProvider(key)).value!.chatReadOnly, isFalse);

      userSocket.frames.add({'event': 'marketplace.order_completed', 'order_id': 'o-1'});
      await settle();
      var lock = c.read(chatOrderLockProvider(key)).value!;
      expect(lock.chatReadOnly, isTrue);
      expect(lock.callsAllowed, isFalse);

      // Keyingi yangilanish hodisasi yakunlangan chatni qayta ochmaydi.
      userSocket.frames.add({'event': 'marketplace.full_payment_paid', 'order_id': 'o-1'});
      await settleLock();
      lock = c.read(chatOrderLockProvider(key)).value!;
      expect(lock.chatReadOnly, isTrue);
      expect(repo.lockLoads, ['o-1']);
    });

    test('an order update re-reads the lock after a short pause; a failed read keeps the current one', () async {
      final c = make(signedIn());
      repo.lock = const ChatOrderLock(chatReadOnly: false, callsAllowed: false);
      c.listen(chatOrderLockProvider(key), (_, _) {});
      await c.read(chatOrderLockProvider(key).future);

      repo.lock = const ChatOrderLock(chatReadOnly: false, callsAllowed: true);
      userSocket.frames.add({
        'event': 'notification.created',
        'notification': {
          'data': {'event': 'marketplace_order_accepted', 'order_id': 'o-1'},
        },
      });
      await settle();
      expect(repo.lockLoads, ['o-1'], reason: 'backend ulgurishi uchun kutadi');
      await settleLock();
      expect(repo.lockLoads, ['o-1', 'o-1']);
      expect(c.read(chatOrderLockProvider(key)).value!.callsAllowed, isTrue);

      // Buyurtma id'sisiz yangilanish — xona bo'yicha; o'qish xatosi qulfni o'zgartirmaydi.
      repo.lockError = ApiError(503);
      userSocket.frames.add({'event': 'marketplace.order_paid', 'room_id': 'r1'});
      await settleLock();
      expect(repo.lockLoads, hasLength(3));
      expect(c.read(chatOrderLockProvider(key)).value!.callsAllowed, isTrue);
    });
  });

  group('ChatRoomController', () {
    Future<ProviderContainer> openRoom({List<SecureMessage> history = const []}) async {
      final c = make(signedIn());
      repo.history = history;
      c.listen(chatRoomsProvider, (_, _) {});
      await c.read(chatRoomsProvider.future);
      c.listen(chatRoomProvider('r1'), (_, _) {});
      await c.read(chatRoomProvider('r1').future);
      await settle();
      return c;
    }

    List<MessageEntry> messages(ProviderContainer c) =>
        c.read(chatRoomProvider('r1')).value!.entries.whereType<MessageEntry>().toList();

    test('sends over the open socket and replaces the bubble with the echo', () async {
      final c = await openRoom(
        history: [
          SecureMessage.fromJson({
            'id': 'h1',
            'sender_user_id': 'u2',
            'content': 'Assalomu alaykum',
            'created_at': '2026-11-12T09:00:00Z',
          }),
        ],
      );
      ws.setOpen(true);
      final ctrl = c.read(chatRoomProvider('r1').notifier);
      final reply = messages(c).single.message;
      expect(ctrl.sendText('  Salom  ', replyTo: reply), ChatSendResult.sent);
      expect(ws.sent.single, {
        'content': 'Salom',
        'message_type': 'text',
        'meta': {'reply_to_message_id': 'h1'},
      });
      expect(messages(c).last.isPending, isTrue);
      expect(messages(c).last.message.replyTo!.id, 'h1');

      ws.frames.add({
        'message': {
          'id': 's1',
          'sender_user_id': 'me',
          'filtered_content': 'Salom',
          'created_at': '2026-11-12T10:00:00Z',
        },
      });
      await settle();
      final list = messages(c);
      expect(list.map((e) => e.key), ['h1', 's1']);
      expect(list.last.isPending, isFalse);
      expect(repo.restTexts, isEmpty);
      // Xonalar ro'yxati ham yangilandi.
      expect(c.read(chatRoomsProvider).value!.single.lastMessage!.content, 'Salom');

      // Takror kadr — e'tiborsiz.
      ws.frames.add({'id': 's1', 'sender_user_id': 'me', 'content': 'Salom'});
      await settle();
      expect(messages(c), hasLength(2));
    });

    test('falls back to REST when the socket is closed', () async {
      final c = await openRoom();
      final ctrl = c.read(chatRoomProvider('r1').notifier);
      expect(ctrl.sendText('Yordam kerak'), ChatSendResult.sent);
      await settle();
      expect(ws.sent, isEmpty);
      expect(repo.restTexts, ['Yordam kerak']);
      expect(messages(c).single.key, 'srv-1');
      expect(messages(c).single.isPending, isFalse);
    });

    test('contacts never leave the composer; empty text is ignored', () async {
      final c = await openRoom();
      ws.setOpen(true);
      final ctrl = c.read(chatRoomProvider('r1').notifier);
      expect(ctrl.sendText('telegram: @ali_valiyev'), ChatSendResult.contactBlocked);
      expect(ctrl.sendText('+998 90 123 45 67'), ChatSendResult.contactBlocked);
      expect(ctrl.sendText('   '), ChatSendResult.empty);
      expect(ws.sent, isEmpty);
      expect(messages(c), isEmpty);
    });

    test('error frames: 409 finishes the chat, 403 fails pending messages', () async {
      final c = await openRoom();
      ws.setOpen(true);
      final ctrl = c.read(chatRoomProvider('r1').notifier);
      ctrl.sendText('Birinchi');
      ws.frames.add({'event': 'error', 'status_code': 403, 'detail': ''});
      await settle();
      var data = c.read(chatRoomProvider('r1')).value!;
      expect(messages(c).single.isFailed, isTrue);
      expect(data.notice!.kind, ChatNoticeKind.forbidden);

      ctrl.sendText('Ikkinchi');
      ws.frames.add({'event': 'error', 'status_code': 409});
      await settle();
      data = c.read(chatRoomProvider('r1')).value!;
      expect(data.finished, isTrue);
      expect(data.notice!.kind, ChatNoticeKind.finished);
      expect(ctrl.sendText('Uchinchi'), ChatSendResult.closed);
    });

    test('401 frame: reconnects and stores pending messages over REST', () async {
      final c = await openRoom();
      ws.setOpen(true);
      c.read(chatRoomProvider('r1').notifier).sendText('Saqlansin');
      ws.frames.add({'event': 'error', 'status_code': 401});
      await settle();
      expect(ws.reconnectCalls, 1);
      expect(repo.restTexts, ['Saqlansin']);
      expect(messages(c).single.key, 'srv-1');
    });

    test('call events: incoming card and minimal call lines', () async {
      final c = await openRoom();
      ws.frames.add({
        'event': 'call.created',
        'call_id': 'c1',
        'caller_user_id': 'u2',
        'call': {'id': 'c1', 'status': 'ringing', 'call_type': 'audio'},
      });
      await settle();
      var data = c.read(chatRoomProvider('r1')).value!;
      expect(data.incomingCall!.id, 'c1');
      expect(data.incomingCall!.isVideo, isFalse);
      expect(data.entries.whereType<CallLineEntry>().single.kind, CallLineKind.started);

      ws.frames.add({'event': 'call.ended', 'call_id': 'c1'});
      await settle();
      data = c.read(chatRoomProvider('r1')).value!;
      expect(data.incomingCall, isNull);
      expect(data.entries.whereType<CallLineEntry>().map((e) => e.kind), [CallLineKind.started, CallLineKind.ended]);
    });

    test('socket open checks for a fresh call started by someone else', () async {
      final c = await openRoom();
      repo.callList = [
        ChatCall.fromJson({
          'id': 'c7',
          'caller_user_id': 'u2',
          'status': 'active',
          'call_type': 'video',
          'started_at': DateTime.now().toUtc().toIso8601String(),
        }),
      ];
      ws.setOpen(true);
      await settle();
      expect(c.read(chatRoomProvider('r1')).value!.incomingCall!.id, 'c7');
      c.read(chatRoomProvider('r1').notifier).dismissCall('c7');
      expect(c.read(chatRoomProvider('r1')).value!.incomingCall, isNull);
    });

    test("a result message for this room's record finishes the chat", () async {
      final c = await openRoom();
      repo.records = {'r1': urgentRecord(id: 'u-1', roomId: 'r1')};
      c.listen(chatUrgentRecordsProvider, (_, _) {});
      await c.read(chatUrgentRecordsProvider.future);

      // Boshqa yozuvning natijasi — chat ochiq qoladi.
      ws.frames.add({
        'id': 'res0',
        'sender_user_id': 'u2',
        'message_type': 'result',
        'content': 'Boshqa ish yakunlandi',
        'meta': {'urgent_advokat_request_id': 'u-0'},
        'created_at': '2026-11-12T10:00:00Z',
      });
      await settle();
      expect(c.read(chatRoomProvider('r1')).value!.finished, isFalse);

      ws.frames.add({
        'message': {
          'id': 'res1',
          'sender_user_id': 'u2',
          'message_type': 'result',
          'content': 'Chat konsultatsiya yakunlandi',
          'meta': {'urgent_advokat_request_id': 'u-1', 'source': 'tezkor_advokat'},
          'created_at': '2026-11-12T10:05:00Z',
        },
      });
      await settle();
      final data = c.read(chatRoomProvider('r1')).value!;
      expect(data.finished, isTrue);
      expect(messages(c).map((e) => e.key), ['res0', 'res1']);
      expect(c.read(chatRoomProvider('r1').notifier).sendText('Rahmat'), ChatSendResult.closed);
    });

    test('completing the urgent chat: 403 is reported, 409 counts as done', () async {
      final c = await openRoom();
      final ctrl = c.read(chatRoomProvider('r1').notifier);
      repo.completeError = ApiError(403, code: 'forbidden');
      await expectLater(ctrl.completeUrgentChat('u-1', 'Xulosa'), throwsA(isA<ApiError>()));
      expect(c.read(chatRoomProvider('r1')).value!.finished, isFalse);

      repo.completeError = ApiError(409);
      await ctrl.completeUrgentChat('u-1', 'Xulosa');
      expect(c.read(chatRoomProvider('r1')).value!.finished, isTrue);

      repo.completeError = null;
    });
  });
}
