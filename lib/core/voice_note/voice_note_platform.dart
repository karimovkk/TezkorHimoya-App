import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mikrofon ruxsati.
enum VoiceMicPermission { granted, denied, undetermined }

/// Native ko'prik xatosi. [code]:
/// - `permission_denied` — mikrofonga ruxsat yo'q;
/// - `in_call` — qo'ng'iroq ovozi ishlayapti (yozilmaydi);
/// - `busy` — yozuv allaqachon ketmoqda;
/// - `unavailable` — ko'prik yo'q (simulyator, test, eski tizim);
/// - `failed` — yozib yoki o'ynatib bo'lmadi.
class VoiceNoteException implements Exception {
  const VoiceNoteException(this.code);

  final String code;

  bool get permission => code == 'permission_denied';
  bool get inCall => code == 'in_call';

  @override
  String toString() => 'VoiceNoteException($code)';
}

/// Yozuv holati (native qism har so'rovda beradi).
class VoiceRecStatus {
  const VoiceRecStatus({required this.elapsed, required this.level, this.recording = true});

  /// Yozilgan vaqt (pauzalarsiz).
  final Duration elapsed;

  /// Joriy ovoz balandligi 0..1 (to'lqin uchun).
  final double level;

  /// false — tizim yozuvni to'xtatgan (masalan, GSM qo'ng'iroq) yoki pauzada.
  final bool recording;
}

/// Tugagan yozuv: fayl va davomiyligi.
class VoiceRecResult {
  const VoiceRecResult({required this.path, required this.duration});

  final String path;
  final Duration duration;
}

/// Pleer holati.
class VoicePlayStatus {
  const VoicePlayStatus({
    required this.position,
    required this.duration,
    required this.playing,
    this.completed = false,
  });

  final Duration position;
  final Duration duration;
  final bool playing;

  /// Oxirigacha eshitildi (pleer o'zi to'xtadi).
  final bool completed;
}

/// Ovozli xabar ko'prigi: yozish (AAC `.m4a`, 44,1 kHz mono, ~64 kbit/s) va
/// tinglash (bir vaqtda bitta pleer). Kanal — `tezkor/voice_note`:
/// iOS `VoiceNoteBridge.swift` (AVAudioRecorder / AVAudioPlayer), Android
/// `VoiceNotePlugin.kt` (MediaRecorder / MediaPlayer).
///
/// Ovoz baytlari pleerga xotiradan beriladi — xabar ovozi diskka yozilmaydi.
/// Testlarda [voiceNotePlatformProvider] soxtasi bilan almashtiriladi.
abstract class VoiceNotePlatform {
  Future<VoiceMicPermission> micPermission();

  /// Tizim oynasi bilan so'raydi (bir marta; rad etilgan bo'lsa — darhol denied).
  Future<VoiceMicPermission> requestMicPermission();

  /// [path] ga yozishni boshlaydi. Xato — [VoiceNoteException].
  Future<void> startRecording(String path);

  Future<void> pauseRecording();

  Future<void> resumeRecording();

  Future<VoiceRecStatus> recordingStatus();

  /// Yozuvni yakunlaydi. null — hech narsa yozilmadi (fayl o'chirildi).
  Future<VoiceRecResult?> stopRecording();

  /// Yozuvni to'xtatib, faylini o'chiradi.
  Future<void> cancelRecording();

  /// Ovoz davomiyligi (pleersiz). null — o'qib bo'lmadi.
  Future<Duration?> probe(Uint8List bytes, {String hint = ''});

  /// Pleerga ovozni yuklaydi (avvalgisi bo'shatiladi). Qaytaradi: davomiylik.
  Future<Duration> load(Uint8List bytes, {String hint = ''});

  /// [rate] — 1 / 1,5 / 2. [keepSession] — qo'ng'iroq ketmoqda: iPhone'da ovoz
  /// sessiyasiga tegilmaydi (qo'ng'iroq yo'li orqali eshitiladi).
  Future<void> play({double rate = 1, bool keepSession = false});

  Future<void> pause();

  Future<void> seek(Duration to);

  Future<void> setRate(double rate);

  /// null — pleer yo'q.
  Future<VoicePlayStatus?> playStatus();

  Future<void> release();

  /// Ilovaning tizim sozlamalari (mikrofon ruxsatini yoqish uchun).
  Future<bool> openSettings();
}

final voiceNotePlatformProvider = Provider<VoiceNotePlatform>((ref) => MethodChannelVoiceNotePlatform());

/// Haqiqiy telefon: kanal `tezkor/voice_note`. Widget testlarida
/// (`FLUTTER_TEST`) kanal chaqirilmaydi — `unavailable`.
class MethodChannelVoiceNotePlatform implements VoiceNotePlatform {
  MethodChannelVoiceNotePlatform({MethodChannel? channel, bool? testEnvironment})
    : _channel = channel ?? const MethodChannel('tezkor/voice_note'),
      _test = testEnvironment ?? Platform.environment.containsKey('FLUTTER_TEST');

  final MethodChannel _channel;
  final bool _test;

  Future<T?> _call<T>(String method, [Map<String, Object?>? args]) async {
    if (_test) throw const VoiceNoteException('unavailable');
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on PlatformException catch (e) {
      throw VoiceNoteException(e.code);
    } on MissingPluginException {
      throw const VoiceNoteException('unavailable');
    }
  }

  static VoiceMicPermission _permission(Object? raw) => switch (raw) {
    'granted' => VoiceMicPermission.granted,
    'undetermined' => VoiceMicPermission.undetermined,
    _ => VoiceMicPermission.denied,
  };

  static Duration _ms(Object? v) => Duration(milliseconds: v is num ? v.round() : 0);

  @override
  Future<VoiceMicPermission> micPermission() async => _permission(await _call<String>('micPermission'));

  @override
  Future<VoiceMicPermission> requestMicPermission() async => _permission(await _call<String>('requestMicPermission'));

  @override
  Future<void> startRecording(String path) => _call<void>('startRecording', {'path': path});

  @override
  Future<void> pauseRecording() => _call<void>('pauseRecording');

  @override
  Future<void> resumeRecording() => _call<void>('resumeRecording');

  @override
  Future<VoiceRecStatus> recordingStatus() async {
    final m = await _call<Map<Object?, Object?>>('recordingStatus') ?? const {};
    final level = m['level'];
    return VoiceRecStatus(
      elapsed: _ms(m['elapsedMs']),
      level: level is num ? level.toDouble().clamp(0, 1).toDouble() : 0,
      recording: m['recording'] != false,
    );
  }

  @override
  Future<VoiceRecResult?> stopRecording() async {
    final m = await _call<Map<Object?, Object?>>('stopRecording');
    final path = m?['path'];
    if (path is! String || path.isEmpty) return null;
    return VoiceRecResult(path: path, duration: _ms(m?['durationMs']));
  }

  @override
  Future<void> cancelRecording() => _call<void>('cancelRecording');

  @override
  Future<Duration?> probe(Uint8List bytes, {String hint = ''}) async {
    final ms = await _call<num>('probe', {'bytes': bytes, 'hint': hint});
    return ms == null || ms <= 0 ? null : _ms(ms);
  }

  @override
  Future<Duration> load(Uint8List bytes, {String hint = ''}) async =>
      _ms(await _call<num>('load', {'bytes': bytes, 'hint': hint}));

  @override
  Future<void> play({double rate = 1, bool keepSession = false}) =>
      _call<void>('play', {'rate': rate, 'keepSession': keepSession});

  @override
  Future<void> pause() => _call<void>('pause');

  @override
  Future<void> seek(Duration to) => _call<void>('seek', {'ms': to.inMilliseconds});

  @override
  Future<void> setRate(double rate) => _call<void>('setRate', {'rate': rate});

  @override
  Future<VoicePlayStatus?> playStatus() async {
    final m = await _call<Map<Object?, Object?>>('playStatus');
    if (m == null) return null;
    return VoicePlayStatus(
      position: _ms(m['positionMs']),
      duration: _ms(m['durationMs']),
      playing: m['playing'] == true,
      completed: m['completed'] == true,
    );
  }

  @override
  Future<void> release() => _call<void>('release');

  @override
  Future<bool> openSettings() async {
    try {
      return await _call<bool>('openSettings') ?? false;
    } on VoiceNoteException {
      return false;
    }
  }
}
