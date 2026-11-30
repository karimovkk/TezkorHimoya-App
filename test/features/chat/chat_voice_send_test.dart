// Ovozli xabar yuborish (2026-11-23, web `VoiceBar` → `sendAttachment`):
// - so'rov tanasi: `POST /secure-chats/{room}/messages/upload` multipart —
//   `file` (`voice-<ts>.m4a`), `message_type: voice`, `reply_to_message_id`;
// - darhol "yuborilmoqda" pufakchasi (ovozli), server nusxasi bilan almashadi;
// - yuborilgach vaqtinchalik fayl o'chadi, ovoz keshga tushadi (qayta yuklanmaydi);
// - xatoda "Qayta yuborish" (fayl joyida) va "O'chirish" (fayl ham o'chadi);
// - iqtibos ham ketadi; yakunlangan chatga yuborilmaydi (fayl o'chadi).
import 'dart:io';

import 'package:dio/dio.dart';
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
import 'package:tezkor_himoya_app/core/voice_note/voice_note_file.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_player.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_api.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_entry.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_room_controller.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_rooms_controller.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_voice_clip.dart';

import 'chat_fakes.dart';

/// Multipart tanasini ushlaydigan API.
class _CaptureApi extends ApiClient {
  _CaptureApi() : super(tokens: SecureStore());

  final forms = <({String path, FormData form})>[];

  @override
  Future<dynamic> upload(
    String path,
    FormData Function() form, {
    String method = 'POST',
    Map<String, String>? fields,
    void Function(double fraction)? onProgress,
    Duration? receiveTimeout,
    CancelToken? cancelToken,
  }) async {
    forms.add((path: path, form: form()));
    return {
      'id': 'srv-v1',
      'sender_user_id': 'me',
      'message_type': 'voice',
      'created_at': '2026-11-23T10:00:00Z',
      'meta': {'file_name': 'voice-1.m4a', 'size': 3},
    };
  }
}

/// Yuklashni boshqariladigan soxta ombor.
class _VoiceRepo extends FakeChatRepository {
  final uploads = <({String fileName, String messageType, String replyToId})>[];
  Object? uploadError;

  @override
  Future<SecureMessage> upload(
    String roomId, {
    required String path,
    required String fileName,
    String messageType = 'file',
    String caption = '',
    String replyToId = '',
  }) async {
    uploads.add((fileName: fileName, messageType: messageType, replyToId: replyToId));
    final e = uploadError;
    if (e != null) throw e;
    return SecureMessage.fromJson({
      'id': 'srv-v${uploads.length}',
      'sender_user_id': 'me',
      'message_type': messageType,
      'created_at': '2026-11-23T10:00:00Z',
      'meta': {'file_name': fileName, 'size': 2048, if (replyToId.isNotEmpty) 'reply_to_message_id': replyToId},
    });
  }
}

void main() {
  late Directory root;
  late Directory dir;
  late _VoiceRepo repo;
  late FakeWs ws;

  setUp(() {
    root = Directory.systemTemp.createTempSync('chat_voice_send');
    dir = Directory('${root.path}/voice_notes')..createSync();
    repo = _VoiceRepo();
    ws = FakeWs();
  });
  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  VoiceNoteFile note([String name = 'voice-1732.m4a']) {
    final f = File('${dir.path}/$name')..writeAsBytesSync([1, 2, 3]);
    return VoiceNoteFile(
      path: f.path,
      name: name,
      size: 3,
      duration: const Duration(seconds: 7),
      levels: const [0.2, 0.8],
    );
  }

  List<Override> overrides() => [
    sessionProvider.overrideWith(() => FakeSession(signedIn())),
    badgesProvider.overrideWith(FakeBadges.new),
    userSocketProvider.overrideWithValue(FakeUserSocket(offlineApi())),
    chatRepositoryProvider.overrideWithValue(repo),
    chatSocketFactoryProvider.overrideWithValue(FakeSocketFactory(ws)),
  ];

  ProviderContainer open(FakeAsync async, {List<SecureMessage> history = const []}) {
    repo
      ..roomList = [
        SecureRoom.fromJson({'id': 'r1', 'status': 'active'}),
      ]
      ..history = history;
    final c = ProviderContainer(overrides: overrides(), retry: (_, _) => null);
    addTearDown(c.dispose);
    c.listen(chatRoomsProvider, (_, _) {});
    c.listen(chatRoomProvider('r1'), (_, _) {});
    async.elapse(const Duration(milliseconds: 10));
    return c;
  }

  List<MessageEntry> messages(ProviderContainer c) =>
      c.read(chatRoomProvider('r1')).value!.entries.whereType<MessageEntry>().toList();

  test('upload body: file voice-<ts>.m4a, message_type voice, reply id — and nothing else', () async {
    final api = _CaptureApi();
    final n = note();
    final m = await ChatRepository(ChatApi(api))
        .upload('r1', path: n.path, fileName: n.name, messageType: 'voice', replyToId: 'm-5');
    final sent = api.forms.single;
    expect(sent.path, '/secure-chats/r1/messages/upload');
    expect(Map.fromEntries(sent.form.fields), {'message_type': 'voice', 'reply_to_message_id': 'm-5'});
    expect(sent.form.files.single.key, 'file');
    expect(sent.form.files.single.value.filename, 'voice-1732.m4a');
    expect(m.messageType, 'voice');
  });

  test('send: an optimistic voice bubble, replaced by the server copy; the temp file goes, the voice stays cached', () {
    fakeAsync((async) {
      final c = open(async);
      final n = note();
      c.read(chatRoomProvider('r1').notifier).sendVoice(n);
      async.flushMicrotasks();
      final m = messages(c).single;
      expect(m.message.id, 'srv-v1');
      expect(m.message.messageType, 'voice');
      expect(m.isPending, isFalse);
      expect(repo.uploads.single, (fileName: 'voice-1732.m4a', messageType: 'voice', replyToId: ''));
      expect(File(n.path).existsSync(), isFalse, reason: 'deleted after the upload');
      final cached = c.read(voiceClipCacheProvider)[chatVoiceKey('r1', 'srv-v1')];
      expect(cached?.bytes, [1, 2, 3]);
      expect(cached?.duration, const Duration(seconds: 7));
    });
  });

  test('reply: the quoted message id goes with the voice note', () {
    fakeAsync((async) {
      final quoted = SecureMessage.fromJson({
        'id': 'h1',
        'sender_user_id': 'u2',
        'content': 'Pasport nusxasini yuboring',
        'created_at': '2026-11-23T09:00:00Z',
      });
      final c = open(async, history: [quoted]);
      c.read(chatRoomProvider('r1').notifier).sendVoice(note(), replyTo: quoted);
      async.flushMicrotasks();
      expect(repo.uploads.single.replyToId, 'h1');
      expect(messages(c).last.message.replyToId, 'h1');
    });
  });

  test('failure: "Yuborilmadi" keeps the file for "Qayta yuborish"; "O\'chirish" deletes it', () {
    fakeAsync((async) {
      repo.uploadError = ApiError.network();
      final c = open(async);
      final n = note();
      final ctrl = c.read(chatRoomProvider('r1').notifier);
      ctrl.sendVoice(n);
      async.flushMicrotasks();
      final failed = messages(c).single;
      expect(failed.isFailed, isTrue);
      expect(failed.message.messageType, 'voice');
      expect(failed.localFile?.duration, const Duration(seconds: 7));
      expect(File(n.path).existsSync(), isTrue);

      repo.uploadError = null;
      ctrl.retry(failed.key);
      async.flushMicrotasks();
      expect(repo.uploads, hasLength(2));
      expect(repo.uploads.last.messageType, 'voice');
      expect(messages(c).single.isPending, isFalse);
      expect(File(n.path).existsSync(), isFalse);

      // Yana xato → "O'chirish".
      repo.uploadError = ApiError(500);
      final again = note('voice-2.m4a');
      ctrl.sendVoice(again);
      async.flushMicrotasks();
      final key = messages(c).firstWhere((m) => m.isFailed).key;
      ctrl.discard(key);
      async.flushMicrotasks();
      expect(messages(c).where((m) => m.key == key), isEmpty);
      expect(File(again.path).existsSync(), isFalse);
    });
  });

  test('a finished chat sends nothing and drops the recording', () {
    fakeAsync((async) {
      final c = open(async);
      ws.frames.add({'event': 'error', 'status_code': 409});
      async.flushMicrotasks();
      final n = note();
      late ChatSendResult r;
      c.read(chatRoomProvider('r1').notifier).sendVoice(n).then((v) => r = v);
      async.flushMicrotasks();
      expect(r, ChatSendResult.closed);
      expect(repo.uploads, isEmpty);
      expect(File(n.path).existsSync(), isFalse);
    });
  });

  test('ensureMessage: present → no request; missing → history re-read once; still missing → false', () {
    fakeAsync((async) {
      final h = SecureMessage.fromJson({
        'id': 'h1',
        'sender_user_id': 'u2',
        'content': 'a',
        'created_at': '2026-11-23T09:00:00Z',
      });
      final c = open(async, history: [h]);
      final ctrl = c.read(chatRoomProvider('r1').notifier);
      late bool found;
      ctrl.ensureMessage('h1').then((v) => found = v);
      async.flushMicrotasks();
      expect(found, isTrue);
      repo.history = [
        h,
        SecureMessage.fromJson({
          'id': 'h0',
          'sender_user_id': 'u2',
          'content': 'old',
          'created_at': '2026-11-23T08:00:00Z',
        }),
      ];
      ctrl.ensureMessage('h0').then((v) => found = v);
      async.flushMicrotasks();
      expect(found, isTrue);
      expect(messages(c).first.message.id, 'h0');
      ctrl.ensureMessage('gone').then((v) => found = v);
      async.flushMicrotasks();
      expect(found, isFalse);
    });
  });
}
