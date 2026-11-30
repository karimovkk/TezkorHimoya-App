// Xona sozlamalari (web `SecureChat.applyTtl` / `removeChat`):
// - `PATCH /secure-chats/{id}/settings {auto_delete_hours}` va
//   `DELETE /secure-chats/{id}` — 403 sessiyaga hodisa yubormaydi;
// - muddat darhol ko'rinadi, xatoda qaytadi, 403 — band yashiriladi;
// - joriy qiymat xona javobidan (`auto_delete_hours`, `settings` ichida ham),
//   ro'yxat qatorida bo'lmasa — bir marta tafsilotdan;
// - o'chirish: saqlandi / xato / 403; ro'yxatdan olib tashlash.
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_api.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_room_settings.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_rooms_controller.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_rooms_reducer.dart';

import 'chat_fakes.dart';

/// PATCH/DELETE ni ushlaydigan API.
class _CaptureApi extends ApiClient {
  _CaptureApi() : super(tokens: SecureStore());

  final sent = <({String method, String path, Object? body, bool silent})>[];
  Object? error;

  @override
  Future<dynamic> patch(String path, {Object? body, Map<String, dynamic>? query}) async {
    sent.add((method: 'PATCH', path: path, body: body, silent: ApiClient.forbiddenSilenced));
    if (error != null) throw error!;
    return null;
  }

  @override
  Future<dynamic> delete(String path, {Object? body, Map<String, dynamic>? query}) async {
    sent.add((method: 'DELETE', path: path, body: body, silent: ApiClient.forbiddenSilenced));
    if (error != null) throw error!;
    return null;
  }
}

class SettingsRepo extends FakeChatRepository {
  final ttl = <int>[];
  int deletes = 0;
  int detailReads = 0;
  Object? ttlError;
  Object? deleteError;
  SecureRoom? detail;

  @override
  Future<void> setAutoDelete(String roomId, int hours) async {
    ttl.add(hours);
    final e = ttlError;
    if (e != null) throw e;
  }

  @override
  Future<void> deleteRoom(String roomId) async {
    deletes++;
    final e = deleteError;
    if (e != null) throw e;
  }

  @override
  Future<SecureRoom?> room(String roomId) async {
    detailReads++;
    return detail;
  }
}

void main() {
  test('API: PATCH settings and DELETE room — paths, body, 403 kept quiet', () async {
    final api = _CaptureApi();
    final repo = ChatRepository(ChatApi(api));
    await repo.setAutoDelete('r 1', 168);
    await repo.deleteRoom('r 1');
    expect(api.sent[0].method, 'PATCH');
    expect(api.sent[0].path, '/secure-chats/r%201/settings');
    expect(api.sent[0].body, {'auto_delete_hours': 168});
    expect(api.sent[0].silent, isTrue, reason: '403 does not reload the session');
    expect(api.sent[1].method, 'DELETE');
    expect(api.sent[1].path, '/secure-chats/r%201');
    expect(api.sent[1].silent, isTrue);
  });

  test('room json: auto_delete_hours, settings.auto_delete_hours, junk → null; merge keeps it', () {
    expect(SecureRoom.fromJson({'id': 'a', 'auto_delete_hours': 24}).autoDeleteHours, 24);
    expect(SecureRoom.fromJson({'id': 'a', 'auto_delete_hours': '720'}).autoDeleteHours, 720);
    expect(
      SecureRoom.fromJson({
        'id': 'a',
        'settings': {'auto_delete_hours': 168},
      }).autoDeleteHours,
      168,
    );
    expect(SecureRoom.fromJson({'id': 'a', 'auto_delete_hours': 0}).autoDeleteHours, 0);
    expect(SecureRoom.fromJson({'id': 'a'}).autoDeleteHours, isNull);
    expect(SecureRoom.fromJson({'id': 'a', 'auto_delete_hours': -5}).autoDeleteHours, isNull);
    expect(SecureRoom.fromJson({'id': 'a', 'auto_delete_hours': 'x'}).autoDeleteHours, isNull);
    final r = SecureRoom.fromJson({'id': 'a', 'auto_delete_hours': 24});
    expect(r.merge({'id': 'a', 'unread_count': 2}).autoDeleteHours, 24);
    expect(r.merge({'id': 'a', 'auto_delete_hours': 720}).autoDeleteHours, 720);
    expect(r.copyWith(unreadCount: 1).autoDeleteHours, 24);
  });

  test('reducer: drop a room, set its auto-delete (same list when nothing changes)', () {
    final rooms = [
      SecureRoom.fromJson({'id': 'a'}),
      SecureRoom.fromJson({'id': 'b', 'auto_delete_hours': 24}),
    ];
    expect(withoutRoom(rooms, 'a').map((r) => r.id), ['b']);
    expect(identical(withoutRoom(rooms, 'zzz'), rooms), isTrue);
    expect(setRoomAutoDelete(rooms, 'a', 168).first.autoDeleteHours, 168);
    expect(identical(setRoomAutoDelete(rooms, 'b', 24), rooms), isTrue);
  });

  group('controller', () {
    late SettingsRepo repo;
    setUp(() => repo = SettingsRepo());

    List<Override> overrides() => [
      sessionProvider.overrideWith(() => FakeSession(signedIn())),
      badgesProvider.overrideWith(FakeBadges.new),
      userSocketProvider.overrideWithValue(FakeUserSocket(offlineApi())),
      chatRepositoryProvider.overrideWithValue(repo),
      chatSocketFactoryProvider.overrideWithValue(FakeSocketFactory(FakeWs())),
    ];

    ProviderContainer open(FakeAsync async, {Map<String, dynamic> row = const {}}) {
      repo.roomList = [
        SecureRoom.fromJson({'id': 'r1', 'status': 'active', ...row}),
      ];
      final c = ProviderContainer(overrides: overrides(), retry: (_, _) => null);
      addTearDown(c.dispose);
      c.listen(chatRoomsProvider, (_, _) {});
      c.listen(chatRoomSettingsProvider('r1'), (_, _) {});
      async.elapse(const Duration(milliseconds: 10));
      return c;
    }

    ChatRoomSettings read(ProviderContainer c) => c.read(chatRoomSettingsProvider('r1'));

    test('current value from the room row; unknown → "off" in the UI', () {
      fakeAsync((async) {
        final c = open(async, row: {'auto_delete_hours': 168});
        expect(read(c).autoDeleteHours, 168);
        final d = open(async);
        expect(read(d).autoDeleteHours, isNull);
        expect(read(d).hours, 0);
      });
    });

    test('missing in the row: the detail is read once when the menu opens', () {
      fakeAsync((async) {
        repo.detail = SecureRoom.fromJson({'id': 'r1', 'auto_delete_hours': 720});
        final c = open(async);
        final ctrl = c.read(chatRoomSettingsProvider('r1').notifier);
        ctrl.loadCurrent();
        async.flushMicrotasks();
        expect(read(c).autoDeleteHours, 720);
        ctrl.loadCurrent();
        async.flushMicrotasks();
        expect(repo.detailReads, 1);
      });
    });

    test('optimistic: shown at once, saved, the list row follows', () {
      fakeAsync((async) {
        final c = open(async);
        late ChatSettingResult r;
        c.read(chatRoomSettingsProvider('r1').notifier).setAutoDelete(24).then((v) => r = v);
        expect(read(c).autoDeleteHours, 24, reason: 'before the answer');
        async.flushMicrotasks();
        expect(r, ChatSettingResult.saved);
        expect(repo.ttl, [24]);
        expect(c.read(chatRoomsProvider).value!.single.autoDeleteHours, 24);
      });
    });

    test('error: the old value comes back; 403: the item is hidden for good', () {
      fakeAsync((async) {
        final c = open(async, row: {'auto_delete_hours': 24});
        final ctrl = c.read(chatRoomSettingsProvider('r1').notifier);
        repo.ttlError = ApiError(500);
        late ChatSettingResult r;
        ctrl.setAutoDelete(720).then((v) => r = v);
        async.flushMicrotasks();
        expect(r, ChatSettingResult.failed);
        expect(read(c).autoDeleteHours, 24);
        expect(read(c).ttlRefused, isFalse);

        repo.ttlError = ApiError(403);
        ctrl.setAutoDelete(0).then((v) => r = v);
        async.flushMicrotasks();
        expect(r, ChatSettingResult.refused);
        expect(read(c).autoDeleteHours, 24);
        expect(read(c).ttlRefused, isTrue);
        expect(read(c).menuHidden, isFalse, reason: 'delete is still offered');
      });
    });

    test('delete: saved / failed / 403 (hidden; both refused → no menu)', () {
      fakeAsync((async) {
        final c = open(async);
        final ctrl = c.read(chatRoomSettingsProvider('r1').notifier);
        late ChatSettingResult r;
        repo.deleteError = ApiError.network();
        ctrl.deleteRoom().then((v) => r = v);
        async.flushMicrotasks();
        expect(r, ChatSettingResult.failed);
        expect(read(c).deleteRefused, isFalse);
        repo.deleteError = ApiError(403);
        ctrl.deleteRoom().then((v) => r = v);
        async.flushMicrotasks();
        expect(r, ChatSettingResult.refused);
        expect(read(c).deleteRefused, isTrue);
        repo.ttlError = ApiError(403);
        ctrl.setAutoDelete(24);
        async.flushMicrotasks();
        expect(read(c).menuHidden, isTrue);
        repo.deleteError = null;
        ctrl.deleteRoom().then((v) => r = v);
        async.flushMicrotasks();
        expect(r, ChatSettingResult.saved);
        expect(repo.deletes, 3);
      });
    });

    test('dropRoom removes the chat from the shared list', () {
      fakeAsync((async) {
        final c = open(async);
        c.read(chatRoomsProvider.notifier).dropRoom('r1');
        expect(c.read(chatRoomsProvider).value, isEmpty);
      });
    });
  });
}
