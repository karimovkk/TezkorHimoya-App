import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Kiruvchi qo'ng'iroq bildirishnomasidagi amal (Android → Dart).
enum CallNotifyAction {
  /// "Javob berish" bosildi (ilova ochiladi).
  answer,

  /// "Rad etish" bosildi (ilova fonda qoladi).
  decline,

  /// Bildirishnoma (yoki to'liq ekran) orqali ilova ochildi yoki jiringlash
  /// paytida ilova ochildi — jiringlash ilova ichidagi ekranga o'tdi.
  opened,
}

/// Native hodisasi: `{callId, roomId, callType, kind}`.
@immutable
class CallNotifyEvent {
  const CallNotifyEvent({
    required this.action,
    required this.callId,
    this.roomId = '',
    this.video = false,
    this.kind = '',
  });

  final CallNotifyAction action;
  final String callId;
  final String roomId;
  final bool video;

  /// `chat` | `meet` | `support` ('' — noma'lum).
  final String kind;

  @override
  String toString() => 'CallNotifyEvent(${action.name}, $callId)';
}

/// Ilova fonda (jarayon tirik) bo'lganda kiruvchi qo'ng'iroq — kanal
/// `tezkor/call_notify`, faqat Android (iOS'da kanal yo'q: hammasi jim).
///
/// Native qismi: `calls/CallNotifyPlugin.kt`, `IncomingCallNotifier.kt`
/// (Android 12+ `CallStyle`, to'liq ekran, `calls_incoming` kanali — telefon
/// qo'ng'irog'i ohangi va tebranishi; ma'lumot qulf ortida qoladi).
///
/// Dart → native (javob bool):
/// - `showIncoming {callId, roomId, callType, title, caller, kind, timeoutSec}` —
///   jiringlashni ro'yxatga oladi. Ilova ko'rinib turgan bo'lsa bildirishnoma
///   chiqmaydi (ilova ichidagi ekran), fonga o'tganda chiqadi. Shu `callId`
///   qayta — matn yangilanadi, qayta jiringlamaydi. false — bildirishnomalar
///   o'chiq yoki `callId` yo'q;
/// - `cancel {callId}` — jiringlash tugadi;
/// - `canFullScreen` — to'liq ekranli qo'ng'iroq mumkinmi (Android 14+ ruxsati,
///   bildirishnomalar va kanal);
/// - `openFullScreenSettings` — tegishli sozlama sahifasi;
/// - `holdOverLock {on}` — qabul qilingan qo'ng'iroq davomida ilova telefon
///   qulfi ustida qolsin ([holdOverLock]);
/// - `isOverLock`, `dismissKeyguard` — telefon qulfi ustidami; "Qulfni ochish".
///
/// Native → Dart: `answer | decline | opened {callId, roomId, callType, kind}`
/// ([events]); `overLock {on}` ([overLockChanges]). Tinglovchi doim javob
/// beradi (aks holda native 3 s qayta yuboradi).
///
/// Xatolar yutiladi. Widget testlarida (`FLUTTER_TEST`) va iOS'da jim
/// ([enabled] = false).
class CallNotify {
  CallNotify({MethodChannel? channel, bool? enabled})
    : _channel = channel ?? const MethodChannel(channelName),
      enabled = enabled ?? _platformDefault {
    if (this.enabled) _channel.setMethodCallHandler(_onNative);
  }

  static const channelName = 'tezkor/call_notify';

  /// Jiringlash muddati chegaralari (native ham shunday qisadi).
  static const minTimeoutSec = 5;
  static const maxTimeoutSec = 120;

  static bool get _platformDefault =>
      !kIsWeb && Platform.isAndroid && !Platform.environment.containsKey('FLUTTER_TEST');

  final MethodChannel _channel;

  /// Native qism ishlaydimi (Android ilovasi, test emas).
  final bool enabled;

  final _events = StreamController<CallNotifyEvent>.broadcast();
  final _overLock = StreamController<bool>.broadcast();

  /// Bildirishnomadagi amallar.
  Stream<CallNotifyEvent> get events => _events.stream;

  /// Ilova telefon qulfi ustida ko'rina boshladi (true) yoki endi emas (to'liq
  /// ekranli qo'ng'iroqdan ochilgan, telefon hali qulfda): ilova ma'lumoti
  /// yopilib, faqat qo'ng'iroq ko'rsatiladi.
  Stream<bool> get overLockChanges => _overLock.stream;

  /// Kiruvchi qo'ng'iroqni ro'yxatga oladi (fonda — bildirishnoma).
  /// [caller] — faqat chaqiruvchi ismi ('' — native [title] ni, u ham bo'lmasa
  /// "Tezkor Himoya" ni yozadi); [kind] — `chat` | `meet` | `support`.
  Future<bool> showIncoming({
    required String callId,
    String roomId = '',
    bool video = false,
    String title = '',
    String caller = '',
    String kind = 'chat',
    int timeoutSec = 60,
  }) {
    if (callId.trim().isEmpty) return Future.value(false);
    return _invoke('showIncoming', {
      'callId': callId.trim(),
      'roomId': roomId,
      'callType': video ? 'video' : 'audio',
      'title': title,
      'caller': caller,
      'kind': kind,
      'timeoutSec': timeoutSec.clamp(minTimeoutSec, maxTimeoutSec),
    });
  }

  /// Jiringlash tugadi: bildirishnoma (va uning ohangi) yo'qoladi.
  Future<bool> cancel(String callId) {
    if (callId.trim().isEmpty) return Future.value(false);
    return _invoke('cancel', {'callId': callId.trim()});
  }

  /// To'liq ekranli kiruvchi qo'ng'iroq ko'rsatsa bo'ladimi.
  Future<bool> canFullScreen() => _invoke('canFullScreen');

  /// Bildirishnoma / to'liq ekran sozlamalari sahifasi.
  Future<bool> openFullScreenSettings() => _invoke('openFullScreenSettings');

  /// Qabul qilingan qo'ng'iroq davomida ilova telefon qulfi ustida qolsin
  /// (true — "Qabul qilish"dan OLDIN: ohang to'xtaganda ilova qulf ortiga
  /// tushmasin, mikrofon xizmati boshlansin) yoki endi kerak emas (false —
  /// qo'ng'iroq tugadi, qabul qilinmadi).
  Future<bool> holdOverLock(bool on) => _invoke('holdOverLock', {'on': on});

  /// Ilova hozir telefon qulfi ustida ko'rinmoqdami.
  Future<bool> isOverLock() => _invoke('isOverLock');

  /// "Qulfni ochish": tizimning qulf ochish oynasi (PIN, barmoq izi). true —
  /// qulf ochildi.
  Future<bool> dismissKeyguard() => _invoke('dismissKeyguard');

  Future<bool> _invoke(String method, [Map<String, Object?>? args]) async {
    if (!enabled) return false;
    try {
      final r = await _channel.invokeMethod<Object?>(method, args);
      return r == true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<Object?> _onNative(MethodCall call) async {
    if (call.method == 'overLock') {
      final args = call.arguments is Map ? call.arguments as Map : const {};
      if (!_overLock.isClosed) _overLock.add(args['on'] == true);
      return true;
    }
    final action = switch (call.method) {
      'answer' => CallNotifyAction.answer,
      'decline' => CallNotifyAction.decline,
      'opened' => CallNotifyAction.opened,
      _ => null,
    };
    // Noma'lum usul — `notImplemented` (native qayta urinmaydi: yuborilmaydi).
    if (action == null) throw MissingPluginException();
    final args = call.arguments is Map ? call.arguments as Map : const {};
    final id = _id(args['callId']);
    if (id.isNotEmpty && !_events.isClosed) {
      _events.add(
        CallNotifyEvent(
          action: action,
          callId: id,
          roomId: _id(args['roomId']),
          video: '${args['callType'] ?? ''}'.trim().toLowerCase() == 'video',
          kind: '${args['kind'] ?? ''}'.trim().toLowerCase(),
        ),
      );
    }
    return true;
  }

  /// `callId` satr yoki son bo'lishi mumkin.
  static String _id(Object? raw) => switch (raw) {
    final String s => s.trim(),
    final int n => '$n',
    final num n => '${n.round()}',
    _ => '',
  };
}

/// Ilova bo'ylab bitta (native tinglovchisi bitta).
final callNotifyProvider = Provider<CallNotify>((ref) => CallNotify());
