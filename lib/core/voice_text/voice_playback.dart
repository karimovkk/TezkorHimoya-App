import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';

import 'audio_sniff.dart';
import 'opus_caf_remux.dart';

/// iPhone'da ovozli xabarni tinglash: Chrome/Edge (WebM) va Firefox (Ogg)
/// yuborgan ovozni iOS tizim ilovasi umuman o'ynata olmaydi (AVFoundation
/// WebM'ni tanimaydi) — o'sha Opus ovoz CAF qutisiga ko'chiriladi (qayta
/// kodlanmaydi) va `.caf` sifatida ochiladi. Boshqa tizimda, boshqa formatda
/// yoki ko'chirib bo'lmasa — asl fayl o'zgarishsiz.
///
/// Haqiqiy iPhone'da tekshirilgach (QuickLook `.caf` ni o'ynatadi) yoqiq
/// qoladi; o'tmasa — `--dart-define=VOICE_PLAYBACK_REMUX=false`.
Future<DownloadedFile> voicePlayableOnIos(DownloadedFile file, {String fallbackName = ''}) async {
  if (!VoicePlayback.enabled) return file;
  return voicePlayableCopy(file, fallbackName: fallbackName);
}

abstract final class VoicePlayback {
  static const remux = bool.fromEnvironment('VOICE_PLAYBACK_REMUX', defaultValue: true);

  static bool get enabled => remux && !kIsWeb && Platform.isIOS;
}

/// [voicePlayableOnIos] ning tizimga bog'liq bo'lmagan qismi (testlar uchun).
@visibleForTesting
Future<DownloadedFile> voicePlayableCopy(
  DownloadedFile file, {
  String fallbackName = '',
  Future<Uint8List> Function(Uint8List)? remux,
}) async {
  final bytes = file.bytes is Uint8List ? file.bytes as Uint8List : Uint8List.fromList(file.bytes);
  if (!sniffAudio(bytes).needsRemux) return file;
  try {
    final caf = await (remux ?? remuxOpusToCafInBackground)(bytes);
    final name = file.fileName.isNotEmpty ? file.fileName : fallbackName;
    final base = name.replaceFirst(RegExp(r'\.[A-Za-z0-9]{1,5}$'), '').trim();
    return DownloadedFile(bytes: caf, fileName: '${base.isEmpty ? 'voice' : base}.caf', contentType: 'audio/x-caf');
  } on VoiceFormatException {
    return file;
  }
}
