// Kanal `tezkor/voice_note` (soxta native javoblar bilan): metod nomlari,
// argumentlar, javoblarni o'qish va xato kodlari.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_note_platform.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('tezkor/voice_note');
  final calls = <MethodCall>[];
  Object? Function(MethodCall) answer = (_) => null;

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return answer(call);
    });
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  final p = MethodChannelVoiceNotePlatform(testEnvironment: false);

  test('permission strings', () async {
    answer = (c) => c.method == 'micPermission' ? 'undetermined' : 'granted';
    expect(await p.micPermission(), VoiceMicPermission.undetermined);
    expect(await p.requestMicPermission(), VoiceMicPermission.granted);
    answer = (_) => 'denied';
    expect(await p.micPermission(), VoiceMicPermission.denied);
    answer = (_) => 'something-new';
    expect(await p.micPermission(), VoiceMicPermission.denied, reason: 'unknown → not allowed');
  });

  test('recording: path in, status and result out', () async {
    answer = (c) => switch (c.method) {
      'recordingStatus' => {'elapsedMs': 1500, 'level': 1.7, 'recording': true},
      'stopRecording' => {'path': '/tmp/voice_notes/voice-1.m4a', 'durationMs': 4200},
      _ => null,
    };
    await p.startRecording('/tmp/voice_notes/voice-1.m4a');
    expect(calls.last.method, 'startRecording');
    expect(calls.last.arguments, {'path': '/tmp/voice_notes/voice-1.m4a'});
    final s = await p.recordingStatus();
    expect(s.elapsed, const Duration(milliseconds: 1500));
    expect(s.level, 1.0, reason: 'clamped');
    expect(s.recording, isTrue);
    final r = await p.stopRecording();
    expect(r?.path, '/tmp/voice_notes/voice-1.m4a');
    expect(r?.duration, const Duration(milliseconds: 4200));
    answer = (_) => null;
    expect(await p.stopRecording(), isNull);
  });

  test('player: bytes and hint, rate and keepSession, seek in ms, status', () async {
    final bytes = Uint8List.fromList([9, 8, 7]);
    answer = (c) => switch (c.method) {
      'load' => 42000,
      'probe' => 0,
      'playStatus' => {'positionMs': 1200, 'durationMs': 42000, 'playing': true, 'completed': false},
      _ => null,
    };
    expect(await p.load(bytes, hint: 'm4a'), const Duration(seconds: 42));
    expect((calls.last.arguments as Map)['bytes'], bytes);
    expect((calls.last.arguments as Map)['hint'], 'm4a');
    expect(await p.probe(bytes), isNull, reason: '0 ms means unknown');
    await p.play(rate: 1.5, keepSession: true);
    expect(calls.last.arguments, {'rate': 1.5, 'keepSession': true});
    await p.seek(const Duration(seconds: 3));
    expect(calls.last.arguments, {'ms': 3000});
    final s = await p.playStatus();
    expect(s?.position, const Duration(milliseconds: 1200));
    expect(s?.playing, isTrue);
    answer = (_) => null;
    expect(await p.playStatus(), isNull);
  });

  test('native errors keep their code; a missing bridge is "unavailable"', () async {
    answer = (_) => throw PlatformException(code: 'in_call');
    await expectLater(
      p.startRecording('/x'),
      throwsA(isA<VoiceNoteException>().having((e) => e.inCall, 'inCall', true)),
    );
    answer = (_) => throw PlatformException(code: 'permission_denied');
    await expectLater(
      p.startRecording('/x'),
      throwsA(isA<VoiceNoteException>().having((e) => e.permission, 'permission', true)),
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
    await expectLater(p.pause(), throwsA(isA<VoiceNoteException>().having((e) => e.code, 'code', 'unavailable')));
    expect(await p.openSettings(), isFalse);
  });

  test('widget tests (FLUTTER_TEST): the channel is never called', () async {
    final quiet = MethodChannelVoiceNotePlatform(testEnvironment: true);
    await expectLater(quiet.micPermission(), throwsA(isA<VoiceNoteException>()));
    expect(calls, isEmpty);
  });
}
