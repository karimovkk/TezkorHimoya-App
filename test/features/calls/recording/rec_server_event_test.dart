import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_hooks.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_server_event.dart';

void main() {
  test('recording_requested: user id fallbacks, mode and name, top level or nested', () {
    final a =
        RecServerEvent.parse({'event': 'call.recording_requested', 'recording_requested_by_user_id': 'u1'})!
            as RecRequested;
    expect(a.userId, 'u1');
    expect(a.mode, 'audio');
    final b =
        RecServerEvent.parse({
              'event': 'call.recording_requested',
              'payload': {'requested_by_user_id': 'u2', 'mode': 'screen', 'name': 'Aziz'},
            })!
            as RecRequested;
    expect(b.userId, 'u2');
    expect(b.mode, 'screen');
    expect(b.name, 'Aziz');
    final c = RecServerEvent.parse({
      'type': 'call.recording_requested',
      'data': {'user_id': 'u3'},
    });
    expect((c! as RecRequested).userId, 'u3');
    expect(RecServerEvent.parse({'event': 'call.recording_requested'}), isNull);
  });

  test('permission_updated: allowed from three keys; requester and approver ids', () {
    RecPermissionUpdated p(Map<String, dynamic> m) =>
        RecServerEvent.parse({'event': 'call.recording_permission_updated', ...m})! as RecPermissionUpdated;
    expect(p({'allowed': true}).allowed, isTrue);
    expect(p({'recording_status': 'allowed'}).allowed, isTrue);
    expect(p({'status': 'ALLOWED'}).allowed, isTrue);
    expect(p({'allowed': 'true'}).allowed, isFalse, reason: 'web: allowed === true');
    expect(p({'status': 'denied'}).allowed, isFalse);
    final full = p({
      'recording': {'recording_requested_by_user_id': 'c1', 'recording_allowed_by_user_id': 's1', 'allowed': true},
    });
    expect(full.allowed, isTrue);
    expect(full.requesterId, 'c1');
    expect(full.allowedById, 's1');
    final fallback = p({
      'call': {'requested_by_user_id': 'c2', 'user_id': 's2'},
    });
    expect(fallback.requesterId, 'c2');
    expect(fallback.allowedById, 's2');
  });

  test('recording_started: started-by or user id', () {
    expect(
      (RecServerEvent.parse({'event': 'call.recording_started', 'recording_started_by_user_id': 's1'})! as RecStarted)
          .userId,
      's1',
    );
    expect(
      (RecServerEvent.parse({
                'event': 'call.recording_started',
                'data': {'user_id': 's2'},
              })!
              as RecStarted)
          .userId,
      's2',
    );
    expect(RecServerEvent.parse({'event': 'call.recording_started'}), isNull);
    expect(RecServerEvent.parse({'event': 'call.participant_joined', 'user_id': 'x'}), isNull);
  });

  test('belongsTo filters by room and call like CallController._onCallEvent', () {
    bool b(Map<String, dynamic> m) => RecServerEvent.belongsTo(m, roomId: 'r1', callId: 'c1');
    expect(b({'room_id': 'r1', 'call_id': 'c1'}), isTrue);
    expect(b({'room_id': 'r2', 'call_id': 'c1'}), isFalse);
    expect(b({'call_id': 'c9'}), isFalse);
    expect(
      b({
        'call': {'id': 'c1', 'room_id': 'r1'},
      }),
      isTrue,
    );
    expect(
      b({
        'call': {'id': 'c2'},
      }),
      isFalse,
    );
    expect(
      b({
        'payload': {'room_id': 'r1'},
      }),
      isTrue,
    );
    // A frame from the call's own signal socket carries no ids.
    expect(b({'event': 'call.recording_started'}), isTrue);
    expect(
      RecServerEvent.belongsTo({'event': 'x'}, roomId: 'r1', callId: 'c1', requireIds: true),
      isFalse,
      reason: 'user socket frames must name the call',
    );
  });

  test('consent_updated and stopped (MOBILE §7.2): existing keys only, nothing invented', () {
    final consent = RecServerEvent.parse({
      'event': 'call.recording_consent_updated',
      'room_id': 'r1',
      'call_id': 'c1',
      'call': {'id': 'c1', 'recording_status': 'requested'},
    });
    expect(consent, isA<RecConsentUpdated>());
    expect((consent! as RecConsentUpdated).userId, '');
    expect(
      (RecServerEvent.parse({'event': 'call.recording_consent_updated', 'user_id': 'cA'})! as RecConsentUpdated).userId,
      'cA',
    );

    final stopped = RecServerEvent.parse({
      'event': 'call.recording_stopped',
      'call': {'id': 'c1', 'recording_started_by_user_id': 's1', 'recording_status': 'stopped'},
    });
    expect((stopped! as RecStopped).userId, 's1');
    expect((RecServerEvent.parse({'event': 'call.recording_stopped'})! as RecStopped).userId, '');
  });

  test('the allow-list holds the five events (and the hooks use the same list)', () {
    expect(RecServerEvent.events, {
      'call.recording_requested',
      'call.recording_permission_updated',
      'call.recording_started',
      'call.recording_consent_updated',
      'call.recording_stopped',
    });
    expect(RecHooks.serverEvents, RecServerEvent.events);
    expect(RecServerEvent.events.every(RecHooks.isRecordingEvent), isTrue);
  });
}
