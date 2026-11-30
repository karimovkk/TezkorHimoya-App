import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_note_platform.dart';

/// Soxta ovoz ko'prigi: native qism o'rnida — hamma chaqiruv yoziladi,
/// javoblar test boshqaradi. Yozuv fayli haqiqatan yaratiladi (o'chirilishini
/// tekshirish uchun).
class FakeVoicePlatform implements VoiceNotePlatform {
  VoiceMicPermission permission = VoiceMicPermission.granted;

  /// `requestMicPermission` javobi.
  VoiceMicPermission requestAnswer = VoiceMicPermission.granted;

  /// Berilsa, `startRecording` shu kod bilan tushadi.
  String? startError;

  /// Yozilgan vaqt (har `recordingStatus` da [step] qo'shiladi, yozilayotgan bo'lsa).
  Duration elapsed = Duration.zero;
  Duration step = const Duration(milliseconds: 100);
  double level = 0.6;

  /// false — tizim yozuvni to'xtatgan (masalan, GSM qo'ng'iroq).
  bool systemRecording = true;
  bool recording = false;
  String? path;

  /// `stopRecording` beradigan davomiylik (null — [elapsed]).
  Duration? stopDuration;

  /// true — `stopRecording` hech narsa qaytarmaydi.
  bool stopEmpty = false;

  final calls = <String>[];
  final played = <({double rate, bool keepSession})>[];
  final seeks = <Duration>[];
  final rates = <double>[];
  final loaded = <Uint8List>[];
  final loadHints = <String>[];
  int settingsOpened = 0;

  /// Pleer holati.
  Duration playerDuration = const Duration(seconds: 42);
  Duration position = Duration.zero;
  bool playing = false;
  bool completed = false;
  bool hasPlayer = false;

  /// Berilsa, `load` shu kod bilan tushadi.
  String? loadError;

  /// `probe` javobi.
  Duration? probeDuration = const Duration(seconds: 42);

  @override
  Future<VoiceMicPermission> micPermission() async {
    calls.add('micPermission');
    return permission;
  }

  @override
  Future<VoiceMicPermission> requestMicPermission() async {
    calls.add('requestMicPermission');
    permission = requestAnswer;
    return requestAnswer;
  }

  @override
  Future<void> startRecording(String path) async {
    calls.add('startRecording');
    final e = startError;
    if (e != null) throw VoiceNoteException(e);
    this.path = path;
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(List<int>.filled(2048, 7));
    recording = true;
    elapsed = Duration.zero;
  }

  @override
  Future<void> pauseRecording() async {
    calls.add('pauseRecording');
    recording = false;
  }

  @override
  Future<void> resumeRecording() async {
    calls.add('resumeRecording');
    recording = true;
    systemRecording = true;
  }

  @override
  Future<VoiceRecStatus> recordingStatus() async {
    calls.add('recordingStatus');
    if (recording && systemRecording) elapsed += step;
    return VoiceRecStatus(elapsed: elapsed, level: level, recording: recording && systemRecording);
  }

  @override
  Future<VoiceRecResult?> stopRecording() async {
    calls.add('stopRecording');
    recording = false;
    final p = path;
    if (p == null || stopEmpty) return null;
    return VoiceRecResult(path: p, duration: stopDuration ?? elapsed);
  }

  @override
  Future<void> cancelRecording() async {
    calls.add('cancelRecording');
    recording = false;
    final p = path;
    if (p != null && File(p).existsSync()) File(p).deleteSync();
  }

  @override
  Future<Duration?> probe(Uint8List bytes, {String hint = ''}) async {
    calls.add('probe');
    return probeDuration;
  }

  @override
  Future<Duration> load(Uint8List bytes, {String hint = ''}) async {
    calls.add('load');
    final e = loadError;
    if (e != null) throw VoiceNoteException(e);
    loaded.add(bytes);
    loadHints.add(hint);
    hasPlayer = true;
    position = Duration.zero;
    completed = false;
    playing = false;
    return playerDuration;
  }

  @override
  Future<void> play({double rate = 1, bool keepSession = false}) async {
    calls.add('play');
    played.add((rate: rate, keepSession: keepSession));
    playing = true;
    completed = false;
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    playing = false;
  }

  @override
  Future<void> seek(Duration to) async {
    calls.add('seek');
    seeks.add(to);
    position = to;
  }

  @override
  Future<void> setRate(double rate) async {
    calls.add('setRate');
    rates.add(rate);
  }

  @override
  Future<VoicePlayStatus?> playStatus() async {
    calls.add('playStatus');
    if (!hasPlayer) return null;
    if (playing) {
      position += const Duration(milliseconds: 120);
      if (position >= playerDuration) {
        position = Duration.zero;
        playing = false;
        completed = true;
      }
    }
    return VoicePlayStatus(position: position, duration: playerDuration, playing: playing, completed: completed);
  }

  @override
  Future<void> release() async {
    calls.add('release');
    hasPlayer = false;
    playing = false;
  }

  @override
  Future<bool> openSettings() async {
    settingsOpened++;
    return true;
  }

  int count(String method) => calls.where((c) => c == method).length;
}

/// Faol qo'ng'iroq (yozish taqiqlangani tekshirish uchun).
class FakeActiveCall extends ActiveCallController {
  FakeActiveCall([this.initial]);

  final ActiveCall? initial;

  @override
  ActiveCall? build() => initial;

  void set(ActiveCall? call) => state = call;
}

ActiveCall fakeCall() => ActiveCall(
  id: 1,
  session: CallSession.fromJson({
    'id': 'call-1',
    'room_id': 'r1',
    'call_type': 'audio',
    'token': 't',
    'url': 'wss://x',
  }),
);

/// Kirgan foydalanuvchi (hisob almashishini tekshirish uchun [switchTo]).
class VoiceTestSession extends SessionController {
  @override
  SessionState build() => _of('me');

  static SessionState _of(String id) =>
      SessionState(status: AuthStatus.signedIn, user: AppUser.fromJson({'id': id, 'role': 'client'}));

  void switchTo(String id) => state = _of(id);
}

/// Soxta ko'prik, sessiya va (ixtiyoriy) qo'ng'iroq bilan provayderlar.
List<Override> voiceOverrides(FakeVoicePlatform platform, {FakeActiveCall Function()? call}) => [
  voiceNotePlatformProvider.overrideWithValue(platform),
  activeCallProvider.overrideWith(call ?? FakeActiveCall.new),
  sessionProvider.overrideWith(VoiceTestSession.new),
];
