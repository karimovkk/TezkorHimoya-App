// Chatdagi qo'ng'iroq (F2-chat-calls, 2026-11-21): "Rad etish" backendga,
// kiruvchi karta hodisalar va 60 s bilan yopiladi, `POST .../calls` nomi —
// "Audio qo'ng'iroq" (ism emas), osilib qolgan o'z qo'ng'irog'imga
// yopishilmaydi, backend yozgan havola — "Video qo'ng'iroq boshlandi" qatori,
// javobsiz qo'ng'iroq — "Javobsiz qo'ng'iroq · 14:05 · Qayta qo'ng'iroq".
//
// Tarmoq yo'q: repozitoriy va ApiClient soxta. Ko'rinish (ixtiyoriy):
//   flutter test test/features/chat/chat_calls_test.dart --dart-define=CHAT_CALLS_PREVIEWS=true
//   → build/previews/chat_calls_*.png
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_starter.dart' show callRefusalsProvider;
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/calls/chat_quick_reply.dart';
import 'package:tezkor_himoya_app/core/calls/missed_calls.dart';
import 'package:tezkor_himoya_app/core/calls/ringing_call.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_api.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/chat_call.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_call_events.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_entry.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_room_controller.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_rooms_controller.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chat_room_screen.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_call_banner.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_call_line.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_labels.dart';

import '../../../test_preview/preview_harness.dart' show captureCurrent, loadPreviewFonts, previewLocale, savePreview;
import '../../helpers/app_harness.dart';
import 'chat_fakes.dart';

const _previews = bool.fromEnvironment('CHAT_CALLS_PREVIEWS');

/// Soxta repozitoriy: qo'ng'iroq yaratish, qo'shilish, rad etish va tugatish
/// yoziladi (HTTP yo'q).
class _CallsRepo extends FakeChatRepository {
  final declined = <(String, String, String)>[];
  final ended = <String>[];
  final started = <({bool video, String title})>[];

  /// Har yangi qo'ng'iroqda kim taklif qilindi (`participant_user_ids`).
  final invited = <List<String>>[];
  final joined = <({String callId, bool isCaller, String title})>[];
  ApiError? endError;

  /// `GET /secure-chats/{id}` javobi (xona umumiy ro'yxatda bo'lmasa).
  SecureRoom? roomRow;
  int roomReads = 0;

  /// Taklif ro'yxati bilan kelgan `POST .../calls` shu xato bilan tugaydi.
  ApiError? inviteError;

  /// Taklif ro'yxatiga qarab rad etish (null — o'tadi; 2026-11-21 tashqi
  /// advokat qoidasi uchun).
  ApiError? Function(List<String> invite)? refuse;

  /// Rad etilgan so'rov baribir qo'ng'iroq yaratgan (xonada paydo bo'ladi).
  ChatCall? createdBeforeRefusal;

  @override
  Future<SecureRoom?> room(String roomId) async {
    roomReads++;
    return roomRow;
  }

  @override
  Future<ChatCall> startCall(
    String roomId, {
    required bool video,
    required String title,
    List<String> invite = const [],
  }) async {
    started.add((video: video, title: title));
    invited.add(invite);
    final refused = inviteError;
    if (refused != null && invite.isNotEmpty) throw refused;
    final byList = refuse?.call(invite);
    if (byList != null) {
      final made = createdBeforeRefusal;
      if (made != null) callList = [...callList, made];
      throw byList;
    }
    return ChatCall.fromJson({
      'id': 'new-1',
      'room_id': roomId,
      'caller_user_id': 'me',
      'call_type': video ? 'video' : 'audio',
      'status': 'ringing',
      'livekit_url': 'wss://lk.test',
      'livekit_room': 'lk-room',
      'livekit_token': 'tok',
    });
  }

  @override
  Future<CallSession> joinSession(String roomId, ChatCall call, {required String title, bool isCaller = false}) async {
    joined.add((callId: call.id, isCaller: isCaller, title: title));
    return CallSession(
      sessionId: call.id,
      url: 'wss://lk.test',
      token: 'tok',
      room: 'lk-room',
      callType: call.isVideo ? 'video' : 'audio',
      title: title,
      roomId: roomId,
      isCaller: isCaller,
    );
  }

  @override
  Future<void> declineCall(String roomId, String callId, String me) async => declined.add((roomId, callId, me));

  @override
  Future<void> endCall(String roomId, String callId) async {
    ended.add(callId);
    final e = endError;
    if (e != null) throw e;
  }
}

/// Tarmoqsiz ApiClient: so'rov shakli yoziladi (403 "jim"ligi bilan).
class _RecordingApi extends ApiClient {
  _RecordingApi() : super(tokens: SecureStore());

  final sent = <({String method, String path, Object? body, bool silent})>[];

  @override
  Future<dynamic> send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
    Map<String, String>? headers,
    bool authorized = true,
    CancelToken? cancelToken,
  }) async {
    sent.add((method: method, path: path, body: body, silent: ApiClient.forbiddenSilenced));
    return <String, dynamic>{};
  }
}

/// Ulanishi bilan ochiladigan xona socketi (ko'rinish uchun: ro'yxat o'qiladi).
class _OpenWs extends FakeWs {
  @override
  Future<void> connect() async => setOpen(true);
}

String _iso(DateTime d) => d.toUtc().toIso8601String();

/// Xonadagi qo'ng'iroq qatori (`GET .../calls`).
ChatCall _call({
  String id = 'c1',
  String caller = 'u2',
  String type = 'audio',
  String status = 'ended',
  DateTime? started,
  DateTime? ended,
  List<Map<String, dynamic>>? participants,
}) => ChatCall.fromJson({
  'id': id,
  'room_id': 'r1',
  'caller_user_id': caller,
  'call_type': type,
  'status': status,
  'started_at': ?started == null ? null : _iso(started),
  'ended_at': ?ended == null ? null : _iso(ended),
  'participants': ?participants,
});

SecureRoom _room() => SecureRoom.fromJson({
  'id': 'r1',
  'status': 'active',
  'participants': [
    {'user_id': 'me', 'name': 'Men', 'role': 'client'},
    {'user_id': 'u2', 'name': 'Dilnoza Rahimova', 'role': 'advokat'},
  ],
});

Map<String, dynamic> _created({String id = 'c1', String caller = 'u2', String type = 'audio'}) => {
  'event': 'call.created',
  'call_id': id,
  'caller_user_id': caller,
  'call': {'id': id, 'status': 'ringing', 'call_type': type},
};

void main() {
  late _CallsRepo repo;
  late FakeWs ws;

  List<Override> overrides({List<String> permissions = const [], String role = 'client'}) => [
    sessionProvider.overrideWith(() => FakeSession(signedIn(role: role, permissions: permissions))),
    badgesProvider.overrideWith(FakeBadges.new),
    userSocketProvider.overrideWithValue(FakeUserSocket(offlineApi())),
    chatRepositoryProvider.overrideWithValue(repo),
    chatSocketFactoryProvider.overrideWithValue(FakeSocketFactory(ws)),
  ];

  setUp(() {
    repo = _CallsRepo()..roomList = [_room()];
    ws = FakeWs();
  });

  group('ChatCall', () {
    test('roster, own stale call, fresh incoming and talk time', () {
      final now = DateTime.utc(2026, 11, 21, 14, 10);
      final own = _call(
        id: 'old',
        caller: 'me',
        status: 'active',
        started: now.subtract(const Duration(minutes: 5)),
        participants: [
          {'user_id': 'me', 'status': 'host', 'role': 'host'},
        ],
      );
      expect(own.rosterKnown, isTrue);
      expect(own.isStaleOwnFor('me', now), isTrue);
      expect(own.isStaleOwnFor('u2', now), isFalse, reason: 'faqat o‘zim boshlagan qo‘ng‘iroq');
      // Ichida boshqa odam bor — osilgan emas.
      final busy = _call(
        id: 'old',
        caller: 'me',
        status: 'active',
        started: now.subtract(const Duration(minutes: 5)),
        participants: [
          {'user_id': 'me', 'status': 'host'},
          {
            'user': {'id': 'u2'},
            'status': 'JOINED',
          },
        ],
      );
      expect(busy.members.last, (userId: 'u2', status: 'joined'));
      expect(busy.isStaleOwnFor('me', now), isFalse);
      // Hali yangi (2 daqiqadan kam) — osilgan emas.
      expect(
        _call(
          caller: 'me',
          status: 'ringing',
          started: now.subtract(const Duration(seconds: 50)),
        ).isStaleOwnFor('me', now),
        isFalse,
      );

      final ringing = _call(status: 'ringing', started: now.subtract(const Duration(seconds: 59)));
      expect(ringing.isFreshIncomingFor('me', now), isTrue);
      expect(
        _call(status: 'ringing', started: now.subtract(const Duration(seconds: 61))).isFreshIncomingFor('me', now),
        isFalse,
        reason: '60 s — jiringlash muddati',
      );
      final declinedByMe = _call(
        status: 'ringing',
        started: now,
        participants: [
          {'user_id': 'u2', 'status': 'host'},
          {'user_id': 'me', 'status': 'declined'},
        ],
      );
      expect(declinedByMe.isFreshIncomingFor('me', now), isFalse, reason: 'rad etilgan qo‘ng‘iroq qayta jiringlamaydi');

      final done = _call(started: now, ended: now.add(const Duration(minutes: 12)));
      expect(done.isOver, isTrue);
      expect(done.rosterKnown, isFalse, reason: 'ro‘yxatsiz — "kim qo‘shilmagan" noma‘lum');
      expect(done.talkDuration, const Duration(minutes: 12));
      expect(ChatCall.fromJson({'id': 'x', 'status': 'missed'}).isOver, isTrue);
      expect(ChatCall.fromJson({'id': 'x', 'duration_seconds': 75}).talkDuration, const Duration(seconds: 75));
    });
  });

  group('call events', () {
    test('my status: roster row, participant object, top-level status, event name', () {
      expect(
        chatCallSelfStatus('call.participant_updated', {
          'call': {
            'participants': [
              {'user_id': 'me', 'status': 'declined'},
            ],
          },
        }, 'me'),
        'declined',
      );
      expect(
        chatCallSelfStatus('call.participant_updated', {
          'participant': {'user_id': 'me', 'status': 'Declined'},
        }, 'me'),
        'declined',
      );
      expect(
        chatCallSelfStatus('call.participant_updated', {'participant_user_id': 'me', 'status': 'declined'}, 'me'),
        'declined',
      );
      expect(chatCallSelfStatus('call.participant_joined', {'participant_user_id': 'me'}, 'me'), 'joined');
      // Qo'ng'iroq holati (active) — qatnashchi holati emas.
      expect(chatCallSelfStatus('call.updated', {'participant_user_id': 'me', 'status': 'active'}, 'me'), '');
      expect(chatCallSelfStatus('call.participant_joined', {'participant_user_id': 'u3'}, 'me'), '');
      expect(chatCallEventOver('call.updated', {'status': 'cancelled'}), isTrue);
      // Qatnashchi hodisasidagi tepa `status` — qatnashchiniki: qo'ng'iroq tugamaydi.
      expect(chatCallEventOver('call.participant_updated', {'participant_user_id': 'u3', 'status': 'missed'}), isFalse);
      expect(
        chatCallEventOver('call.participant_left', {
          'call': {'status': 'ended'},
        }),
        isTrue,
      );
      expect(
        chatCallEventOver('call.updated', {
          'call': {'status': 'active'},
        }),
        isFalse,
      );
      expect(
        chatCallEventId({
          'call': {'id': 'c9'},
        }),
        'c9',
      );
    });
  });

  group('ChatApi', () {
    test('decline is PATCH participants/{me} declined; stale end is POST /end; 403 silent', () async {
      final api = _RecordingApi();
      final chat = ChatApi(api);
      await chat.declineCall('r 1', 'c1', 'me');
      await chat.endCall('r1', 'c1');
      await chat.startCall('r1', callType: 'audio', title: 'Audio qo‘ng‘iroq');
      // Suhbatdosh taklif qilinadi — backend jiringlashni faqat unga yuboradi.
      await chat.startCall('r1', callType: 'video', title: 'Video qo‘ng‘iroq', participantUserIds: ['u2']);
      final [decline, end, start, invite] = api.sent;
      expect((invite.method, invite.path), ('POST', '/secure-chats/r1/calls'));
      expect(invite.body, {
        'call_type': 'video',
        'title': 'Video qo‘ng‘iroq',
        'participant_user_ids': ['u2'],
      });
      expect(
        (decline.method, decline.path, decline.silent),
        ('PATCH', '/secure-chats/r%201/calls/c1/participants/me', true),
      );
      expect(decline.body, {'status': 'declined'});
      expect((end.method, end.path, end.silent), ('POST', '/secure-chats/r1/calls/c1/end', true));
      expect(end.body, isEmpty);
      expect((start.method, start.path, start.silent), ('POST', '/secure-chats/r1/calls', false));
      expect(start.body, {'call_type': 'audio', 'title': 'Audio qo‘ng‘iroq'});
    });
  });

  group('labels', () {
    test('call title goes to the backend in uz/ru/en; durations; call links', () {
      expect(chatCallTitle('uz', video: false), 'Audio qo‘ng‘iroq');
      expect(chatCallTitle('uz', video: true), 'Video qo‘ng‘iroq');
      expect(chatCallTitle('ru', video: true), 'Видеозвонок');
      expect(chatCallTitle('en', video: false), 'Audio call');
      expect(chatCallTitle('de', video: false), 'Audio qo‘ng‘iroq');

      final l = lookupAppLocalizations(const Locale('uz'));
      expect(chatCallDuration(l, const Duration(seconds: 45)), '45 soniya');
      expect(chatCallDuration(l, const Duration(minutes: 12, seconds: 10)), '12 daqiqa');
      expect(chatCallDuration(lookupAppLocalizations(const Locale('ru')), const Duration(minutes: 3)), '3 мин');

      expect(isCallLinkOnly('https://us05web.zoom.us/j/123456789?pwd=abc'), isTrue);
      expect(isCallLinkOnly('  /secure-chats/r1/calls/c1/join '), isTrue);
      expect(isCallLinkOnly('https://zoom.us/j/1 https://zoom.us/j/2'), isTrue);
      expect(isCallLinkOnly('Ertaga https://zoom.us/j/1 da'), isFalse);
      expect(isCallLinkOnly('Salom'), isFalse);
      expect(withCallLabel('Ertaga https://zoom.us/j/1 da', 'X'), 'Ertaga X da');
      final m = SecureMessage.fromJson({'id': 'm', 'sender_user_id': 'u2', 'content': 'Mana: https://zoom.us/j/1'});
      expect(chatMessageExcerpt(l, m), 'Mana: Video qo‘ng‘iroq boshlandi');
    });
  });

  group('ChatRoomController calls', () {
    ProviderContainer make() {
      final c = ProviderContainer(overrides: overrides(), retry: (_, _) => null);
      addTearDown(c.dispose);
      return c;
    }

    Future<ProviderContainer> openRoom() async {
      final c = make();
      c.listen(chatRoomsProvider, (_, _) {});
      await c.read(chatRoomsProvider.future);
      c.listen(chatRoomProvider('r1'), (_, _) {});
      await c.read(chatRoomProvider('r1').future);
      await settle();
      return c;
    }

    ChatCall? incoming(ProviderContainer c) => c.read(chatRoomProvider('r1')).value!.incomingCall;
    List<CallLineEntry> lines(ProviderContainer c) =>
        c.read(chatRoomProvider('r1')).value!.entries.whereType<CallLineEntry>().toList();

    test('Decline: the card closes, PATCH declined goes once, the list does not bring it back', () async {
      final c = await openRoom();
      ws.frames.add(_created());
      await settle();
      expect(incoming(c)!.id, 'c1');

      c.read(chatRoomProvider('r1').notifier).declineCall('c1');
      await settle();
      expect(incoming(c), isNull);
      expect(repo.declined, [('r1', 'c1', 'me')]);

      // Qayta ulanishdagi ro'yxat hali faol deydi — rad etilgan karta qaytmaydi.
      repo.callList = [_call(status: 'ringing', started: DateTime.now().toUtc())];
      ws.setOpen(true);
      await settle();
      expect(incoming(c), isNull);
      expect(repo.declined, hasLength(1));
    });

    final closing = <String, Map<String, dynamic>>{
      'I joined on another device': {'event': 'call.participant_joined', 'call_id': 'c1', 'participant_user_id': 'me'},
      'I declined on another device (roster)': {
        'event': 'call.participant_updated',
        'call_id': 'c1',
        'call': {
          'id': 'c1',
          'status': 'active',
          'participants': [
            {'user_id': 'u2', 'status': 'host'},
            {'user_id': 'me', 'status': 'declined'},
          ],
        },
      },
      'I declined (participant object)': {
        'event': 'call.participant_updated',
        'call_id': 'c1',
        'participant': {'user_id': 'me', 'status': 'declined'},
      },
      'call.updated says I joined': {
        'event': 'call.updated',
        'call': {
          'id': 'c1',
          'status': 'active',
          'participants': [
            {'user_id': 'me', 'status': 'joined'},
          ],
        },
      },
      'call.updated: cancelled': {'event': 'call.updated', 'call_id': 'c1', 'status': 'cancelled'},
      'call.ended': {'event': 'call.ended', 'call_id': 'c1'},
    };
    for (final MapEntry(key: name, value: frame) in closing.entries) {
      test('the incoming card closes: $name', () async {
        final c = await openRoom();
        ws.frames.add(_created());
        await settle();
        expect(incoming(c), isNotNull);
        ws.frames.add(frame);
        await settle();
        expect(incoming(c), isNull);
      });
    }

    test('my ring timing out (participant "missed") closes the card but does not end the call', () async {
      final c = await openRoom();
      ws.frames.add(_created());
      await settle();
      ws.frames.add({
        'event': 'call.participant_updated',
        'call_id': 'c1',
        'participant_user_id': 'u3',
        'status': 'missed',
      });
      await settle();
      expect(incoming(c), isNotNull, reason: 'boshqa qatnashchi');
      ws.frames.add({
        'event': 'call.participant_updated',
        'call_id': 'c1',
        'participant_user_id': 'me',
        'status': 'missed',
      });
      await settle();
      expect(incoming(c), isNull);
      expect(lines(c).single.kind, CallLineKind.started, reason: 'qo‘ng‘iroq hali davom etmoqda');
    });

    test('someone else joining a group call or a plain update keeps the card', () async {
      final c = await openRoom();
      ws.frames.add(_created());
      await settle();
      ws.frames.add({'event': 'call.participant_joined', 'call_id': 'c1', 'participant_user_id': 'u3'});
      ws.frames.add({
        'event': 'call.updated',
        'call': {'id': 'c1', 'status': 'active'},
      });
      await settle();
      expect(incoming(c)!.id, 'c1');
    });

    test('my own call.created (caller unknown) while I start a call never rings me', () async {
      final c = await openRoom();
      final ctrl = c.read(chatRoomProvider('r1').notifier);
      final pending = ctrl.startCall(video: false, title: 'Dilnoza', callTitle: 'Audio qo‘ng‘iroq');
      ws.frames.add({
        'event': 'call.created',
        'call_id': 'new-1',
        'call': {'id': 'new-1', 'status': 'ringing', 'call_type': 'audio'},
      });
      await pending;
      await settle();
      expect(incoming(c), isNull);
      expect(lines(c).single.outgoing, isTrue, reason: 'POST javobidan keyin chaqiruvchi — men');
    });

    test('a missed call: rang, I never joined, it ended → one "missed" card at the call start', () async {
      final c = await openRoom();
      ws.frames.add(_created());
      await settle();
      final startedAt = lines(c).single.at;
      ws.frames.add({'event': 'call.ended', 'call_id': 'c1'});
      await settle();
      final all = lines(c);
      expect(all.map((e) => e.kind), [CallLineKind.started, CallLineKind.ended]);
      final ended = all.last;
      expect(ended.callId, 'c1');
      expect(ended.missed, isTrue);
      expect(ended.outgoing, isFalse);
      expect(ended.video, isFalse);
      expect(ended.at, startedAt);
    });

    test('after call.ended the list decides: I answered → not missed, with the talk time', () async {
      final c = await openRoom();
      ws.frames.add(_created());
      await settle();
      final t0 = DateTime.now().toUtc().subtract(const Duration(minutes: 13));
      repo.callList = [
        _call(
          started: t0,
          ended: t0.add(const Duration(minutes: 12)),
          participants: [
            {'user_id': 'u2', 'status': 'left', 'role': 'host'},
            {'user_id': 'me', 'status': 'left'},
          ],
        ),
      ];
      ws.frames.add({'event': 'call.ended', 'call_id': 'c1'});
      await settle();
      final ended = lines(c).singleWhere((e) => e.kind == CallLineKind.ended);
      expect(ended.missed, isFalse);
      expect(ended.duration, const Duration(minutes: 12));
      expect(ended.at, t0);
    });

    test('history: missed while the app was closed; unknown roster stays neutral; outgoing without answer', () async {
      final t0 = DateTime.utc(2026, 11, 20, 9, 5);
      repo.callList = [
        _call(
          id: 'missed',
          started: t0,
          ended: t0.add(const Duration(minutes: 1)),
          participants: [
            {'user_id': 'u2', 'status': 'left', 'role': 'host'},
          ],
        ),
        _call(
          id: 'unknown',
          started: t0.add(const Duration(hours: 1)),
          ended: t0.add(const Duration(hours: 1, minutes: 3)),
        ),
        _call(
          id: 'mine',
          caller: 'me',
          type: 'video',
          started: t0.add(const Duration(hours: 2)),
          ended: t0.add(const Duration(hours: 2, minutes: 1)),
          participants: [
            {'user_id': 'me', 'status': 'left', 'role': 'host'},
          ],
        ),
        _call(
          id: 'answered',
          caller: 'me',
          started: t0.add(const Duration(hours: 3)),
          ended: t0.add(const Duration(hours: 3, minutes: 7)),
          participants: [
            {'user_id': 'me', 'status': 'left', 'role': 'host'},
            {'user_id': 'u2', 'status': 'left'},
          ],
        ),
      ];
      final c = await openRoom();
      ws.setOpen(true);
      await settle();
      final byId = {for (final e in lines(c)) e.callId: e};
      expect(byId.keys, containsAll(['missed', 'unknown', 'mine', 'answered']));
      expect(byId['missed']!.missed, isTrue);
      expect(byId['missed']!.at, t0);
      expect(byId['unknown']!.missed, isFalse);
      expect(byId['mine']!.outgoing, isTrue);
      expect(byId['mine']!.noAnswer, isTrue);
      expect(byId['mine']!.video, isTrue);
      expect(byId['answered']!.noAnswer, isFalse);
      expect(byId['answered']!.duration, const Duration(minutes: 7));
      expect(incoming(c), isNull);
      // Faqat qatorlar: ro'yxat bo'sh xona emas.
      expect(c.read(chatRoomProvider('r1')).value!.isEmpty, isFalse);
    });

    test('a ring this phone missed (missedCallsProvider) makes the card "missed" — even without a roster', () async {
      final t0 = DateTime.utc(2026, 11, 20, 9, 5);
      repo.callList = [
        // Ro'yxatsiz qator — o'zi "javobsiz" demaydi.
        _call(id: 'unknown', started: t0, ended: t0.add(const Duration(minutes: 1))),
      ];
      final c = await openRoom();
      ws.setOpen(true);
      await settle();
      expect(lines(c).singleWhere((e) => e.callId == 'unknown').missed, isFalse);

      // Shu qurilmada jiringlab, javobsiz qoldi (jiringlash dvigateli yozadi).
      final missed = c.read(missedCallsProvider.notifier)
        ..record(MissedCall(roomId: 'r1', callId: 'unknown', callType: 'audio', at: t0.toLocal(), callerUserId: 'u2'));
      await settle();
      expect(lines(c).singleWhere((e) => e.callId == 'unknown' && e.kind == CallLineKind.ended).missed, isTrue);

      // Tarixda yo'q qo'ng'iroq (ro'yxat o'qilmagan) — yozuvning o'zidan karta.
      missed.record(
        MissedCall(roomId: 'r1', callId: 'fresh', callType: 'video', at: DateTime.now(), callerUserId: 'u2'),
      );
      // Boshqa xonaniki — bu xonaga tegmaydi.
      missed.record(MissedCall(roomId: 'r9', callId: 'other', callType: 'audio', at: DateTime.now()));
      await settle();
      final fresh = lines(c).singleWhere((e) => e.callId == 'fresh');
      expect(fresh.missed, isTrue);
      expect(fresh.video, isTrue);
      expect(fresh.outgoing, isFalse);
      expect(lines(c).where((e) => e.callId == 'other'), isEmpty);
    });

    test('"Message" on the ring screen: the quick reply is sent here as a normal message, once', () async {
      final c = await openRoom();
      ws.setOpen(true);
      await settle();
      c.read(chatQuickReplyProvider.notifier).put('r1', "Keyinroq o'zim qo'ng'iroq qilaman.");
      await settle();
      expect(ws.sent.where((m) => m['content'] == "Keyinroq o'zim qo'ng'iroq qilaman."), hasLength(1));
      expect(c.read(chatQuickReplyProvider), isEmpty);
      // Boshqa xonaga yozilgan javob — bu xona yubormaydi.
      c.read(chatQuickReplyProvider.notifier).put('r9', 'boshqa');
      await settle();
      expect(ws.sent.where((m) => m['content'] == 'boshqa'), isEmpty);
      expect(c.read(chatQuickReplyProvider), {'r9': 'boshqa'});
    });

    test('a quick reply written before the room opened is sent once the history loads', () async {
      final c = make();
      c.read(chatQuickReplyProvider.notifier).put('r1', 'Hozir gaplasha olmayman.');
      c.listen(chatRoomsProvider, (_, _) {});
      await c.read(chatRoomsProvider.future);
      ws.open = true;
      c.listen(chatRoomProvider('r1'), (_, _) {});
      await c.read(chatRoomProvider('r1').future);
      await settle();
      expect(ws.sent.where((m) => m['content'] == 'Hozir gaplasha olmayman.'), hasLength(1));
      expect(c.read(chatQuickReplyProvider), isEmpty);
    });

    test('POST title is "Audio qo‘ng‘iroq", the call screen keeps the name', () async {
      final c = await openRoom();
      final session = await c
          .read(chatRoomProvider('r1').notifier)
          .startCall(video: false, title: 'Dilnoza Rahimova', callTitle: chatCallTitle('uz', video: false));
      expect(repo.started.single, (video: false, title: 'Audio qo‘ng‘iroq'));
      expect(session.title, 'Dilnoza Rahimova');
      expect(session.isCaller, isTrue);
      expect(session.sessionId, 'new-1');
      expect(repo.ended, isEmpty);
    });

    // 2026-11-21 (egasi: "call faqat chatni ichiga kirganda chiqyapti"): backend
    // jiringlashni (`call.incoming`, `/calls/invited`) faqat taklif
    // qilinganlarga yuboradi — suhbatdosh `participant_user_ids` da bo'lmasa,
    // unga qo'ng'iroq faqat shu chat ochiq turganda ko'rinardi.
    test('a new call invites the other side of the room (participant_user_ids), never me', () async {
      final c = await openRoom();
      await c.read(chatRoomProvider('r1').notifier).startCall(video: false, title: 'D', callTitle: 'Audio qo‘ng‘iroq');
      expect(repo.invited.single, ['u2']);
      expect(repo.roomReads, 0, reason: 'xona qatori umumiy ro‘yxatda bor');
    });

    test('invitees: participants, else client/seller of the row, else GET room, else past calls', () async {
      // Ishtirokchilarsiz xona qatori (ba'zi muhitlar) — mijoz va advokat ID si.
      repo.roomList = [
        SecureRoom.fromJson({'id': 'r1', 'client_user_id': 'me', 'seller_user_id': 'u-adv'}),
      ];
      var c = await openRoom();
      await c.read(chatRoomProvider('r1').notifier).startCall(video: true, title: 'D', callTitle: 'Video qo‘ng‘iroq');
      expect(repo.invited.last, ['u-adv']);

      // Xona ro'yxatda yo'q — `GET /secure-chats/{id}`.
      repo
        ..roomList = []
        ..roomRow = _room();
      c = await openRoom();
      await c.read(chatRoomProvider('r1').notifier).startCall(video: false, title: 'D', callTitle: 'Audio qo‘ng‘iroq');
      expect(repo.invited.last, ['u2']);
      expect(repo.roomReads, 1);

      // Xona qatori ham yo'q — oldingi qo'ng'iroqlar qatnashchilari (o'zimsiz).
      repo
        ..roomRow = null
        ..callList = [
          _call(
            id: 'old',
            caller: 'u3',
            participants: [
              {'user_id': 'u3', 'status': 'host'},
              {'user_id': 'me', 'status': 'left'},
            ],
          ),
        ];
      c = await openRoom();
      await c.read(chatRoomProvider('r1').notifier).startCall(video: false, title: 'D', callTitle: 'Audio qo‘ng‘iroq');
      expect(repo.invited.last, ['u3']);
    });

    test('a backend that refuses the invite list (400/422) still gets the call — without it', () async {
      final c = await openRoom();
      repo.inviteError = ApiError(422, message: 'Unprocessable');
      final session = await c
          .read(chatRoomProvider('r1').notifier)
          .startCall(video: false, title: 'D', callTitle: 'Audio qo‘ng‘iroq');
      expect(repo.invited, [
        ['u2'],
        <String>[],
      ]);
      expect(session.sessionId, 'new-1');

      // Boshqa xato (403 — qo'ng'iroq bu hisobga yopiq) — qayta urinilmaydi.
      repo
        ..invited.clear()
        ..inviteError = ApiError(403, message: 'Forbidden');
      await expectLater(
        c.read(chatRoomProvider('r1').notifier).startCall(video: false, title: 'D', callTitle: 'Audio qo‘ng‘iroq'),
        throwsA(isA<ApiError>()),
      );
      expect(repo.invited, [
        ['u2'],
      ]);
    });

    // 2026-11-21 (MOBILE §6): tashqi advokat qo'ng'iroqqa faqat buyurtma
    // mijozini taklif qiladi; `403 external_seller_invite_forbidden` — bir
    // marta faqat mijoz bilan (xona "qo'ng'iroq yopiq" deb belgilanmaydi).
    group('external lawyer (no meetings.manage)', () {
      SecureRoom orderRoom({String? orderId = 'o1'}) => SecureRoom.fromJson({
        'id': 'r1',
        'status': 'active',
        'order_id': ?orderId,
        'client_user_id': 'c1',
        'participants': [
          {'user_id': 'me', 'name': 'Men', 'role': 'advokat'},
          {'user_id': 'c1', 'name': 'Aziz Karimov', 'role': 'client'},
          {'user_id': 'op1', 'name': 'Operator', 'role': 'call_center'},
        ],
      });

      Future<ProviderContainer> openAs({required String role, List<String> permissions = const []}) async {
        final c = ProviderContainer(
          overrides: overrides(role: role, permissions: permissions),
          retry: (_, _) => null,
        );
        addTearDown(c.dispose);
        c.listen(chatRoomsProvider, (_, _) {});
        await c.read(chatRoomsProvider.future);
        c.listen(chatRoomProvider('r1'), (_, _) {});
        await c.read(chatRoomProvider('r1').future);
        await settle();
        return c;
      }

      ApiError forbidden() => ApiError.fromResponse(403, {
        'detail': {'code': 'external_seller_invite_forbidden', 'message': 'Faqat buyurtma mijozi'},
      });

      test('invites only the order client — never staff or other people in the room', () async {
        repo.roomList = [orderRoom()];
        final c = await openAs(role: 'advokat');
        await c.read(chatRoomProvider('r1').notifier).startCall(video: true, title: 'A', callTitle: 'Video qo‘ng‘iroq');
        expect(repo.invited.single, ['c1']);
      });

      test('the client is unknown (no order in the room): no invite list at all', () async {
        repo.roomList = [orderRoom(orderId: null)];
        final c = await openAs(role: 'yurist');
        await c
            .read(chatRoomProvider('r1').notifier)
            .startCall(video: false, title: 'A', callTitle: 'Audio qo‘ng‘iroq');
        expect(repo.invited.single, isEmpty);
      });

      test('invite_forbidden for the whole list → one retry with the client only; the room is not refused', () async {
        repo
          ..roomList = [orderRoom()]
          ..refuse = (invite) => invite.length > 1 ? forbidden() : null;
        final c = await openAs(role: 'advokat', permissions: const ['meetings.manage']);
        final session = await c
            .read(chatRoomProvider('r1').notifier)
            .startCall(video: false, title: 'A', callTitle: 'Audio qo‘ng‘iroq');
        expect(repo.invited, [
          ['c1', 'op1'],
          ['c1'],
        ]);
        expect(session.sessionId, 'new-1');
        expect(c.read(callRefusalsProvider), isEmpty);
      });

      test('the refused request already created my call → it is joined, no second call rings', () async {
        repo
          ..roomList = [orderRoom()]
          ..refuse = ((invite) => invite.length > 1 ? forbidden() : null)
          ..createdBeforeRefusal = _call(
            id: 'made-1',
            caller: 'me',
            status: 'ringing',
            started: DateTime.now().toUtc(),
          );
        final c = await openAs(role: 'advokat', permissions: const ['meetings.manage']);
        await c
            .read(chatRoomProvider('r1').notifier)
            .startCall(video: false, title: 'A', callTitle: 'Audio qo‘ng‘iroq');
        expect(repo.invited, [
          ['c1', 'op1'],
        ]);
        expect(repo.joined.single, (callId: 'made-1', isCaller: true, title: 'A'));
      });

      test('invite_forbidden with the client alone is final: thrown once, no loop', () async {
        repo
          ..roomList = [orderRoom()]
          ..refuse = (_) => forbidden();
        final c = await openAs(role: 'advokat');
        await expectLater(
          c.read(chatRoomProvider('r1').notifier).startCall(video: false, title: 'A', callTitle: 'Audio qo‘ng‘iroq'),
          throwsA(isA<ApiError>()),
        );
        expect(repo.invited, [
          ['c1'],
        ]);
        expect(ChatRoomController.isInviteForbidden(forbidden()), isTrue);
        expect(
          ChatRoomController.isInviteForbidden(ApiError(403, data: const {'code': 'external_seller_invite_forbidden'})),
          isTrue,
        );
        expect(
          ChatRoomController.isInviteForbidden(ApiError(403, code: 'external_seller_call_requires_paid_order')),
          isFalse,
        );
        expect(ChatRoomController.isInviteForbidden(ApiError(422, code: 'external_seller_invite_forbidden')), isFalse);
      });
    });

    test('my own stale call (over 2 min, nobody else inside) is ended first, then a new one rings', () async {
      final c = await openRoom();
      final now = DateTime.now().toUtc();
      repo.callList = [
        _call(
          id: 'old',
          caller: 'me',
          status: 'active',
          started: now.subtract(const Duration(minutes: 5)),
          participants: [
            {'user_id': 'me', 'status': 'joined', 'role': 'host'},
          ],
        ),
      ];
      final session = await c
          .read(chatRoomProvider('r1').notifier)
          .startCall(video: true, title: 'Dilnoza', callTitle: chatCallTitle('uz', video: true));
      expect(repo.ended, ['old']);
      expect(repo.joined, isEmpty);
      expect(repo.started.single, (video: true, title: 'Video qo‘ng‘iroq'));
      expect(session.sessionId, 'new-1');

      // 409 (allaqachon tugagan) — yangisi baribir so'raladi.
      repo
        ..started.clear()
        ..ended.clear()
        ..endError = ApiError(409, message: 'Conflict');
      await c.read(chatRoomProvider('r1').notifier).startCall(video: false, title: 'D', callTitle: 'Audio qo‘ng‘iroq');
      expect(repo.ended, ['old']);
      expect(repo.started, hasLength(1));

      // Internet yo'q — yangi qo'ng'iroq yaratilmaydi, xato yuqoriga.
      repo
        ..started.clear()
        ..endError = ApiError(0, message: 'network');
      await expectLater(
        c.read(chatRoomProvider('r1').notifier).startCall(video: false, title: 'D', callTitle: 'Audio qo‘ng‘iroq'),
        throwsA(isA<ApiError>()),
      );
      expect(repo.started, isEmpty);
    });

    final joins = <String, (ChatCall, bool)>{
      'my fresh call (still ringing them)': (
        _call(id: 'live', caller: 'me', status: 'ringing', started: DateTime.now().toUtc()),
        true,
      ),
      'my old call with someone inside': (
        _call(
          id: 'live',
          caller: 'me',
          status: 'active',
          started: DateTime.now().toUtc().subtract(const Duration(minutes: 9)),
          participants: [
            {'user_id': 'me', 'status': 'joined', 'role': 'host'},
            {'user_id': 'u2', 'status': 'joined'},
          ],
        ),
        true,
      ),
      'someone else’s call': (
        _call(id: 'live', status: 'active', started: DateTime.now().toUtc().subtract(const Duration(minutes: 9))),
        false,
      ),
    };
    for (final MapEntry(key: name, value: (call, caller)) in joins.entries) {
      test('a live call is joined, not ended: $name', () async {
        final c = await openRoom();
        repo.callList = [call];
        await c
            .read(chatRoomProvider('r1').notifier)
            .startCall(video: false, title: 'D', callTitle: 'Audio qo‘ng‘iroq');
        expect(repo.ended, isEmpty);
        expect(repo.started, isEmpty);
        expect(repo.joined.single, (callId: 'live', isCaller: caller, title: 'D'));
      });
    }
  });

  group('ChatRoomScreen calls', () {
    Widget app({List<String> permissions = const [], Locale locale = const Locale('uz')}) => appHarness(
      const ChatRoomScreen(roomId: 'r1'),
      overrides: overrides(permissions: permissions),
      locale: locale,
    );

    ProviderContainer container(WidgetTester tester) =>
        ProviderScope.containerOf(tester.element(find.byType(ChatRoomScreen)));

    testWidgets('banner: caller name and kind; red Decline → PATCH; it also closes after 60 s', (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      ws.frames.add(_created());
      await tester.pumpAndSettle();
      expect(find.byType(ChatCallBanner), findsOneWidget);
      expect(find.descendant(of: find.byType(ChatCallBanner), matching: find.text('Dilnoza Rahimova')), findsOneWidget);
      expect(
        find.descendant(of: find.byType(ChatCallBanner), matching: find.textContaining('Audio qo‘ng‘iroq')),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Rad etish'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(repo.declined, [('r1', 'c1', 'me')]);
      expect(find.byType(ChatCallBanner), findsNothing);

      // Yangi qo'ng'iroq — 60 s javobsiz qolsa karta o'zi yopiladi.
      ws.frames.add(_created(id: 'c2', type: 'video'));
      await tester.pumpAndSettle();
      expect(find.byType(ChatCallBanner), findsOneWidget);
      await tester.pump(const Duration(seconds: 58));
      expect(find.byType(ChatCallBanner), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(ChatCallBanner), findsNothing);
      expect(repo.declined, hasLength(1), reason: 'muddat tugashi rad etish emas');
    });

    testWidgets('no chat banner while the app-wide ring (banner / full screen) shows the same call', (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      container(tester).read(ringingCallIdProvider.notifier).set('c1');
      ws.frames.add(_created());
      await tester.pumpAndSettle();
      expect(
        find.byType(ChatCallBanner),
        findsNothing,
        reason: 'one place to answer — declining here would not stop the ring',
      );
      container(tester).read(ringingCallIdProvider.notifier).set(null);
      await tester.pumpAndSettle();
      expect(find.byType(ChatCallBanner), findsOneWidget);
    });

    testWidgets('a call the app-wide ring already settled (declined on the banner) does not come back as a card', (
      tester,
    ) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final c = container(tester);
      c.read(ringingCallIdProvider.notifier).set('c1');
      ws.frames.add(_created());
      await tester.pumpAndSettle();
      expect(find.byType(ChatCallBanner), findsNothing);
      // Banner: "Rad etish" — jiringlash hal bo'ldi, keyin banner yopiladi.
      c.read(settledRingsProvider.notifier).add('c1');
      c.read(ringingCallIdProvider.notifier).set(null);
      await tester.pumpAndSettle();
      expect(find.byType(ChatCallBanner), findsNothing, reason: 'bitta qo‘ng‘iroqqa ikki marta javob so‘ralmaydi');
      expect(repo.declined, isEmpty, reason: 'rad etishni banner yubordi');

      // Boshqa (hal bo'lmagan) qo'ng'iroq — karta odatdagidek.
      ws.frames.add(_created(id: 'c2'));
      await tester.pumpAndSettle();
      expect(find.byType(ChatCallBanner), findsOneWidget);
    });

    testWidgets('starting a call while another one is on asks first ("the current call will end")', (tester) async {
      await tester.pumpWidget(app(permissions: const ['meetings.manage']));
      await tester.pumpAndSettle();
      final c = container(tester);
      const other = CallSession(
        sessionId: 'other-1',
        url: 'wss://lk.test',
        token: 't',
        room: 'lk-other',
        callType: 'audio',
        roomId: 'r9',
      );
      final pending = c.read(activeCallProvider.notifier).open(other);
      final l = AppLocalizations.of(tester.element(find.byType(ChatRoomScreen)));
      await tester.tap(find.byTooltip(l.chatAudioCall));
      await tester.pumpAndSettle();
      expect(find.text(l.chatCallEndCurrentTitle), findsOneWidget);
      expect(repo.started, isEmpty, reason: 'nothing rings until confirmed');

      await tester.tap(find.text(l.commonCancel));
      await tester.pumpAndSettle();
      expect(repo.started, isEmpty);
      expect(c.read(activeCallProvider)?.session.sessionId, 'other-1');

      await tester.tap(find.byTooltip(l.chatAudioCall));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.chatCallEndCurrentConfirm));
      await tester.pumpAndSettle();
      expect(repo.started, hasLength(1));
      expect(c.read(activeCallProvider)?.session.sessionId, 'new-1');
      await pending;
    });

    testWidgets('banner: green Accept joins and opens the call; no card for a call I am already in', (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      repo.callList = [_call(status: 'ringing', started: DateTime.now().toUtc())];
      ws.frames.add(_created());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Qabul qilish'));
      await tester.pumpAndSettle();
      expect(repo.joined.single, (callId: 'c1', isCaller: false, title: 'Dilnoza Rahimova'));
      expect(container(tester).read(activeCallProvider)!.session.sessionId, 'c1');
      expect(find.byType(ChatCallBanner), findsNothing);
    });

    testWidgets('a call link the backend posts is a "Video call started" line, never the raw link', (tester) async {
      final ago = DateTime.now().toUtc().subtract(const Duration(minutes: 3));
      // Daqiqa boshidan: ikkala qator bir xil "HH:mm" da.
      final at = DateTime.utc(ago.year, ago.month, ago.day, ago.hour, ago.minute);
      repo.history = [
        SecureMessage.fromJson({
          'id': 'z1',
          'sender_user_id': 'u2',
          'content': 'https://us05web.zoom.us/j/81234567890?pwd=AbCd',
          'created_at': _iso(at),
        }),
        SecureMessage.fromJson({
          'id': 'z2',
          'sender_user_id': 'u2',
          'message_type': 'system',
          'content': '/secure-chats/r1/calls/c7/join',
          'created_at': _iso(at.add(const Duration(seconds: 5))),
        }),
        SecureMessage.fromJson({
          'id': 'z3',
          'sender_user_id': 'u2',
          'message_type': 'system',
          'content': 'Uchrashuv havolasi: https://zoom.us/j/1',
          'created_at': _iso(at.add(const Duration(seconds: 10))),
        }),
      ];
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.textContaining('zoom'), findsNothing);
      expect(find.textContaining('/secure-chats'), findsNothing);
      expect(find.text('Video qo‘ng‘iroq boshlandi · ${formatTime(at)}'), findsNWidgets(2));
      expect(find.byType(ChatCallLine), findsNWidgets(2));
      expect(find.text('Uchrashuv havolasi: Video qo‘ng‘iroq boshlandi'), findsOneWidget);
    });

    testWidgets('missed call card: "Javobsiz qo‘ng‘iroq · 14:05" and "Qayta qo‘ng‘iroq" rings again', (tester) async {
      final t0 = DateTime.now().toUtc().subtract(const Duration(minutes: 30));
      repo.callList = [
        _call(
          started: t0,
          ended: t0.add(const Duration(minutes: 1)),
          participants: [
            {'user_id': 'u2', 'status': 'left', 'role': 'host'},
          ],
        ),
      ];
      await tester.pumpWidget(app(permissions: ['meetings.manage']));
      await tester.pumpAndSettle();
      ws.setOpen(true);
      await tester.pumpAndSettle();
      expect(find.text('Javobsiz qo‘ng‘iroq'), findsOneWidget);
      expect(find.text('Audio qo‘ng‘iroq · ${formatTime(t0)}'), findsOneWidget);
      final back = find.text('Qayta qo‘ng‘iroq');
      expect(back, findsOneWidget);
      expect(
        tester.getSize(find.ancestor(of: back, matching: find.byType(InkWell)).first).height,
        greaterThanOrEqualTo(48),
      );

      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(repo.started.single, (video: false, title: 'Audio qo‘ng‘iroq'));
      expect(container(tester).read(activeCallProvider)!.session.title, 'Dilnoza Rahimova');
    });

    testWidgets('without the right to start calls the missed card has no call-back button', (tester) async {
      final t0 = DateTime.now().toUtc().subtract(const Duration(minutes: 30));
      repo.callList = [
        _call(
          started: t0,
          ended: t0.add(const Duration(minutes: 1)),
          participants: [
            {'user_id': 'u2', 'status': 'left', 'role': 'host'},
          ],
        ),
      ];
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      ws.setOpen(true);
      await tester.pumpAndSettle();
      expect(find.text('Javobsiz qo‘ng‘iroq'), findsOneWidget);
      expect(find.text('Qayta qo‘ng‘iroq'), findsNothing);
    });

    testWidgets('a past call shows its talk time; the live row of a finished call is hidden', (tester) async {
      final t0 = DateTime.now().toUtc().subtract(const Duration(hours: 1));
      repo.callList = [
        _call(
          started: t0,
          ended: t0.add(const Duration(minutes: 12)),
          participants: [
            {'user_id': 'u2', 'status': 'left', 'role': 'host'},
            {'user_id': 'me', 'status': 'left'},
          ],
        ),
      ];
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      ws.setOpen(true);
      await tester.pumpAndSettle();
      expect(find.text('12 daqiqa · ${formatTime(t0)}'), findsOneWidget);
      expect(find.text('Javobsiz qo‘ng‘iroq'), findsNothing);

      // Jonli qo'ng'iroq: bitta karta, tugagach — o'sha joyda bitta karta.
      ws.frames.add(_created(id: 'c5', caller: 'me'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Qo‘ng‘iroq boshlandi'), findsOneWidget);
      ws.frames.add({'event': 'call.ended', 'call_id': 'c5'});
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.textContaining('Qo‘ng‘iroq boshlandi'), findsNothing);
      expect(find.textContaining('Javob berilmadi'), findsOneWidget);
      expect(find.byType(ChatCallLine), findsNWidgets(2));
    });

    testWidgets('uz_Cyrl interface still sends the backend title in Latin uz', (tester) async {
      await tester.pumpWidget(app(permissions: ['meetings.manage'], locale: previewLocale('uz_Cyrl')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(lookupAppLocalizations(previewLocale('uz_Cyrl')).chatAudioCall));
      await tester.pumpAndSettle();
      expect(repo.started.single, (video: false, title: 'Audio qo‘ng‘iroq'));
    });
  });

  group('layout (real fonts)', () {
    setUpAll(loadPreviewFonts);

    final at = DateTime.utc(2026, 11, 21, 9, 5);
    Widget kit() => ListView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      children: [
        ChatCallBanner(name: 'Dilnoza Rahimova', video: false, busy: false, onAccept: () {}, onDecline: () {}),
        ChatCallBanner(
          name: 'Abdurahmonova Gulnoza Shuhratjon qizi',
          video: true,
          busy: true,
          onAccept: () {},
          onDecline: () {},
        ),
        ChatCallLine(
          entry: CallLineEntry(
            key: 'a',
            at: at,
            order: 0,
            kind: CallLineKind.ended,
            video: false,
            callId: 'a',
            missed: true,
          ),
          onCallBack: () {},
        ),
        ChatCallLine(
          entry: CallLineEntry(
            key: 'b',
            at: at,
            order: 1,
            kind: CallLineKind.ended,
            video: true,
            callId: 'b',
            outgoing: true,
            duration: const Duration(minutes: 12),
          ),
          onCallBack: () {},
        ),
        ChatCallLine(
          entry: CallLineEntry(
            key: 'c',
            at: at,
            order: 2,
            kind: CallLineKind.ended,
            video: false,
            callId: 'c',
            outgoing: true,
            noAnswer: true,
          ),
        ),
        ChatCallLine(
          entry: CallLineEntry(key: 'd', at: at, order: 3, kind: CallLineKind.started, video: false, callId: 'd'),
          onJoin: () {},
        ),
        ChatCallLine.link(at: at),
      ],
    );

    for (final width in const [320.0, 375.0, 393.0, 430.0]) {
      for (final lang in const ['uz', 'uz_Cyrl', 'uz_Latn', 'ru', 'en']) {
        for (final scale in const [1.0, 1.3, 2.0]) {
          testWidgets('banner and call cards fit: $width pt · $lang · ×$scale', (tester) async {
            tester.view.physicalSize = Size(width * 3, 2400 * 3);
            tester.view.devicePixelRatio = 3;
            addTearDown(tester.view.reset);
            await tester.pumpWidget(
              appHarness(
                Builder(
                  builder: (context) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
                    child: Scaffold(body: kit()),
                  ),
                ),
                locale: previewLocale(lang),
              ),
            );
            await tester.pump();
            expect(tester.takeException(), isNull);
            final l = lookupAppLocalizations(previewLocale(lang));
            // Tugmalar ≥ 48 pt; matn "…" siz (to'liq).
            for (final b in tester.widgetList<InkWell>(find.byType(InkWell))) {
              final size = tester.getSize(find.byWidget(b));
              expect(size.height, greaterThanOrEqualTo(48), reason: '$lang ×$scale');
            }
            expect(find.text(l.chatCallBack), findsOneWidget);
            expect(find.text(l.chatCallMissed), findsOneWidget);
            for (final t in tester.widgetList<Text>(find.byType(Text))) {
              expect(t.overflow, isNot(TextOverflow.ellipsis));
            }
          });
        }
      }
    }

    testWidgets('chat room previews', skip: !_previews, (tester) async {
      final t0 = DateTime.now().toUtc().subtract(const Duration(hours: 20));
      final t1 = DateTime.now().toUtc().subtract(const Duration(minutes: 4));
      for (final (lang, dark) in const [('uz', false), ('ru', false), ('uz', true)]) {
        for (final size in const [Size(393, 852), Size(375, 812)]) {
          repo = _CallsRepo()
            ..roomList = [_room()]
            ..history = [
              SecureMessage.fromJson({
                'id': 'm1',
                'sender_user_id': 'me',
                'content': 'Assalomu alaykum. Mehnat shartnomasi nusxasini yubordim.',
                'created_at': _iso(t1.subtract(const Duration(minutes: 8))),
              }),
              SecureMessage.fromJson({
                'id': 'm2',
                'sender_user_id': 'u2',
                'content': "Assalomu alaykum! Hujjatlaringizni ko'rib chiqdim. Bir nechta savolim bor — hozir qo'ng'iroq qilaman.",
                'created_at': _iso(t1.subtract(const Duration(minutes: 3))),
              }),
              SecureMessage.fromJson({
                'id': 'm3',
                'sender_user_id': 'u2',
                'content': 'https://us05web.zoom.us/j/81234567890',
                'created_at': _iso(t1.subtract(const Duration(minutes: 2))),
              }),
            ]
            ..callList = [
              _call(
                id: 'past',
                started: t0,
                ended: t0.add(const Duration(minutes: 12)),
                participants: [
                  {'user_id': 'u2', 'status': 'left', 'role': 'host'},
                  {'user_id': 'me', 'status': 'left'},
                ],
              ),
              _call(
                id: 'missed',
                started: t1,
                ended: t1.add(const Duration(minutes: 1)),
                participants: [
                  {'user_id': 'u2', 'status': 'left', 'role': 'host'},
                ],
              ),
            ];
          ws = _OpenWs();
          final tag = '${size.width.round()}_$lang${dark ? '_dark' : ''}';
          await savePreview(
            tester,
            'chat_calls_room_$tag',
            const ChatRoomScreen(roomId: 'r1'),
            overrides: overrides(permissions: ['meetings.manage']),
            lang: lang,
            dark: dark,
            size: size,
          );
          ws.frames.add(_created(id: 'ring', type: 'video'));
          await tester.pump();
          await captureCurrent(tester, 'chat_calls_banner_$tag');
          await tester.pumpWidget(const SizedBox());
        }
      }
    });
  });
}
