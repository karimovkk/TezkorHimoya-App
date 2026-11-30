import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:tezkor_himoya_app/core/voice_text/voice_lang.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_engine.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_failure.dart';

/// Ovozli xabar → matn: native qism — kanal `tezkor/voice_text`
/// (`ios/Runner/VoiceTextBridge.swift`; Android'da yo'q — u yerda tugma
/// faqat Tezkor Himoya o'giradigan tillar uchun chiziladi: o'zbekcha va ruscha,
/// backend STT 2026-11-23).
///
/// Dart → native:
/// - `capabilities` → `{engine: analyzer|legacy|none, langs: {uz, ru, en: ready|download|setup|unsupported}}`;
/// - `transcribe {id, path, lang}` → `{text, confidence, seconds}`;
/// - `cancel {id}`; `openSettings` → bool.
///
/// Native → Dart: `progress {id, phase: model|audio, fraction}`, `partial {id, text}`.
/// Xato kodlari — [VoiceTextFailure]; native qism yo'q (ro'yxatdan
/// o'tmagan) — [VoiceTextFailure.unavailable] va `engine: none`.
///
/// Kanaldan faqat vaqtinchalik fayl yo'li o'tadi; ovoz, matn va yo'l hech
/// qayerda log qilinmaydi.
class VoiceTextChannel implements VoiceTextEngine {
  VoiceTextChannel({MethodChannel? channel, bool? enabled})
    : _channel = channel ?? const MethodChannel('tezkor/voice_text'),
      _enabled = enabled ?? _platformDefault;

  /// iOS 26+ ilovasi (widget testlarida — o'chiq). Versiyani o'qib
  /// bo'lmasa — native javobi ([capabilities]) hal qiladi.
  static bool get _platformDefault {
    if (kIsWeb || !Platform.isIOS || Platform.environment.containsKey('FLUTTER_TEST')) return false;
    final major = iosMajorVersion(Platform.operatingSystemVersion);
    return major == null || major >= 26;
  }

  /// `Platform.operatingSystemVersion` dan (iOS: "Version 26.1 (Build 23B85)") asosiy raqam.
  @visibleForTesting
  static int? iosMajorVersion(String raw) => int.tryParse(RegExp(r'(\d+)(?:\.\d+)*').firstMatch(raw)?.group(1) ?? '');

  final MethodChannel _channel;
  final bool _enabled;
  final _jobs = <int, StreamController<VoiceTextEvent>>{};
  bool _listening = false;

  @override
  bool get supported => _enabled;

  @override
  Future<VoiceTextCaps> capabilities() async {
    if (!_enabled) return VoiceTextCaps.none;
    try {
      return VoiceTextCaps.fromNative(await _channel.invokeMethod<Object?>('capabilities'));
    } on MissingPluginException {
      return VoiceTextCaps.none;
    } on PlatformException {
      return VoiceTextCaps.none;
    }
  }

  @override
  Stream<VoiceTextEvent> transcribe({required int id, required String path, required VoiceLang lang}) {
    final controller = StreamController<VoiceTextEvent>();
    if (!_enabled) {
      controller
        ..addError(const VoiceTextException(VoiceTextFailure.unavailable))
        ..close();
      return controller.stream;
    }
    _listen();
    _jobs[id] = controller;
    unawaited(() async {
      try {
        final raw = await _channel.invokeMethod<Object?>('transcribe', {'id': id, 'path': path, 'lang': lang.code});
        controller.add(doneOf(raw));
      } on PlatformException catch (e) {
        controller.addError(VoiceTextException(VoiceTextFailure.fromCode(e.code)));
      } on MissingPluginException {
        controller.addError(const VoiceTextException(VoiceTextFailure.unavailable));
      } finally {
        _jobs.remove(id);
        await controller.close();
      }
    }());
    return controller.stream;
  }

  /// `transcribe` javobidan; matn bo'sh — [VoiceTextFailure.empty].
  @visibleForTesting
  static VoiceTextFinished doneOf(Object? raw) {
    final map = raw is Map ? raw : const {};
    final text = (map['text'] is String ? map['text'] as String : '').trim();
    if (text.isEmpty) throw PlatformException(code: VoiceTextFailure.empty.code);
    final confidence = map['confidence'];
    final seconds = map['seconds'];
    return VoiceTextFinished(
      text: text,
      confidence: confidence is num && confidence.isFinite ? confidence.toDouble().clamp(-1, 1) : -1,
      seconds: seconds is num && seconds.isFinite && seconds >= 0 ? seconds.toDouble() : 0,
    );
  }

  /// Native hodisasini oqimga aylantiradi (noma'lum id yoki shakl — e'tiborsiz).
  @visibleForTesting
  static VoiceTextEvent? eventOf(String method, Object? args) {
    if (args is! Map) return null;
    switch (method) {
      case 'progress':
        final phase = args['phase'] == 'model' ? VoiceTextPhase.model : VoiceTextPhase.audio;
        final raw = args['fraction'];
        final fraction = raw is num && raw.isFinite ? raw.toDouble().clamp(0.0, 1.0) : null;
        return VoiceTextProgress(phase, fraction);
      case 'partial':
        final text = args['text'];
        return text is String ? VoiceTextPartial(text) : null;
    }
    return null;
  }

  void _listen() {
    if (_listening) return;
    _listening = true;
    _channel.setMethodCallHandler((call) async {
      final args = call.arguments;
      final id = args is Map ? args['id'] : null;
      final job = id is int ? _jobs[id] : null;
      if (job == null || job.isClosed) return;
      final event = eventOf(call.method, args);
      if (event != null) job.add(event);
    });
  }

  @override
  Future<void> cancel(int id) async {
    if (!_enabled) return;
    try {
      await _channel.invokeMethod<void>('cancel', {'id': id});
    } on MissingPluginException {
      // Native qism yo'q — to'xtatadigan narsa ham yo'q.
    } on PlatformException {
      // Ish allaqachon tugagan.
    }
  }

  @override
  Future<bool> openSettings() async {
    if (!_enabled) return false;
    try {
      return await _channel.invokeMethod<bool>('openSettings') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
