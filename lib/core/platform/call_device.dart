import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';

/// Davom etayotgan qo'ng'iroqning telefonga ko'rsatiladigan holati
/// (Android'dagi doimiy bildirishnoma va uning taymeri).
@immutable
class CallDeviceInfo {
  const CallDeviceInfo({required this.title, required this.video, required this.muted, this.startedAt});

  /// Faqat suhbatdoshning ismi ('' — native o'z matnini qo'yadi:
  /// "Qo'ng'iroq"). Xizmat nomi, telefon raqami va boshqa ma'lumot yo'q.
  final String title;

  /// Video qo'ng'iroq (ekran yoniq turadi).
  final bool video;

  /// Mikrofonim o'chiq (bildirishnomadagi tugma "Ovozni yoqish" bo'ladi).
  final bool muted;

  /// Suhbat boshlangan payt (taymer shundan sanaladi). null — hali yo'q:
  /// chaqiruvchi hali kutmoqda, taymer ko'rsatilmaydi.
  final DateTime? startedAt;

  /// Kanal argumentlari: `{title, video, startedAtMs, muted}`.
  Map<String, Object?> toArgs() => {
    'title': title,
    'video': video,
    'startedAtMs': startedAt?.millisecondsSinceEpoch,
    'muted': muted,
  };

  @override
  bool operator ==(Object other) =>
      other is CallDeviceInfo &&
      other.title == title &&
      other.video == video &&
      other.muted == muted &&
      other.startedAt == startedAt;

  @override
  int get hashCode => Object.hash(title, video, muted, startedAt);
}

/// Telefondagi bildirishnoma tugmasi (native → Dart).
enum CallDeviceAction {
  /// "Ovozni o'chirish" / "Ovozni yoqish".
  mute,

  /// "Tugatish".
  end,
}

/// Qo'ng'iroqning telefon tomoni — kanal `tezkor/call_device`.
///
/// Native qismi: Android `calls/CallDevicePlugin.kt` (doimiy bildirishnoma va
/// `foregroundServiceType=microphone` xizmati — `CallForegroundService.kt`,
/// `FLAG_KEEP_SCREEN_ON`, `PROXIMITY_SCREEN_OFF_WAKE_LOCK`, ruxsatlar); iOS
/// `ios/Runner/CallDeviceBridge.swift` (`isIdleTimerDisabled`,
/// `isProximityMonitoringEnabled`; qolganlari `true`).
///
/// Dart → native:
/// - `start {title, video, startedAtMs, muted}` — qo'ng'iroq ulandi:
///   xizmat va bildirishnoma (ilova old fonda — Android talabi). `startedAtMs`
///   null bo'lishi mumkin (chaqiruvchi kutmoqda — taymersiz);
/// - `update {title, video, startedAtMs, muted}` — o'sha maydonlar o'zgardi;
/// - `stop` — qo'ng'iroq tugadi yoki uzildi: xizmat va bildirishnoma yo'qoladi;
/// - `keepScreenOn {on}` — video qo'ng'iroqda ekran o'chmasin;
/// - `proximity {on}` — audio, karnay o'chiq, quloqchin yo'q: quloqqa
///   tutganda ekran o'chadi (yonoq tugmalarni bosmasin);
/// - `ensureBluetoothPermission` → bool — Android 12+ `BLUETOOTH_CONNECT`
///   (Bluetooth quloqchin ko'rinsin);
/// - `requestNotificationPermission` → bool — Android 13+ `POST_NOTIFICATIONS`.
///
/// Native → Dart: `action {name: mute|end}` — bildirishnoma tugmasi
/// ([actions]).
///
/// Qo'ng'iroq egasi ([start] dagi `owner`, qo'ng'iroq ID'si): yangi qo'ng'iroq
/// boshlangach eski qo'ng'iroqning kech kelgan `update`/`stop` lari jim
/// tashlanadi (yangisining xizmatini to'xtatib qo'ymasin).
///
/// Xatolar ([PlatformException], [MissingPluginException]) yutiladi:
/// qo'ng'iroq bularsiz ham ishlaydi. Widget testlarida (`FLUTTER_TEST`) va
/// boshqa platformalarda hammasi jim ([enabled] = false).
class CallDevice {
  CallDevice({MethodChannel? channel, bool? enabled})
    : _channel = channel ?? const MethodChannel(channelName),
      enabled = enabled ?? _platformDefault {
    if (this.enabled) _channel.setMethodCallHandler(_onNative);
  }

  static const channelName = 'tezkor/call_device';

  static bool get _platformDefault =>
      !kIsWeb && (Platform.isIOS || Platform.isAndroid) && !Platform.environment.containsKey('FLUTTER_TEST');

  final MethodChannel _channel;

  /// Native qism ishlaydimi (iOS/Android ilovasi, test emas).
  final bool enabled;

  final _actions = StreamController<CallDeviceAction>.broadcast();

  /// Hozirgi qo'ng'iroq egasi (null — xizmat ishlamayapti).
  String? _owner;

  /// Bildirishnoma tugmalari bosildi.
  Stream<CallDeviceAction> get actions => _actions.stream;

  /// [owner] hozir xizmat egasimi (tugma bosilishi o'shaniki).
  bool owns(String owner) => _owner != null && _owner == owner;

  /// Qo'ng'iroq ulandi: xizmat, bildirishnoma.
  Future<bool> start(String owner, CallDeviceInfo info) {
    _owner = owner;
    return _invoke('start', info.toArgs());
  }

  /// Holat o'zgardi. Egasi boshqa bo'lsa — jim.
  Future<bool> update(String owner, CallDeviceInfo info) async {
    if (!owns(owner)) return false;
    return _invoke('update', info.toArgs());
  }

  /// Qo'ng'iroq tugadi yoki uzildi. Egasi boshqa bo'lsa — jim.
  Future<void> stop(String owner) async {
    if (!owns(owner)) return;
    _owner = null;
    await _invoke('stop');
  }

  /// Video qo'ng'iroqda ekran o'chmasin. Boshqa qo'ng'iroq egasi bo'lsa — jim.
  Future<void> keepScreenOn(String owner, bool on) async {
    if (_owner != null && _owner != owner) return;
    await _invoke('keepScreenOn', {'on': on});
  }

  /// Quloqqa tutganda ekran o'chishi. Boshqa qo'ng'iroq egasi bo'lsa — jim.
  Future<void> proximity(String owner, bool on) async {
    if (_owner != null && _owner != owner) return;
    await _invoke('proximity', {'on': on});
  }

  /// Android 12+ `BLUETOOTH_CONNECT` (allaqachon berilgan bo'lsa oyna chiqmaydi).
  Future<bool> ensureBluetoothPermission() => _ask('ensureBluetoothPermission');

  /// Android 13+ `POST_NOTIFICATIONS` (qo'ng'iroq bildirishnomasi ko'rinsin).
  Future<bool> requestNotificationPermission() => _ask('requestNotificationPermission');

  Future<bool> _ask(String method) async {
    if (!enabled) return false;
    // Tizim ruxsat oynasi ilovani pauzaga qo'yadi: ilova qulfi pardasi chiqmasin.
    if (Platform.isAndroid) AppLockTrip.expectReturn();
    return _invoke(method);
  }

  Future<bool> _invoke(String method, [Map<String, Object?>? args]) async {
    if (!enabled) return false;
    try {
      final r = await _channel.invokeMethod<Object?>(method, args);
      return r != false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<Object?> _onNative(MethodCall call) async {
    if (call.method != 'action') return null;
    final args = call.arguments;
    final name = args is Map ? args['name'] : null;
    final action = switch (name) {
      'mute' => CallDeviceAction.mute,
      'end' => CallDeviceAction.end,
      _ => null,
    };
    if (action != null && !_actions.isClosed) _actions.add(action);
    return null;
  }
}

/// Ilova bo'ylab bitta (native tinglovchisi bitta).
final callDeviceProvider = Provider<CallDevice>((ref) => CallDevice());
