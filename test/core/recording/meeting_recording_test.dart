import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recording.dart';

void main() {
  test('fromJson reads the snake_case sidecar', () {
    final r = MeetingRecording.fromJson({
      'id': '20261121-051500-a3f9',
      'file_name': '20261121-051500-a3f9.wav',
      'created_at': '2026-11-21T05:15:00.000Z',
      'duration_ms': 61500,
      'size_bytes': 1968044,
      'title': ' Pasport ishi ',
      'status': 'recovered',
      'sample_rate': 16000,
      'mime': 'audio/wav',
      'room_id': 'r1',
      'call_id': 'c1',
      'consent_by': ['Aziz', ' ', 'Malika'],
      'notified': ['Web mijoz'],
      'recorder_role': 'client',
    });
    expect(r.id, '20261121-051500-a3f9');
    expect(r.fileName, '20261121-051500-a3f9.wav');
    expect(r.createdAt, DateTime.utc(2026, 11, 21, 5, 15));
    expect(r.durationMs, 61500);
    expect(r.sizeBytes, 1968044);
    expect(r.title, 'Pasport ishi');
    expect(r.status, RecordingStatus.recovered);
    expect(r.recovered, isTrue);
    expect(r.roomId, 'r1');
    expect(r.callId, 'c1');
    expect(r.consentBy, ['Aziz', 'Malika']);
    expect(r.notified, ['Web mijoz']);
    expect(r.role, RecorderRole.client);
  });

  test('fromJson falls back to camelCase keys and safe defaults', () {
    final r = MeetingRecording.fromJson({
      'recordingId': 'x1',
      'createdAt': 1763702100000,
      'durationMs': '1200',
      'sizeBytes': 40,
      'consentBy': ['A'],
      'notifiedOnly': ['B'],
      'recorderRole': 'seller',
      'status': 'strange',
    });
    expect(r.id, 'x1');
    expect(r.fileName, 'x1.wav');
    expect(r.createdAt.isUtc, isTrue);
    expect(r.durationMs, 1200);
    expect(r.status, RecordingStatus.ready);
    expect(r.sampleRate, 16000);
    expect(r.mime, 'audio/wav');
    expect(r.consentBy, ['A']);
    expect(r.notified, ['B']);
    expect(r.role, RecorderRole.seller);
    expect(r.roomId, isNull);

    final empty = MeetingRecording.fromJson(const {});
    expect(empty.id, '');
    expect(empty.fileName, '');
    expect(empty.createdAt, DateTime.fromMillisecondsSinceEpoch(0, isUtc: true));
  });

  test('toJson → fromJson round trip; absent ids are not written', () {
    final r = MeetingRecording(
      id: 'a',
      fileName: 'a.wav',
      createdAt: DateTime.utc(2026, 1, 2, 3, 4, 5),
      durationMs: 5,
      sizeBytes: 9,
      title: 'T',
      status: RecordingStatus.recording,
      consentBy: const ['X'],
      role: RecorderRole.client,
    );
    final j = r.toJson();
    expect(j.containsKey('room_id'), isFalse);
    expect(j['status'], 'recording');
    final back = MeetingRecording.fromJson(j);
    expect(back.toJson(), j);
    expect(r.copyWith(status: RecordingStatus.ready, durationMs: 7).toJson()['duration_ms'], 7);
  });
}
