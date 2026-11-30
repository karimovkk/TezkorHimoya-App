import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_entry.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_notice.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_room_controller.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_rooms_controller.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_timeline.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chat_room_screen.dart';

import '../../helpers/app_harness.dart';
import 'chat_fakes.dart';

// Chat ishonchliligi (2026-11-21, F4-chat-realtime):
// - socket orqali ketgan matnning nusxasi 12 s ichida kelmasa — tarixdan
//   tekshiriladi (aynan mos matn), topilmasa REST, u ham o'tmasa —
//   "Yuborilmadi · Qayta yuborish";
// - ochiq xonaga user socketdagi `secure_chat.message_created` ham tushadi
//   (bir marta; qisqa nusxa to'liq nusxa bilan almashadi).

/// Tarix va REST'ni boshqariladigan soxta ombor.
class _Repo extends FakeChatRepository {
  int historyLoads = 0;

  /// Berilsa, `messages()` shu xato bilan tugaydi (olib tashlanguncha).
  Object? historyError;

  /// Berilsa, birinchi `messages()` shu tugaguncha kutadi (tarix "yo'lda").
  Completer<void>? historyGate;

  /// Berilsa, `sendText()` shu xato bilan tugaydi.
  Object? restError;
  final restAttempts = <String>[];

  @override
  Future<List<SecureMessage>> messages(String roomId) async {
    historyLoads++;
    final gate = historyGate;
    if (gate != null) {
      historyGate = null;
      await gate.future;
    }
    final e = historyError;
    if (e != null) throw e;
    return history;
  }

  @override
  Future<SecureMessage> sendText(String roomId, String content, {String replyToId = ''}) async {
    restAttempts.add(content);
    final e = restError;
    if (e != null) throw e;
    return super.sendText(roomId, content, replyToId: replyToId);
  }
}

SecureMessage _mine(String id, String text, {Map<String, dynamic> extra = const {}}) => SecureMessage.fromJson({
  'id': id,
  'sender_user_id': 'me',
  'content': text,
  'created_at': '2026-11-21T10:00:00Z',
  ...extra,
});

Map<String, dynamic> _userEvent(String roomId, Map<String, dynamic> message) => {
  'event': 'secure_chat.message_created',
  'room_id': roomId,
  'message': message,
};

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

  /// Xona ochiladi (fakeAsync ichida): ro'yxat, tarix, socket.
  ProviderContainer open(FakeAsync async, {List<SecureMessage> history = const [], bool socketOpen = true}) {
    repo.roomList = [
      SecureRoom.fromJson({'id': 'r1', 'status': 'active'}),
    ];
    repo.history = history;
    final c = ProviderContainer(overrides: overrides(), retry: (_, _) => null);
    addTearDown(c.dispose);
    c.listen(chatRoomsProvider, (_, _) {});
    c.listen(chatRoomProvider('r1'), (_, _) {});
    async.elapse(const Duration(milliseconds: 10));
    if (socketOpen) {
      ws.setOpen(true);
      async.elapse(const Duration(milliseconds: 10));
    }
    return c;
  }

  ChatRoomController ctrl(ProviderContainer c) => c.read(chatRoomProvider('r1').notifier);

  List<MessageEntry> messages(ProviderContainer c) =>
      c.read(chatRoomProvider('r1')).value!.entries.whereType<MessageEntry>().toList();

  group('echo timeout (12 s)', () {
    test('the echo arriving in time cancels the check: no history read, no REST, no reconnect', () {
      fakeAsync((async) {
        final c = open(async);
        expect(ctrl(c).sendText('Salom'), ChatSendResult.sent);
        async.elapse(const Duration(seconds: 11));
        ws.frames.add({'id': 's1', 'sender_user_id': 'me', 'content': 'Salom', 'created_at': '2026-11-21T10:00:00Z'});
        async.elapse(const Duration(seconds: 5));
        expect(messages(c).single.key, 's1');
        expect(messages(c).single.isPending, isFalse);
        expect(repo.historyLoads, 1, reason: 'faqat ochilishdagi tarix');
        expect(repo.restAttempts, isEmpty);
        expect(ws.reconnectCalls, 0);
      });
    });

    test('no echo: the message is found in history — marked sent, never re-sent; the open socket reconnects', () {
      fakeAsync((async) {
        final c = open(async);
        ctrl(c).sendText('Salom');
        async.elapse(const Duration(seconds: 11));
        expect(messages(c).single.isPending, isTrue);
        expect(repo.historyLoads, 1);

        // Server xabarni olgan, nusxasi esa yo'qolgan (yarim uzilgan socket).
        repo.history = [_mine('s1', 'Salom')];
        async.elapse(const Duration(seconds: 1, milliseconds: 50));
        final m = messages(c).single;
        expect(m.key, 's1');
        expect(m.isPending, isFalse);
        expect(m.isFailed, isFalse);
        expect(repo.historyLoads, 2);
        expect(repo.restAttempts, isEmpty, reason: 'takror xabar bo‘lmasin');
        expect(ws.reconnectCalls, 1, reason: '"ochiq" ulanish shubhali — yangisi ochiladi');
      });
    });

    test('no echo and not in history: sent over REST with the reply kept', () {
      fakeAsync((async) {
        final c = open(
          async,
          history: [
            SecureMessage.fromJson({
              'id': 'h1',
              'sender_user_id': 'u2',
              'content': 'Hujjatni yuboring',
              'created_at': '2026-11-21T09:00:00Z',
            }),
          ],
        );
        final reply = messages(c).single.message;
        ctrl(c).sendText('Yubordim', replyTo: reply);
        expect(ws.sent.single['meta'], {'reply_to_message_id': 'h1'});
        async.elapse(const Duration(seconds: 12, milliseconds: 50));
        expect(repo.restAttempts, ['Yubordim']);
        final m = messages(c).singleWhere((e) => e.message.content == 'Yubordim');
        expect(m.key, 'srv-1');
        expect(m.isPending, isFalse);
        expect(m.message.replyToId, 'h1');
        // Ro'yxat ham yangilandi.
        expect(c.read(chatRoomsProvider).value!.single.lastMessage!.content, 'Yubordim');
      });
    });

    test('REST fails too: "not sent" with one notice; the rest of the batch is not tried offline', () {
      fakeAsync((async) {
        final c = open(async);
        ctrl(c).sendText('Birinchi');
        async.elapse(const Duration(seconds: 2));
        ctrl(c).sendText('Ikkinchi');
        repo.restError = ApiError.network();
        async.elapse(const Duration(seconds: 10, milliseconds: 50));
        expect(repo.historyLoads, 2, reason: 'bitta tekshiruv — ikkala xabar uchun');
        expect(repo.restAttempts, ['Birinchi'], reason: 'internet yo‘q — ikkinchisi urinilmaydi');
        expect(messages(c).map((e) => e.isFailed), [true, true]);
        final notice = c.read(chatRoomProvider('r1')).value!.notice;
        expect(notice!.kind, ChatNoticeKind.sendFailed);

        // Ikkinchi xabarning taymeri ham to'xtagan — keyin yana tekshiruv yo'q.
        async.elapse(const Duration(seconds: 30));
        expect(repo.historyLoads, 2);
        expect(repo.restAttempts, ['Birinchi']);

        // "Qayta yuborish": socket orqali, nusxasi kelsa — yuborildi.
        repo.restError = null;
        ctrl(c).retry(messages(c).first.key);
        expect(ws.sent.last['content'], 'Birinchi');
        ws.frames.add({
          'id': 's9',
          'sender_user_id': 'me',
          'content': 'Birinchi',
          'created_at': '2026-11-21T10:01:00Z',
        });
        async.elapse(const Duration(milliseconds: 10));
        expect(messages(c).where((e) => e.key == 's9').single.isPending, isFalse);
        expect(messages(c).where((e) => e.isFailed).single.message.content, 'Ikkinchi');
      });
    });

    test('history cannot be read: "not sent" without REST; a later history read that has it settles the bubble', () {
      fakeAsync((async) {
        final c = open(async);
        ctrl(c).sendText('Salom');
        repo.historyError = ApiError.network();
        async.elapse(const Duration(seconds: 12, milliseconds: 50));
        expect(messages(c).single.isFailed, isTrue);
        expect(repo.restAttempts, isEmpty, reason: 'yetgan-yetmagani noma‘lum — takror bo‘lmasin');
        expect(c.read(chatRoomProvider('r1')).value!.notice!.kind, ChatNoticeKind.sendFailed);

        // Qayta ulanishda tarix o'qiladi — xabar serverga yetgan ekan.
        repo.historyError = null;
        repo.history = [_mine('s1', 'Salom')];
        ws.reconnects.add(null);
        async.elapse(const Duration(milliseconds: 10));
        final m = messages(c).single;
        expect(m.key, 's1');
        expect(m.isFailed, isFalse);
        expect(m.isPending, isFalse);
      });
    });

    test('a socket that already reopened is not reconnected again; a REST 409 finishes the chat', () {
      fakeAsync((async) {
        final c = open(async);
        ctrl(c).sendText('Salom');
        // Ulanish o'zi uzilib, qayta ochildi (yangi ulanish raqami).
        ws.setOpen(false);
        ws.setOpen(true);
        repo.restError = ApiError(409);
        async.elapse(const Duration(seconds: 12, milliseconds: 50));
        expect(ws.reconnectCalls, 0);
        expect(repo.restAttempts, ['Salom']);
        final data = c.read(chatRoomProvider('r1')).value!;
        expect(data.finished, isTrue);
        expect(messages(c).single.isFailed, isTrue);
        expect(ctrl(c).sendText('Yana'), ChatSendResult.closed);
      });
    });

    test('a text sent on a newer connection is not swept with the older one — it waits for its own 12 s', () {
      fakeAsync((async) {
        final c = open(async);
        ctrl(c).sendText('Birinchi');
        // Ulanish uzilib, qayta ochildi; ikkinchi xabar yangi ulanishda ketdi.
        ws.setOpen(false);
        ws.setOpen(true);
        async.elapse(const Duration(seconds: 5));
        ctrl(c).sendText('Ikkinchi');
        async.elapse(const Duration(seconds: 7, milliseconds: 50));
        expect(repo.restAttempts, ['Birinchi']);
        expect(ws.reconnectCalls, 0, reason: 'eski ulanish allaqachon almashgan');
        expect(messages(c).singleWhere((e) => e.message.content == 'Ikkinchi').isPending, isTrue);

        async.elapse(const Duration(seconds: 5));
        expect(repo.restAttempts, ['Birinchi', 'Ikkinchi']);
        expect(ws.reconnectCalls, 1, reason: 'hozirgi ulanish javob bermadi');
        expect(messages(c).where((e) => e.isPending), isEmpty);
      });
    });

    test('a 401 frame takes the pending text to REST; the echo timer does not send it twice', () {
      fakeAsync((async) {
        final c = open(async);
        ctrl(c).sendText('Saqlansin');
        ws.frames.add({'event': 'error', 'status_code': 401});
        async.elapse(const Duration(milliseconds: 10));
        expect(repo.restAttempts, ['Saqlansin']);
        async.elapse(const Duration(seconds: 20));
        expect(repo.restAttempts, ['Saqlansin']);
        expect(repo.historyLoads, 1);
        expect(messages(c).single.key, 'srv-1');
      });
    });
  });

  test('matching my own copy: pending exact → failed exact → first pending of the same type', () {
    MessageEntry entry(String key, String text, ChatSendState state) => MessageEntry(
      key: key,
      order: 0,
      state: state,
      message: SecureMessage(id: key, senderId: 'me', content: text),
    );
    final entries = <ChatEntry>[
      entry('tmp-1', 'Salom', ChatSendState.failed),
      entry('tmp-2', 'Rahmat', ChatSendState.pending),
      entry('tmp-3', 'Salom', ChatSendState.pending),
    ];
    expect(pendingIndexFor(entries, _mine('s1', 'Salom'), includeFailed: true), 2);
    entries.removeAt(2);
    expect(pendingIndexFor(entries, _mine('s1', 'Salom'), includeFailed: true), 0, reason: 'kechikib yetgan xabar');
    expect(pendingIndexFor(entries, _mine('s1', 'Salom')), 1, reason: 'eski qoida: birinchi kutilayotgani');
    expect(pendingIndexFor(entries, _mine('s1', 'Boshqa'), exactOnly: true, includeFailed: true), -1);
    expect(pendingIndexFor(entries, _mine('s1', 'Boshqa'), includeFailed: true), 1);
  });

  group('user socket → open room', () {
    test('room socket down: the message shows at once, once; the full copy replaces the short one', () {
      fakeAsync((async) {
        final c = open(async, socketOpen: false);
        final summary = {
          'id': 'm1',
          'sender_user_id': 'u2',
          'message_type': 'file',
          'content': 'ariza.pdf',
          'created_at': '2026-11-21T10:00:00Z',
        };
        userSocket.frames.add(_userEvent('r1', summary));
        userSocket.frames.add(_userEvent('r1', summary));
        // Boshqa xona — e'tiborsiz.
        userSocket.frames.add(_userEvent('r2', {...summary, 'id': 'x1'}));
        async.elapse(const Duration(milliseconds: 10));
        expect(messages(c).map((e) => e.key), ['m1']);
        expect(messages(c).single.message.file, isNull, reason: 'qisqa nusxa');

        // Tarix bir oz kutib qayta o'qiladi — to'liq nusxa (fayl bilan).
        repo.history = [
          SecureMessage.fromJson({
            ...summary,
            'meta': {'file_name': 'ariza.pdf', 'download_url': '/x', 'size': 2048, 'mime_type': 'application/pdf'},
          }),
        ];
        async.elapse(ChatRoomController.upgradeDelay + const Duration(milliseconds: 50));
        final m = messages(c).single;
        expect(m.key, 'm1');
        expect(m.message.file!.fileName, 'ariza.pdf');

        // Xona socketi keyin o'sha xabarni bersa — takror yo'q.
        ws.frames.add({
          ...summary,
          'meta': {'file_name': 'ariza.pdf'},
        });
        async.elapse(const Duration(milliseconds: 10));
        expect(messages(c), hasLength(1));
      });
    });

    test('room socket open: the room copy arriving within the grace wins — no extra reads, no reconnect', () {
      fakeAsync((async) {
        final c = open(async);
        final msg = {'id': 'm2', 'sender_user_id': 'u2', 'content': 'Salom', 'created_at': '2026-11-21T10:00:00Z'};
        userSocket.frames.add(_userEvent('r1', msg));
        async.elapse(const Duration(milliseconds: 300));
        expect(messages(c), isEmpty, reason: 'to‘liq nusxa kutiladi');
        ws.frames.add({
          ...msg,
          'sender': {'id': 'u2', 'name': 'Dilnoza Rahimova', 'role': 'advokat'},
        });
        async.elapse(ChatRoomController.userCopyGrace + ChatRoomController.upgradeDelay);
        expect(messages(c).single.message.sender!.name, 'Dilnoza Rahimova');
        expect(repo.historyLoads, 1);
        expect(ws.reconnectCalls, 0);
      });
    });

    test('room socket "open" but silent: after the grace the message shows and the socket reconnects', () {
      fakeAsync((async) {
        final c = open(async);
        userSocket.frames.add(
          _userEvent('r1', {
            'id': 'm3',
            'sender_user_id': 'u2',
            'content': 'Qayerdasiz?',
            'created_at': '2026-11-21T10:00:00Z',
          }),
        );
        async.elapse(ChatRoomController.userCopyGrace - const Duration(milliseconds: 100));
        expect(messages(c), isEmpty);
        async.elapse(const Duration(milliseconds: 200));
        expect(messages(c).single.message.content, 'Qayerdasiz?');
        expect(ws.reconnectCalls, 1);
      });
    });

    test('heard before the history arrived: added once after it (not lost, not doubled)', () {
      fakeAsync((async) {
        final gate = Completer<void>();
        repo.historyGate = gate;
        repo.roomList = [
          SecureRoom.fromJson({'id': 'r1', 'status': 'active'}),
        ];
        final c = ProviderContainer(overrides: overrides(), retry: (_, _) => null);
        addTearDown(c.dispose);
        c.listen(chatRoomsProvider, (_, _) {});
        c.listen(chatRoomProvider('r1'), (_, _) {});
        async.elapse(const Duration(milliseconds: 10));
        userSocket.frames.add(
          _userEvent('r1', {
            'id': 'm4',
            'sender_user_id': 'u2',
            'content': 'Kech keldim',
            'created_at': '2026-11-21T10:00:00Z',
          }),
        );
        userSocket.frames.add(
          _userEvent('r1', {
            'id': 'h1',
            'sender_user_id': 'u2',
            'content': 'Eski',
            'created_at': '2026-11-21T09:00:00Z',
          }),
        );
        async.elapse(const Duration(milliseconds: 10));
        repo.history = [
          SecureMessage.fromJson({
            'id': 'h1',
            'sender_user_id': 'u2',
            'content': 'Eski',
            'created_at': '2026-11-21T09:00:00Z',
          }),
        ];
        gate.complete();
        async.elapse(const Duration(milliseconds: 10));
        expect(messages(c).map((e) => e.key), ['h1', 'm4']);
      });
    });

    test('my own message from the user socket settles the pending bubble (no duplicate, no REST)', () {
      fakeAsync((async) {
        final c = open(async, socketOpen: false);
        ws.setOpen(true);
        async.elapse(const Duration(milliseconds: 10));
        ctrl(c).sendText('Rahmat');
        // Xona socketi "ochiq", nusxa esa faqat user socketdan keldi.
        userSocket.frames.add(
          _userEvent('r1', {
            'id': 's5',
            'sender_user_id': 'me',
            'content': 'Rahmat',
            'created_at': '2026-11-21T10:00:00Z',
          }),
        );
        async.elapse(ChatRoomController.userCopyGrace + const Duration(milliseconds: 50));
        expect(messages(c).single.key, 's5');
        expect(messages(c).single.isPending, isFalse);
        async.elapse(ChatRoomController.echoTimeout);
        expect(repo.restAttempts, isEmpty);
        expect(messages(c), hasLength(1));
      });
    });
  });

  testWidgets('the screen: no echo in 12 s and REST down — "Yuborilmadi · Qayta yuborish"; retry sends it', (
    tester,
  ) async {
    repo.roomList = [
      SecureRoom.fromJson({'id': 'r1', 'status': 'active'}),
    ];
    await tester.pumpWidget(appHarness(const ChatRoomScreen(roomId: 'r1'), overrides: overrides()));
    await tester.pumpAndSettle();
    ws.setOpen(true);
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Ertaga uchrashamizmi?');
    await tester.pump();
    await tester.tap(find.byTooltip('Yuborish'));
    await tester.pump();
    expect(find.byIcon(AppIcons.schedule), findsOneWidget);

    repo.restError = ApiError.network();
    await tester.pump(ChatRoomController.echoTimeout);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Yuborilmadi'), findsOneWidget);
    expect(find.text('Qayta yuborish'), findsOneWidget);
    expect(repo.restAttempts, ['Ertaga uchrashamizmi?']);

    // Socket endi yopiq — qayta yuborish REST orqali.
    repo.restError = null;
    ws.setOpen(false);
    await tester.pump();
    await tester.tap(find.text('Qayta yuborish'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Yuborilmadi'), findsNothing);
    expect(find.text('Ertaga uchrashamizmi?'), findsOneWidget);
    expect(find.byIcon(AppIcons.checks), findsOneWidget);
    expect(repo.restAttempts, ['Ertaga uchrashamizmi?', 'Ertaga uchrashamizmi?']);
  });
}
