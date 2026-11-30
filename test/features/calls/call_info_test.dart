import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_participant.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_patch_result.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_permissions.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_quality.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_recording_state.dart';

/// `GET /secure-chats/{room}/calls/{call}` (CallSessionOut) — web `normCall`.
Map<String, dynamic> _call() => {
  'id': 'call-1',
  'work_id': 'MTG-20261113-1',
  'room_id': 'room-1',
  'caller_user_id': 'u-op',
  'call_type': 'video',
  'title': 'Tezkor advokat uchrashuvi',
  'status': 'active',
  'livekit_url': 'wss://lexgo.api.cognilabs.org/livekit',
  'max_duration_minutes': 30,
  'auto_end_at': '2026-11-13T10:30:00Z',
  'remaining_seconds': 1500,
  'participants': [
    {
      'user_id': 'u-op',
      'name': 'Operator',
      'role': 'host',
      'status': 'joined',
      'mic_enabled': true,
      'camera_enabled': true,
    },
    {
      'user': {'id': 'u-client', 'name': 'Aziz'},
      'role': 'participant',
      'status': 'Invited',
    },
    {'id': 'u-adv', 'full_name': 'Dilshod Rahimov', 'status': 'declined', 'mic_enabled': false},
  ],
  'quality_policy': {
    'mode': 'adaptive',
    'video_enabled': true,
    'start_profile': 'low',
    'recommended_room_options': {'adaptiveStream': true, 'dynacast': false},
    'profiles': {
      'low': {'width': 320, 'height': 180, 'fps': 15, 'max_bitrate': 160000},
      'medium': {'width': 640, 'height': 360, 'fps': 20, 'max_bitrate': 450000},
    },
  },
};

void main() {
  group('CallInfo.fromJson', () {
    test('state, roster and policy', () {
      final c = CallInfo.fromJson(_call());
      expect(c.id, 'call-1');
      expect(c.workId, 'MTG-20261113-1');
      expect(c.roomId, 'room-1');
      expect(c.callType, 'video');
      expect(c.status, 'active');
      expect(c.isOver, isFalse);
      expect(c.maxDurationMinutes, 30);
      expect(c.remainingSeconds, 1500);
      expect(c.autoEndAt, DateTime.utc(2026, 11, 13, 10, 30));
      expect(c.hostName, 'Operator');
      expect(c.participants.length, 3);
      expect(c.quality?.videoEnabled, isTrue);
      expect(CallInfo.fromJson({'status': 'expired'}).isOver, isTrue);
      expect(CallInfo.fromJson({'status': 'ended'}).isOver, isTrue);
    });

    test('participant fallbacks: user.id / id, user.name / full_name; mic defaults on', () {
      final c = CallInfo.fromJson(_call());
      final client = c.participant('u-client')!;
      expect(client.name, 'Aziz');
      expect(client.status, 'invited');
      expect(client.micEnabled, isTrue);
      expect(client.cameraEnabled, isFalse);
      final adv = c.participant('u-adv')!;
      expect(adv.name, 'Dilshod Rahimov');
      expect(adv.status, 'declined');
      expect(adv.micEnabled, isFalse);
      expect(CallParticipant.fromJson(const {}).userId, '');
    });

    test('host name falls back to the caller', () {
      final c = CallInfo.fromJson({
        'caller_user_id': 'u1',
        'participants': [
          {'user_id': 'u1', 'name': 'Chaqiruvchi'},
        ],
      });
      expect(c.hostName, 'Chaqiruvchi');
    });

    test('paused meeting (normCallLimits): absent means running', () {
      expect(CallInfo.fromJson(_call()).paused, isFalse);
      final held = CallInfo.fromJson({
        ..._call(),
        'paused': true,
        'pause_expires_at': '2026-11-13T10:05:00Z',
        'paused_remaining_seconds': 900,
      });
      expect(held.paused, isTrue);
      expect(held.isOver, isFalse);
      expect(held.limits.paused, isTrue);
      expect(held.limits.pauseExpiresAt, DateTime.utc(2026, 11, 13, 10, 5));
      expect(held.limits.secondsLeft, 900);
    });

    test('full CallSessionOut: permissions, limits, recording, document, times', () {
      final c = CallInfo.fromJson({
        ..._call(),
        'started_at': '2026-11-13T10:00:00Z',
        'ended_at': null,
        'permissions': {'can_invite': true, 'can_mute': true, 'can_kick': false, 'can_end': true},
        'free_extension_used': false,
        'free_extension_available': true,
        'free_extension_max_minutes': 3,
        'recording_status': 'allowed',
        'recording_requested_by_user_id': 'u-client',
        'recording_allowed_by_user_id': 'u-op',
        'recording_started_by_user_id': 'u-client',
        'document_request_id': 'doc-7',
        'document_lawyer_record_id': 'rec-3',
        'client_call_usage': {'used': 1, 'limit': 3, 'remaining': 2},
      });
      expect(c.permissions.canInvite, isTrue);
      expect(c.permissions.canKick, isFalse);
      expect(c.permissions.canEnd, isTrue);
      expect(c.limits.maxDurationMinutes, 30);
      expect(c.limits.autoEndAt, DateTime.utc(2026, 11, 13, 10, 30));
      expect(c.limits.secondsLeft, 1500);
      expect(c.limits.hasTimer, isTrue);
      expect(c.limits.freeExtensionOffered, isTrue);
      expect(c.limits.clientCallUsage?.remaining, 2);
      expect(c.canExtend, isTrue);
      expect(c.recording.status, 'allowed');
      expect(c.recording.allowed, isTrue);
      expect(c.recording.requestedByUserId, 'u-client');
      expect(c.recording.allowedByUserId, 'u-op');
      expect(c.recording.isRecording, isTrue);
      expect(c.documentRequestId, 'doc-7');
      expect(c.documentLawyerRecordId, 'rec-3');
      expect(c.startedAt, DateTime.utc(2026, 11, 13, 10));
      expect(c.endedAt, isNull);
      // Eski maydonlar limits bilan bir xil.
      expect(c.maxDurationMinutes, c.limits.maxDurationMinutes);
      expect(c.autoEndAt, c.limits.autoEndAt);
      expect(c.remainingSeconds, c.limits.remainingSeconds);
    });

    test('absent blocks: no permissions, no limits, no recording (old backend)', () {
      final c = CallInfo.fromJson({'id': 'c', 'status': 'active'});
      expect(c.permissions.hasAny, isFalse);
      expect(c.limits.hasTimer, isFalse);
      expect(c.limits.freeExtensionOffered, isFalse);
      expect(c.canExtend, isFalse);
      expect(c.recording.isRecording, isFalse);
      expect(c.recording.status, '', reason: "the call's own status is not a recording status");
      expect(c.documentRequestId, '');
      expect(c.startedAt, isNull);
      // Tashkilotchi, lekin vaqtsiz uchrashuv — uzaytirish yo'q.
      expect(
        CallInfo.fromJson({
          'permissions': {'can_end': true},
        }).canExtend,
        isFalse,
      );
    });

    test('raw keeps everything except tokens and join links, and cannot be changed', () {
      final c = CallInfo.fromJson({
        ..._call(),
        'livekit_token': 'secret-1',
        'livekit_room': 'lk-secret-6',
        'token': 'secret-2',
        'access_token': 'secret-3',
        'livekit': {'url': 'wss://x', 'token': 'secret-4'},
        'join_url': 'https://x/secure-chats/room-1/calls/call-1/join?t=secret-5',
        'connection_hints': {'livekit_path': '/livekit/rtc'},
      });
      expect(c.raw['work_id'], 'MTG-20261113-1');
      expect(c.raw['connection_hints'], {'livekit_path': '/livekit/rtc'});
      expect(c.raw['participants'], isA<List>());
      for (final k in [
        'livekit_token',
        'token',
        'access_token',
        'livekit',
        'livekit_url',
        'livekit_room',
        'join_url',
      ]) {
        expect(c.raw.containsKey(k), isFalse, reason: k);
      }
      expect(c.raw.toString(), isNot(contains('secret')));
      expect(() => c.raw['x'] = 1, throwsUnsupportedError);
      expect(CallInfo.secretKey('LiveKit_Token'), isTrue);
      expect(CallInfo.secretKey('token_type'), isFalse);
    });

    test('roster leaves out removed, kicked, declined and left people (web activeRoster)', () {
      final c = CallInfo.fromJson({
        'participants': [
          {'user_id': 'u-host', 'role': 'host', 'status': 'joined'},
          {'user_id': 'u-1', 'status': 'invited'},
          {'user_id': 'u-2', 'status': 'left'},
          {'user_id': 'u-3', 'status': 'declined'},
          {'user_id': 'u-4', 'status': 'removed'},
          {'user_id': 'u-5', 'status': 'kicked'},
        ],
      });
      expect(c.roster.map((p) => p.userId), ['u-host', 'u-1']);
      expect(c.participants, hasLength(6));
    });

    test('a hand-built CallInfo derives its limits from the time fields', () {
      final at = DateTime.utc(2026, 11, 21, 12);
      final c = CallInfo(
        id: 'c',
        workId: '',
        roomId: 'r',
        callerUserId: '',
        callType: 'audio',
        title: '',
        status: 'active',
        participants: const [],
        maxDurationMinutes: 15,
        autoEndAt: at,
        remainingSeconds: 600,
        quality: null,
        paused: true,
      );
      expect(c.limits.maxDurationMinutes, 15);
      expect(c.limits.autoEndAt, at);
      expect(c.limits.remainingSeconds, 600);
      expect(c.limits.paused, isTrue);
      expect(c.permissions, CallPermissions.none);
      expect(c.recording, CallRecordingState.none);
      expect(c.raw, isEmpty);
    });
  });

  group('CallQuality.fromJson', () {
    test('defaults and start profile', () {
      final q = CallQuality.fromJson(_call()['quality_policy'])!;
      expect(q.mode, 'adaptive');
      expect(q.adaptiveStream, isTrue);
      expect(q.dynacast, isFalse);
      expect(q.startVideo?.width, 320);
      expect(q.startVideo?.maxBitrate, 160000);
      expect(q.startVideo?.isUsable, isTrue);

      final audio = CallQuality.fromJson({'video_enabled': false, 'start_profile': 'audio_only'})!;
      expect(audio.videoEnabled, isFalse);
      expect(audio.startVideo, isNull);

      final empty = CallQuality.fromJson(<String, dynamic>{})!;
      expect(empty.videoEnabled, isTrue);
      expect(empty.startProfile, 'low');
      expect(CallQuality.fromJson(null), isNull);
    });
  });

  group('CallPatchResult.fromJson', () {
    test('flat or nested under call', () {
      final flat = CallPatchResult.fromJson({
        'call_type': 'video',
        'quality_policy': {'video_enabled': true},
      });
      expect(flat.promotedToVideo, isTrue);
      final nested = CallPatchResult.fromJson({
        'call': {
          'call_type': 'audio',
          'quality_policy': {'video_enabled': false},
        },
      });
      expect(nested.callType, 'audio');
      expect(nested.promotedToVideo, isFalse);
      expect(CallPatchResult.fromJson({'user_id': 'u', 'mic_enabled': true}).promotedToVideo, isFalse);
    });
  });

  group('CallsRepository.joinSession', () {
    test('livekit_* keys first, then short names; ids and type from the invite', () {
      final s = CallsRepository.joinSession(
        {
          'livekit_url': 'wss://lexgo.api.cognilabs.org/livekit',
          'livekit_room': 'lk-room',
          'livekit_token': 'tok',
          'quality_policy': {'video_enabled': false},
        },
        roomId: 'room-1',
        callId: 'call-1',
        callType: 'audio',
        title: 'Operator',
      );
      expect(s.url, 'wss://lexgo.api.cognilabs.org/livekit');
      expect(s.room, 'lk-room');
      expect(s.token, 'tok');
      expect(s.sessionId, 'call-1');
      expect(s.roomId, 'room-1');
      expect(s.callType, 'audio');
      expect(s.title, 'Operator');
      expect(s.isCaller, isFalse);
      expect(CallQuality.fromJson(s.raw['quality_policy'])?.videoEnabled, isFalse);

      final short = CallsRepository.joinSession(
        {'url': 'wss://x/livekit', 'room': 'r', 'token': 't'},
        roomId: 'room-2',
        callId: 'call-2',
        callType: 'video',
      );
      expect(short.url, 'wss://x/livekit');
      expect(short.isVideo, isTrue);
      expect(short.canJoin, isTrue);
    });

    test('http(s) LiveKit URL becomes ws(s); missing URL → the default', () {
      final https = CallsRepository.joinSession(
        {'livekit_url': 'https://lexgo.api.cognilabs.org/livekit', 'livekit_token': 't'},
        roomId: 'r',
        callId: 'c',
        callType: 'video',
      );
      expect(https.url, 'wss://lexgo.api.cognilabs.org/livekit');
      final http = CallsRepository.joinSession(
        {'url': 'HTTP://10.0.0.2:7880', 'token': 't'},
        roomId: 'r',
        callId: 'c',
        callType: 'audio',
      );
      expect(http.url, 'ws://10.0.0.2:7880');
      final none = CallsRepository.joinSession({'token': 't'}, roomId: 'r', callId: 'c', callType: 'audio');
      expect(none.url, Env.livekitUrl);
    });
  });
}
