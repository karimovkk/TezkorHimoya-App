import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Yozuvlar papkasining native qismi — kanal `tezkor/recordings`
/// (iOS: `ios/Runner/RecordingsBridge.swift`).
///
/// - `excludeFromBackup {path}` → bool: papka iCloud zaxirasiga kirmaydi
///   (`isExcludedFromBackup`). Faqat iOS; Android'da yozuvlar o'zi
///   `no_backup` papkasida (`recordingsRootDirectory`) — zaxiraga ham,
///   telefondan telefonga ko'chirishga ham kirmaydi, shu yerda hech narsa
///   qilinmaydi.
///
/// Native qism yo'q bo'lsa (widget testlari, ko'prik hali ulanmagan build) —
/// jim false; ombor keyingi murojaatda yana urinadi.
class RecordingsPlatform {
  RecordingsPlatform({MethodChannel? channel, bool? enabled})
    : _channel = channel ?? const MethodChannel('tezkor/recordings'),
      enabled = enabled ?? _platformDefault;

  static bool get _platformDefault => !kIsWeb && Platform.isIOS && !Platform.environment.containsKey('FLUTTER_TEST');

  final MethodChannel _channel;

  /// Native chaqiruvlar ishlaydimi (iOS ilovasi).
  final bool enabled;

  Future<bool> excludeFromBackup(String path) async {
    if (!enabled || path.isEmpty) return false;
    try {
      return await _channel.invokeMethod<bool>('excludeFromBackup', {'path': path}) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

final recordingsPlatformProvider = Provider<RecordingsPlatform>((ref) => RecordingsPlatform());
