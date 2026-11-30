import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_limits.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_participant.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_permissions.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_recording_state.dart';

/// Yuborilgan so'rov (tarmoqsiz): 403 "jim"miligi ham yoziladi.
typedef _Sent = ({String method, String path, Object? body, Map<String, dynamic>? query, bool silent});

/// Tarmoqsiz ApiClient: har so'rovni yozib oladi, [reply] javob beradi
/// (ApiError qaytarsa — tashlanadi). Production'ga hech narsa ketmaydi.
class _Api extends ApiClient {
  _Api([Object? Function(String method, String path, Object? body)? reply])
    : reply = reply ?? ((_, _, _) => const <String, dynamic>{}),
      super(tokens: SecureStore());

  final Object? Function(String method, String path, Object? body) reply;
  final sent = <_Sent>[];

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
    sent.add((method: method, path: path, body: body, query: query, silent: ApiClient.forbiddenSilenced));
    final r = reply(method, path, body);
    if (r is ApiError) throw r;
    return r;
  }
}

/// CallSessionOut (pauza/davom/uzaytirish javobi).
Map<String, dynamic> _session({bool paused = false}) => {
  'id': 'call-1',
  'room_id': 'room-1',
  'call_type': 'video',
  'status': 'active',
  'max_duration_minutes': 15,
  'remaining_seconds': 420,
  'paused': paused,
  'paused_remaining_seconds': paused ? 400 : 0,
  'permissions': {'can_invite': true, 'can_mute': true, 'can_kick': true, 'can_end': true},
};

void main() {
  group('CallPermissions', () {
    test('absent means nothing is allowed (web Boolean(undefined))', () {
      expect(CallPermissions.fromJson(null), CallPermissions.none);
      expect(CallPermissions.fromJson('x'), CallPermissions.none);
      expect(CallPermissions.none.hasAny, isFalse);
    });

    test('flags, loose booleans, copyWith drops one (web dropPerm)', () {
      final p = CallPermissions.fromJson({'can_invite': true, 'can_mute': 1, 'can_kick': 'true', 'can_end': false});
      expect([p.canInvite, p.canMute, p.canKick, p.canEnd], [true, true, true, false]);
      expect(p.hasAny, isTrue);
      final dropped = p.copyWith(canMute: false);
      expect(dropped.canMute, isFalse);
      expect(dropped.canInvite, isTrue);
      expect(dropped, const CallPermissions(canInvite: true, canKick: true));
      expect(dropped.hashCode, const CallPermissions(canInvite: true, canKick: true).hashCode);
    });
  });

  group('CallLimits', () {
    test('every normCallLimits key, flat on CallSessionOut', () {
      final l = CallLimits.fromJson({
        'max_duration_minutes': 15,
        'auto_end_at': '2026-11-21T10:15:00Z',
        'remaining_seconds': '420',
        'paused': true,
        'pause_expires_at': '2026-11-21T10:05:00Z',
        'paused_remaining_seconds': 400,
        'free_extension_used': false,
        'free_extension_available': true,
        'free_extension_max_minutes': 5,
        'client_call_usage': {'used': 1, 'limit': 3, 'remaining': 2},
      });
      expect(l.maxDurationMinutes, 15);
      expect(l.autoEndAt, DateTime.utc(2026, 11, 21, 10, 15));
      expect(l.remainingSeconds, 420);
      expect(l.paused, isTrue);
      expect(l.pauseExpiresAt, DateTime.utc(2026, 11, 21, 10, 5));
      expect(l.pausedRemainingSeconds, 400);
      expect(l.freeExtensionOffered, isTrue);
      expect(l.freeExtensionMinutes, 5);
      expect(l.clientCallUsage, const CallUsage(used: 1, limit: 3, remaining: 2));
    });

    test('time left: frozen while paused, server value otherwise (web CallRoom)', () {
      expect(const CallLimits(remainingSeconds: 300).secondsLeft, 300);
      expect(const CallLimits(remainingSeconds: 300, paused: true, pausedRemainingSeconds: 250).secondsLeft, 250);
      // Pauzada muzlagan qiymat kelmasa — oddiy qolgan vaqt.
      expect(const CallLimits(remainingSeconds: 300, paused: true).secondsLeft, 300);
      expect(const CallLimits(maxDurationMinutes: 30).hasTimer, isTrue);
      expect(const CallLimits(remainingSeconds: 1).hasTimer, isTrue);
      expect(CallLimits.none.hasTimer, isFalse);
    });

    test('defaults: 3 extra minutes, absent extension is not offered', () {
      final l = CallLimits.fromJson(const {});
      expect(l, CallLimits.none);
      expect(l.freeExtensionOffered, isFalse, reason: 'absent means not offered');
      expect(l.freeExtensionMinutes, 3);
      expect(l.clientCallUsage, isNull);
      expect(CallLimits.pauseMinutes, 5);
      expect(const CallLimits(freeExtensionAvailable: true, freeExtensionUsed: true).freeExtensionOffered, isFalse);
    });

    test('409 on the free extension: spent at once, the rest kept', () {
      final l = CallLimits.fromJson({
        'max_duration_minutes': 15,
        'remaining_seconds': 60,
        'free_extension_available': true,
        'free_extension_max_minutes': 3,
      });
      final spent = l.withFreeExtensionUsed();
      expect(spent.freeExtensionOffered, isFalse);
      expect(spent.freeExtensionUsed, isTrue);
      expect(spent.freeExtensionAvailable, isFalse);
      expect(spent.maxDurationMinutes, 15);
      expect(spent.remainingSeconds, 60);
      expect(spent.freeExtensionMinutes, 3);
    });
  });

  group('CallUsage', () {
    test('usage: remaining from the server, else limit - used (never negative)', () {
      expect(CallUsage.fromJson(null), isNull);
      expect(CallUsage.fromJson({'used': 2, 'limit': 3}), const CallUsage(used: 2, limit: 3, remaining: 1));
      expect(CallUsage.fromJson({'used': 5, 'limit': 3})?.remaining, 0);
      expect(CallUsage.fromJson({'used': 0, 'limit': 3, 'remaining': 0})?.remaining, 0);
    });
  });

  group('CallRecordingState', () {
    test('endpoint answer: recording_status, else status; allowed by flag or status', () {
      final a = CallRecordingState.fromJson({
        'recording_status': 'Allowed',
        'recording_requested_by_user_id': 'u-client',
        'recording_allowed_by_user_id': 'u-adv',
      });
      expect(a.status, 'allowed');
      expect(a.allowed, isTrue);
      expect(a.requestedByUserId, 'u-client');
      expect(a.allowedByUserId, 'u-adv');
      expect(a.isRecording, isFalse);
      expect(CallRecordingState.fromJson({'status': 'allowed'}).allowed, isTrue);
      expect(CallRecordingState.fromJson({'allowed': true}).allowed, isTrue);
      expect(CallRecordingState.fromJson({'allowed': false, 'status': 'denied'}).allowed, isFalse);
      final started = CallRecordingState.fromJson({'recording_started_by_user_id': 'u-adv'});
      expect(started.isRecording, isTrue);
      expect(CallRecordingState.fromJson(const {}), CallRecordingState.none);
    });

    test("call object: the call's own status is not the recording status", () {
      final s = CallRecordingState.fromCall({'status': 'allowed'});
      expect(s.status, '');
      expect(s.allowed, isFalse);
      expect(CallRecordingState.fromCall({'recording_status': 'requested'}).status, 'requested');
    });

    test("room events: web key order, the event's user_id only for its own field", () {
      final asked = CallRecordingState.fromEvent('call.recording_requested', {'user_id': 'u-client', 'mode': 'screen'});
      expect(asked.requestedByUserId, 'u-client');
      expect(asked.allowedByUserId, '');
      expect(
        CallRecordingState.fromEvent('call.recording_requested', {
          'requested_by_user_id': 'u-a',
          'user_id': 'u-b',
        }).requestedByUserId,
        'u-a',
      );
      final answer = CallRecordingState.fromEvent('call.recording_permission_updated', {
        'recording_status': 'allowed',
        'requested_by_user_id': 'u-client',
        'user_id': 'u-adv',
      });
      expect(answer.allowed, isTrue);
      expect(answer.allowedByUserId, 'u-adv');
      expect(answer.requestedByUserId, 'u-client');
      final denied = CallRecordingState.fromEvent('call.recording_permission_updated', {'allowed': false});
      expect(denied.allowed, isFalse);
      final started = CallRecordingState.fromEvent('call.recording_started', {'user_id': 'u-adv'});
      expect(started.startedByUserId, 'u-adv');
      expect(started.isRecording, isTrue);
      expect(started.requestedByUserId, '');
    });
  });

  group('CallParticipant', () {
    test('avatar: absolute kept, relative joined to the API, data image kept, other schemes dropped', () {
      String avatar(Map<String, dynamic> j) => CallParticipant.fromJson(j).avatarUrl;
      expect(avatar({'avatar_url': 'https://cdn.example/a.jpg'}), 'https://cdn.example/a.jpg');
      expect(avatar({'avatar_url': '/media/a.jpg'}), '${Env.apiBase}/media/a.jpg');
      expect(avatar({'photo_url': 'media/b.png'}), '${Env.apiBase}/media/b.png');
      expect(avatar({'avatar_url': 'data:image/jpeg;base64,AAAA'}), 'data:image/jpeg;base64,AAAA');
      expect(avatar({'avatar_url': 'javascript:alert(1)'}), '');
      expect(avatar({'avatar_url': 'data:image/svg+xml;base64,AA'}), 'data:image/svg+xml;base64,AA');
      expect(avatar({'avatar_url': '//evil.example/a.png'}), '');
      expect(
        avatar({
          'user': {'id': 'u', 'avatar_url': 'https://cdn.example/u.jpg'},
        }),
        'https://cdn.example/u.jpg',
      );
      expect(avatar(const {}), '');
    });

    test('role lower-cased, roster rules (web activeRoster and OUT)', () {
      CallParticipant p(String status, [String role = 'participant']) =>
          CallParticipant.fromJson({'user_id': 'u', 'status': status, 'role': role});
      expect(p('joined', 'Host').isHost, isTrue);
      expect(p('joined', 'Host').role, 'host');
      expect(p('joined').isJoined, isTrue);
      expect(p('invited').isInvited, isTrue);
      for (final s in ['joined', 'invited']) {
        expect(p(s).inRoster, isTrue, reason: s);
        expect(p(s).isOut, isFalse, reason: s);
      }
      for (final s in ['removed', 'kicked', 'declined']) {
        expect(p(s).isOut, isTrue, reason: s);
        expect(p(s).inRoster, isFalse, reason: s);
      }
      expect(p('left').isOut, isFalse, reason: 'left may come back');
      expect(p('left').inRoster, isFalse);
    });
  });

  group('CallActionsRepository: request shapes (fake ApiClient, no network)', () {
    test('host actions on participants', () async {
      final api = _Api();
      final repo = CallActionsRepository(api);
      await repo.invite('room 1', 'call/1', 'u-2');
      await repo.setParticipantMic('room 1', 'call/1', 'u-2', enabled: false);
      await repo.removeParticipant('room 1', 'call/1', 'u-2');
      expect(api.sent.map((s) => '${s.method} ${s.path}'), [
        'POST /secure-chats/room%201/calls/call%2F1/participants',
        'PATCH /secure-chats/room%201/calls/call%2F1/participants/u-2',
        'PATCH /secure-chats/room%201/calls/call%2F1/participants/u-2',
      ]);
      expect(api.sent.map((s) => s.body), [
        {'user_id': 'u-2', 'role': 'participant'},
        {'mic_enabled': false},
        {'status': 'removed'},
      ]);
    });

    test('clock: pause 5 min with an empty reason, resume {}, free extend 3 min; CallSessionOut back', () async {
      final api = _Api((method, path, _) => _session(paused: path.endsWith('/pause')));
      final repo = CallActionsRepository(api);
      final held = await repo.pause('room-1', 'call-1');
      expect(held.paused, isTrue);
      expect(held.limits.secondsLeft, 400);
      final running = await repo.resume('room-1', 'call-1');
      expect(running.paused, isFalse);
      final longer = await repo.freeExtend('room-1', 'call-1');
      expect(longer.permissions.canEnd, isTrue);
      await repo.freeExtend('room-1', 'call-1', minutes: 5);
      expect(api.sent.map((s) => '${s.method} ${s.path.split('/').last}'), [
        'POST pause',
        'POST resume',
        'POST free-extend',
        'POST free-extend',
      ]);
      expect(api.sent.map((s) => s.body), [
        {'minutes': 5, 'reason': ''},
        <String, dynamic>{},
        {'minutes': 3},
        {'minutes': 5},
      ]);
    });

    test('in-call actions keep a 403 away from the session; creating a meeting does not', () async {
      final api = _Api((method, path, _) {
        if (path == '/secure-chats') return {'id': 'room-9'};
        if (path == '/secure-chats/room-9/calls') {
          return {'id': 'call-9', 'livekit_token': 't', 'livekit_url': 'wss://x'};
        }
        return _session();
      });
      final repo = CallActionsRepository(api);
      await repo.invite('r', 'c', 'u');
      await repo.setParticipantMic('r', 'c', 'u', enabled: true);
      await repo.removeParticipant('r', 'c', 'u');
      await repo.pause('r', 'c');
      await repo.resume('r', 'c');
      await repo.freeExtend('r', 'c');
      expect(api.sent.map((s) => s.silent), everyElement(isTrue));
      api.sent.clear();
      await repo.createRoom(clientUserId: 'u-client', sellerUserId: 'u-me');
      await repo.createCall('room-9', callType: 'video', title: 'Uchrashuv');
      expect(api.sent.map((s) => s.silent), everyElement(isFalse));
    });

    test('inviting several people: one at a time, retry list, a 403 stops the rest', () async {
      final api = _Api((_, _, body) {
        final who = (body as Map)['user_id'];
        if (who == 'u-bad') return ApiError(500);
        if (who == 'u-locked') return ApiError(403);
        return null;
      });
      final repo = CallActionsRepository(api);
      final partial = await repo.inviteAll('r', 'c', [' u-1 ', 'u-bad', 'u-1', '', 'u-2']);
      expect(partial.sent, ['u-1', 'u-2']);
      expect(partial.failed, ['u-bad']);
      expect(partial.refused, isFalse);
      expect(api.sent.map((s) => (s.body as Map)['user_id']), ['u-1', 'u-bad', 'u-2']);

      api.sent.clear();
      final refused = await repo.inviteAll('r', 'c', ['u-1', 'u-locked', 'u-2', 'u-3']);
      expect(refused.refused, isTrue);
      expect(refused.sent, ['u-1']);
      expect(refused.failed, ['u-locked', 'u-2', 'u-3']);
      expect(api.sent.map((s) => (s.body as Map)['user_id']), ['u-1', 'u-locked'], reason: 'nobody after the 403');
    });

    test('new meeting: room, then the call; LiveKit details from the answer', () async {
      final api = _Api((method, path, body) {
        if (path == '/secure-chats') return {'id': 'room-9', 'status': 'active'};
        return {
          'id': 'call-9',
          'room_id': 'room-9',
          'call_type': 'video',
          'title': 'Aziz bilan video uchrashuv',
          'status': 'active',
          'caller_user_id': 'u-me',
          'max_duration_minutes': 60,
          'livekit_url': 'https://lexgo.api.cognilabs.org/livekit',
          'livekit_room': 'lk-9',
          'livekit_token': 'secret-token',
          'permissions': {'can_invite': true, 'can_end': true},
        };
      });
      final repo = CallActionsRepository(api);
      final room = await repo.createRoom(clientUserId: ' u-client ', sellerUserId: 'u-me');
      expect(room, 'room-9');
      final start = await repo.createCall(
        room,
        callType: 'video',
        title: ' Aziz bilan video uchrashuv ',
        participantUserIds: const ['u-client', ' ', 'u-2'],
        maxDurationMinutes: 60,
      );
      expect(api.sent.map((s) => '${s.method} ${s.path}'), ['POST /secure-chats', 'POST /secure-chats/room-9/calls']);
      expect(api.sent[0].body, {'client_user_id': 'u-client', 'seller_user_id': 'u-me'});
      expect(api.sent[1].body, {
        'call_type': 'video',
        'title': 'Aziz bilan video uchrashuv',
        'participant_user_ids': ['u-client', 'u-2'],
        'max_duration_minutes': 60,
      });
      expect(start.info.id, 'call-9');
      expect(start.info.permissions.canInvite, isTrue);
      expect(start.info.limits.maxDurationMinutes, 60);
      expect(start.info.raw.containsKey('livekit_token'), isFalse, reason: 'no token in the plain model');
      expect(start.session.isCaller, isTrue);
      expect(start.session.canJoin, isTrue);
      expect(start.session.url, 'wss://lexgo.api.cognilabs.org/livekit');
      expect(start.session.room, 'lk-9');
      expect(start.session.sessionId, 'call-9');
      expect(start.session.roomId, 'room-9');
      expect(start.session.isVideo, isTrue);
      expect(start.session.title, 'Aziz bilan video uchrashuv');
    });

    test('a call answer without LiveKit details asks for a join token once; optional keys left out', () async {
      final api = _Api((method, path, body) {
        if (path.endsWith('/join-token')) return {'url': 'wss://lk', 'token': 'jt', 'room': 'lk-1'};
        return {'id': 'call-1', 'call_type': 'audio', 'title': 'Server nomi'};
      });
      final repo = CallActionsRepository(api);
      final start = await repo.createCall('room-1', callType: 'audio');
      expect(api.sent.map((s) => '${s.method} ${s.path}'), [
        'POST /secure-chats/room-1/calls',
        'GET /secure-chats/room-1/calls/call-1/join-token',
      ]);
      expect(api.sent.first.body, {'call_type': 'audio', 'title': ''});
      expect(start.session.canJoin, isTrue);
      expect(start.session.token, 'jt');
      expect(start.session.roomId, 'room-1');
      expect(start.session.isVideo, isFalse);
      expect(start.session.title, 'Server nomi');

      // join-token ham olinmasa — ulanib bo'lmaydigan sessiya, xato emas.
      final broken = _Api((method, path, body) => path.endsWith('/join-token') ? ApiError(500) : {'id': 'call-2'});
      final s = await CallActionsRepository(broken).createCall('room-1', callType: 'video', title: 'T');
      expect(s.session.canJoin, isFalse);
      expect(s.session.sessionId, 'call-2');
      expect(s.session.isCaller, isTrue);
    });

    test('room id fallbacks; create errors reach the caller', () async {
      expect(await CallActionsRepository(_Api((_, _, _) => {'room_id': 'r-2'})).createRoom(clientUserId: 'u'), 'r-2');
      expect(
        await CallActionsRepository(
          _Api(
            (_, _, _) => {
              'room': {'id': 'r-3'},
            },
          ),
        ).createRoom(clientUserId: 'u'),
        'r-3',
      );
      final api = _Api((_, _, _) => const <String, dynamic>{});
      await CallActionsRepository(api).createRoom(clientUserId: 'u');
      expect(api.sent.single.body, {'client_user_id': 'u'});
      final denied = CallActionsRepository(_Api((_, _, _) => ApiError(402)));
      await expectLater(
        denied.createCall('r', callType: 'video'),
        throwsA(isA<ApiError>().having((e) => e.isFeatureLocked, 'plan', isTrue)),
      );
    });
  });
}
