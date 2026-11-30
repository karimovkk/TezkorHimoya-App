import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_recording_state.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/invited_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_server_event.dart';

// Backend 2026-11-23 (jonli tuzatishlar): `GET /calls/invited` qatorida
// `ringing` / `ring_started_at` / `ring_expires_at` — `ringing: false` bo'lsa
// qayta jiringlatilmaydi; CallSessionOut'da `recording_mode`,
// `recording_stopped_by_user_id`, `consent_required_user_ids`.

Map<String, dynamic> _row({Object? ringing}) => {
  'room_id': 'r1',
  'call_id': 'c1',
  'call_type': 'audio',
  'status': 'invited',
  'call_status': 'active',
  'caller_user_id': 'u2',
  'invited_at': '2026-11-23T10:00:00Z',
  'ring_started_at': '2026-11-23T10:00:00Z',
  'ring_expires_at': '2026-11-23T10:01:00Z',
  'ringing': ?ringing,
};

void main() {
  test('invited: ringing false → not pending (no re-ring); true or absent (old answer) → pending', () {
    final on = InvitedCall.fromJson(_row(ringing: true));
    expect(on.isPending, isTrue);
    expect(on.ringStartedAt, DateTime.utc(2026, 11, 23, 10));
    expect(on.ringExpiresAt, DateTime.utc(2026, 11, 23, 10, 1));
    expect(InvitedCall.fromJson(_row(ringing: false)).isPending, isFalse);
    final old = InvitedCall.fromJson(_row());
    expect(old.ringing, isNull);
    expect(old.isPending, isTrue);
    expect(InvitedCall.fromJson(_row(ringing: 'yes')).ringing, isNull, reason: 'faqat bool');
  });

  test('CallSessionOut: recording mode, who stopped it and who must consent', () {
    final info = CallInfo.fromJson({
      'id': 'c1',
      'room_id': 'r1',
      'status': 'active',
      'recording_status': 'stopped',
      'recording_mode': 'LOCAL_AUDIO',
      'recording_started_by_user_id': 'u1',
      'recording_stopped_by_user_id': 'u1',
      'consent_required_user_ids': ['c9', '', 'c9', 7],
    });
    final r = info.recording;
    expect(r.mode, 'local_audio');
    expect(r.isLocalOnly, isTrue);
    expect(r.stoppedByUserId, 'u1');
    expect(r.consentRequiredUserIds, ['c9', '7']);
    expect(CallRecordingState.fromCall(const {'recording_mode': 'server'}).isLocalOnly, isFalse);
    expect(
      CallRecordingState.fromCall(const {'recording_mode': 'server'}),
      isNot(CallRecordingState.fromCall(const {'recording_mode': 'local_audio'})),
    );
  });

  test('events: call.recording_requested carries consent_required_user_ids; stopped carries who stopped', () {
    final req = RecServerEvent.parse({
      'event': 'call.recording_requested',
      'room_id': 'r1',
      'call_id': 'c1',
      'requested_by_user_id': 'u1',
      'call': {
        'consent_required_user_ids': ['c9'],
      },
    });
    expect((req! as RecRequested).consentRequiredUserIds, ['c9']);
    final stopped = RecServerEvent.parse({
      'event': 'call.recording_stopped',
      'room_id': 'r1',
      'call_id': 'c1',
      'stopped_by_user_id': 'host',
      'recording_status': 'stopped',
      'call': {'recording_started_by_user_id': 'u1'},
    });
    final s = stopped! as RecStopped;
    expect(s.userId, 'u1', reason: 'kimning yozuvi — belgi shu bo\'yicha olib tashlanadi');
    expect(s.stoppedById, 'host');
  });
}
