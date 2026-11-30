import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/platform/call_device.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_quality.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_quality_ladder.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';

import 'call_fakes.dart';

/// Moslashuvchan sifat (backend `quality_policy`, web `CallRoom.tsx`
/// 159-296, 774-866): siyosat o'qilishi, zinapoya qoidalari, xona
/// sozlamalari va qo'ng'iroq boshqaruvchisi soxta LiveKit hodisalari bilan.

/// Production'dagi kabi siyosat (sinov uchun `poor` — "faqat ovoz").
Map<String, dynamic> _policy({
  bool video = true,
  bool up = true,
  bool down = true,
  bool fallback = true,
  bool prompt = false,
  String mode = 'adaptive',
}) => {
  'mode': mode,
  'video_enabled': video,
  'start_profile': video ? 'low' : 'audio_only',
  'user_visible_quality_prompt': prompt,
  'auto_upgrade': up,
  'auto_downgrade': down,
  'audio_only_fallback': fallback,
  'recommended_room_options': {'adaptiveStream': true, 'dynacast': false, 'stopLocalTrackOnUnpublish': false},
  'audio_capture_defaults': {'echoCancellation': true, 'noiseSuppression': false, 'autoGainControl': true},
  'publish_defaults': {'simulcast': false, 'videoCodec': 'av1', 'backupCodec': false, 'dtx': false, 'red': true},
  'profiles': {
    'audio_only': {'audio_bitrate': 24000},
    'low': {'width': 320, 'height': 180, 'fps': 15, 'max_bitrate': 160000},
    'medium': {'width': 640, 'height': 360, 'fps': 20, 'max_bitrate': 450000},
    'high': {'width': 1280, 'height': 720, 'fps': 24, 'max_bitrate': 900000},
    'screen_share': {'fps': 5, 'max_bitrate': 500000},
  },
  'connection_quality_actions': {
    'excellent': {'profile': 'high', 'camera_allowed': true},
    'good': {'profile': 'medium', 'camera_allowed': true},
    'poor': {'profile': 'audio_only', 'camera_allowed': false},
    'lost': {'profile': 'audio_only', 'camera_allowed': false},
  },
};

CallQuality _q([Map<String, dynamic>? j]) => CallQuality.fromJson(j ?? _policy())!;

void main() {
  group('CallQuality.fromJson (adaptive fields)', () {
    test('actions, directions, fallback, capture and publish defaults, bitrates', () {
      final q = _q();
      expect(q.actions.keys, ['excellent', 'good', 'poor', 'lost']);
      expect(q.actions['good']!.profile, 'medium');
      expect(q.actions['good']!.cameraAllowed, isTrue);
      expect(q.actions['lost']!.cameraAllowed, isFalse);
      expect(q.autoUpgrade && q.autoDowngrade && q.audioOnlyFallback, isTrue);
      expect(q.userVisibleQualityPrompt, isFalse);
      expect(q.stopLocalTrackOnUnpublish, isFalse);
      expect(q.audioCapture.noiseSuppression, isFalse);
      expect(q.audioCapture.echoCancellation, isTrue);
      expect(q.publish.simulcast, isFalse);
      expect(q.publish.videoCodec, 'av1');
      expect(q.publish.backupCodec, isFalse);
      expect(q.publish.dtx, isFalse);
      expect(q.audioOnlyBitrate, 24000);
      expect(q.screenShare?.fps, 5);
      expect(q.screenShare?.maxBitrate, 500000);
      expect(q.profiles['high']?.width, 1280);
    });

    test('defaults: an empty policy behaves as documented (no prompt, both directions, fallback on)', () {
      final q = CallQuality.fromJson(<String, dynamic>{})!;
      expect(q.actions, isEmpty);
      expect(q.autoUpgrade && q.autoDowngrade && q.audioOnlyFallback && q.audioPriority, isTrue);
      expect(q.userVisibleQualityPrompt, isFalse);
      expect(q.publish.videoCodec, 'vp8');
      expect(q.audioOnlyBitrate, 24000);
      expect(q.screenShare, isNull);
      expect(CallConnectionHints.fromJson({'auto_quality': false})?.autoQuality, isFalse);
      expect(CallConnectionHints.fromJson(<String, dynamic>{})?.autoQuality, isTrue);
      expect(CallConnectionHints.fromJson(null), isNull);
      final promoted = CallQuality.fromJson(_policy(video: false))!.withVideo();
      expect(promoted.videoEnabled, isTrue);
      expect(promoted.startProfile, 'low');
      expect(promoted.actions, hasLength(4));
    });
  });

  group('CallQualityLadder', () {
    test('walks the ladder: start low → high → medium → audio only → back', () {
      final ladder = CallQualityLadder(policy: _q());
      expect(ladder.rung, 'low');
      expect(ladder.onQuality('excellent')?.rung, 'high');
      expect(ladder.onQuality('excellent')?.rung, 'high', reason: 'same rung is still reported');
      final good = ladder.onQuality('good');
      expect(good?.rung, 'medium');
      expect(good?.profile?.maxBitrate, 450000);
      final poor = ladder.onQuality('poor');
      expect(poor?.audioOnly, isTrue);
      expect(ladder.rung, 'audio_only');
      expect(ladder.cameraProfile?.width, 320, reason: 'a camera turned on by hand opens at low');
      expect(ladder.cameraRung, 'low');
      expect(ladder.onQuality('good')?.rung, 'medium');
      expect(ladder.cameraRung, 'medium');
      expect(ladder.onQuality('unknown'), isNull);
      ladder.reset();
      expect(ladder.rung, 'low');
    });

    test('directions and switches: auto_upgrade, auto_downgrade, audio_only_fallback', () {
      final noUp = CallQualityLadder(policy: _q(_policy(up: false)));
      expect(noUp.onQuality('excellent'), isNull);
      expect(noUp.onQuality('poor')?.audioOnly, isTrue);
      expect(noUp.onQuality('good'), isNull, reason: 'cannot climb back without auto_upgrade');

      final noDown = CallQualityLadder(policy: _q(_policy(down: false)));
      expect(noDown.onQuality('excellent')?.rung, 'high');
      expect(noDown.onQuality('good'), isNull);
      expect(noDown.onQuality('poor'), isNull);

      final noFallback = CallQualityLadder(policy: _q(_policy(fallback: false)));
      expect(noFallback.onQuality('lost'), isNull);
      expect(noFallback.rung, 'low');
    });

    test('silent unless allowed: prompt policy, auto_quality off, fixed mode, no policy', () {
      expect(CallQualityLadder(policy: _q(_policy(prompt: true))).onQuality('lost'), isNull);
      expect(CallQualityLadder(policy: _q(), autoQuality: false).onQuality('lost'), isNull);
      expect(CallQualityLadder(policy: _q(_policy(mode: 'fixed'))).onQuality('lost'), isNull);
      expect(CallQualityLadder().onQuality('lost'), isNull);
      expect(CallQualityLadder().cameraProfile, isNull);
      expect(CallQualityLadder().cameraRung, '');
    });

    test('camera_allowed false on a video rung, or a video-less policy → audio only', () {
      final p = _policy();
      (p['connection_quality_actions'] as Map)['good'] = {'profile': 'medium', 'camera_allowed': false};
      expect(CallQualityLadder(policy: _q(p)).onQuality('good')?.audioOnly, isTrue);
      final audio = CallQualityLadder(policy: _q(_policy(video: false)));
      expect(audio.rung, 'audio_only');
      expect(audio.onQuality('excellent')?.audioOnly, isTrue);
      // Videoga o'tdi — boshlanish pog'onasidan.
      audio.adopt(audio.policy!.withVideo());
      expect(audio.rung, 'low');
      expect(audio.onQuality('excellent')?.rung, 'high');
    });

    test('a policy learned later is adopted once; later copies do not reset the rung', () {
      final ladder = CallQualityLadder();
      ladder.adopt(_q());
      expect(ladder.rung, 'low');
      ladder.onQuality('excellent');
      ladder.adopt(_q());
      expect(ladder.rung, 'high');
      ladder.adopt(null);
      expect(ladder.policy, isNotNull);
    });
  });

  group('room options', () {
    const camera = lk.CameraCaptureOptions();
    test('no policy — exactly as before', () {
      final o = CallQualityLadder.roomOptions(null, camera);
      expect(o.adaptiveStream, isTrue);
      expect(o.dynacast, isTrue);
      expect(o.defaultAudioPublishOptions.encoding, isNull);
      expect(o.defaultVideoPublishOptions.videoCodec, 'vp8');
    });

    test('policy: capture and publish defaults, mic bitrate, start ceiling, screen-share budget', () {
      final o = CallQualityLadder.roomOptions(_q(), camera);
      expect(o.adaptiveStream, isTrue);
      expect(o.dynacast, isFalse);
      expect(o.stopLocalTrackOnUnpublish, isFalse);
      expect(o.defaultAudioCaptureOptions.noiseSuppression, isFalse);
      expect(o.defaultAudioCaptureOptions.echoCancellation, isTrue);
      expect(o.defaultAudioCaptureOptions.autoGainControl, isTrue);
      expect(o.defaultAudioPublishOptions.dtx, isFalse);
      expect(o.defaultAudioPublishOptions.red, isTrue);
      expect(o.defaultAudioPublishOptions.encoding?.maxBitrate, 24000);
      final v = o.defaultVideoPublishOptions;
      expect(v.simulcast, isFalse);
      expect(v.videoCodec, 'vp8', reason: 'av1 is not a phone hardware codec — the safe default');
      expect(v.backupVideoCodec.enabled, isFalse);
      expect(v.videoEncoding?.maxBitrate, 160000);
      expect(v.videoEncoding?.maxFramerate, 15);
      expect(v.screenShareEncoding?.maxBitrate, 500000);
      expect(v.screenShareEncoding?.maxFramerate, 5);
      expect(CallQualityLadder.videoCodecOf('H264'), 'h264');
      final params = CallQualityLadder.paramsOf(_q().profiles['medium']!);
      expect(params.dimensions.width, 640);
      expect(params.encoding?.maxBitrate, 450000);
    });
  });

  group('the call controller follows my own link quality', () {
    testWidgets('poor → camera off with a note; recovered → camera back; remote ratings ignored', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      expect(rig.state.camOn, isTrue);
      expect(rig.log.where((e) => e == 'cam:on'), hasLength(1));

      rig.rate(rig.remote(), lk.ConnectionQuality.lost);
      await settle(tester);
      expect(rig.state.camOn, isTrue, reason: 'someone else\'s link is about their upload');

      rig.rate(rig.room.local, lk.ConnectionQuality.poor);
      await settle(tester);
      expect(rig.log.last, 'cam:off');
      expect(rig.state.camOn, isFalse);
      expect(rig.state.videoSuspended, isTrue);
      expect(rig.state.micOn, isTrue, reason: 'audio priority: the mic stays');
      expect(
        rig.repo.patches.where((p) => p.containsKey('camera_enabled')),
        isEmpty,
        reason: 'temporary — not written',
      );

      rig.rate(rig.room.local, lk.ConnectionQuality.good);
      await settle(tester);
      expect(rig.log.last, 'cam:on');
      expect(rig.state.camOn, isTrue);
      expect(rig.state.videoSuspended, isFalse);
      await rig.dispose(tester);
    });

    testWidgets('a camera I switched off myself is never brought back', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      await rig.ctrl.toggleCamera();
      await settle(tester);
      expect(rig.state.camOn, isFalse);

      rig.rate(rig.room.local, lk.ConnectionQuality.poor);
      await settle(tester);
      expect(rig.state.videoSuspended, isFalse, reason: 'nothing was taken away');
      rig.rate(rig.room.local, lk.ConnectionQuality.excellent);
      await settle(tester);
      expect(rig.state.camOn, isFalse);
      await rig.dispose(tester);
    });

    testWidgets('pressing the camera during audio only is the user\'s choice — the note goes', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      rig.rate(rig.room.local, lk.ConnectionQuality.lost);
      await settle(tester);
      expect(rig.state.videoSuspended, isTrue);
      await rig.ctrl.toggleCamera();
      await settle(tester);
      expect(rig.state.camOn, isTrue);
      expect(rig.state.videoSuspended, isFalse);
      await rig.dispose(tester);
    });

    testWidgets('a mic the link lost is restored at audio only; a muted one is not', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      rig.room.local.mic = false; // aloqa uzilib qaytganda yo'qoldi
      rig.rate(rig.room.local, lk.ConnectionQuality.lost);
      await settle(tester);
      expect(rig.log.where((e) => e == 'mic:on'), hasLength(2));
      expect(rig.state.micOn, isTrue);

      rig.rate(rig.room.local, lk.ConnectionQuality.good);
      await settle(tester);
      await rig.ctrl.toggleMic();
      await settle(tester);
      expect(rig.state.micOn, isFalse);
      rig.rate(rig.room.local, lk.ConnectionQuality.lost);
      await settle(tester);
      expect(rig.state.micOn, isFalse, reason: 'a muted mic stays muted');
      await rig.dispose(tester);
    });

    testWidgets('in the background: no camera on return while the link is weak; it comes back on recovery', (
      tester,
    ) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      await rig.lifecycle(tester, _toBackground);
      expect(rig.state.camOn, isFalse);
      rig.rate(rig.room.local, lk.ConnectionQuality.poor);
      await settle(tester);
      await rig.lifecycle(tester, _toForeground);
      expect(rig.state.camOn, isFalse);
      expect(rig.state.videoSuspended, isTrue);

      rig.rate(rig.room.local, lk.ConnectionQuality.excellent);
      await settle(tester);
      expect(rig.state.camOn, isTrue);
      expect(rig.state.videoSuspended, isFalse);
      await rig.dispose(tester);
    });

    testWidgets('rung changes restart the camera at most once per 6 s; the latest pending one wins', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      rig.rate(rig.room.local, lk.ConnectionQuality.good);
      await settle(tester);
      expect(rig.media.profiles, ['640x360']);

      rig.rate(rig.room.local, lk.ConnectionQuality.excellent);
      await settle(tester);
      expect(rig.media.profiles, ['640x360'], reason: 'too soon — remembered');
      await tester.pump(const Duration(seconds: 6));
      await settle(tester);
      expect(rig.media.profiles, ['640x360', '1280x720']);

      // Darhol "faqat ovoz" — oraliqsiz.
      rig.rate(rig.room.local, lk.ConnectionQuality.lost);
      await settle(tester);
      expect(rig.state.camOn, isFalse);
      await rig.dispose(tester);
    });

    testWidgets('no policy: quality events change nothing', (tester) async {
      final rig = _Rig(_session(policy: null));
      await rig.start(tester);
      final before = List.of(rig.log);
      rig.rate(rig.room.local, lk.ConnectionQuality.lost);
      await settle(tester);
      expect(rig.log, before);
      expect(rig.state.videoSuspended, isFalse);
      await rig.dispose(tester);
    });

    testWidgets('a retry starts a fresh link: the suspended camera comes back in the new room', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      rig.rate(rig.room.local, lk.ConnectionQuality.lost);
      await settle(tester);
      expect(rig.state.videoSuspended, isTrue);
      rig.status = 'active';
      rig.room.drop();
      await settle(tester);
      expect(rig.state.phase, CallPhase.failed);
      unawaited(rig.ctrl.retry());
      await settleCall(tester);
      await settle(tester);
      expect(rig.media.rooms, hasLength(2));
      expect(rig.state.videoSuspended, isFalse);
      expect(rig.state.camOn, isTrue);
      await rig.dispose(tester);
    });
  });
}

CallSession _session({Map<String, dynamic>? policy = const {}}) => CallSession(
  sessionId: 'call-1',
  url: 'wss://lk.example/livekit',
  token: 'lk-token',
  room: 'lk-room',
  callType: 'video',
  title: 'Uchrashuv',
  roomId: 'room-1',
  raw: {
    if (policy != null) 'quality_policy': policy.isEmpty ? _policy() : policy,
    'connection_hints': {'auto_quality': true},
  },
);

const _toBackground = [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused];
const _toForeground = [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed];

/// Pog'ona almashuvlarini yozib oladigan media ([CallMedia.applyCameraProfile]).
class _LadderMedia extends FakeCallMedia {
  _LadderMedia({super.log});

  final profiles = <String>[];

  @override
  Future<void> applyCameraProfile(lk.LocalParticipant lp, lk.CameraCaptureOptions options, CallVideoProfile p) async {
    profiles.add('${p.width}x${p.height}');
    log.add('profile:${p.width}x${p.height}');
  }
}

class _Rig {
  _Rig(this.session);

  final CallSession session;
  String status = 'active';
  final log = <String>[];
  late final media = _LadderMedia(log: log);
  late final repo = FakeCallsRepository(
    log: log,
    onCall: (_, _) async => fakeCallInfo(status: status, people: const {'u-client': 'joined', 'u-adv': 'joined'}),
  );
  final socket = FakeUserSocket();
  final device = FakeDeviceChannel();
  late final ProviderContainer container;
  ProviderSubscription<CallViewState>? _sub;
  FakeRemoteParticipant? _remote;

  Future<void> start(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = Prefs(await SharedPreferences.getInstance());
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        sessionProvider.overrideWith(SignedInClient.new),
        userSocketProvider.overrideWithValue(socket),
        callsRepositoryProvider.overrideWithValue(repo),
        callMediaProvider.overrideWithValue(media),
        callDeviceProvider.overrideWithValue(device.device),
        prefsProvider.overrideWithValue(prefs),
      ],
    );
    _sub = container.listen(callControllerProvider(session), (_, _) {});
    await settle(tester);
    room.join('u-adv', name: 'Advokat');
    await settle(tester);
  }

  CallController get ctrl => container.read(callControllerProvider(session).notifier);
  CallViewState get state => container.read(callControllerProvider(session));
  FakeLkRoom get room => media.room;

  FakeRemoteParticipant remote() => _remote ??= FakeRemoteParticipant('u-adv', 'Advokat');

  /// O'z (yoki boshqa ishtirokchining) aloqa bahosi.
  void rate(lk.Participant p, lk.ConnectionQuality q) =>
      room.emit(lk.ParticipantConnectionQualityUpdatedEvent(participant: p, connectionQuality: q));

  Future<void> lifecycle(WidgetTester tester, List<AppLifecycleState> states) async {
    for (final s in states) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await settle(tester);
  }

  Future<void> dispose(WidgetTester tester) async {
    _sub?.close();
    container.dispose();
    await settle(tester);
    device.dispose();
  }
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump(Duration.zero);
  }
}
