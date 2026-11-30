import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Uchrashuvdagi fon effekti — native kanal `tezkor/call_background` (iOS: `CallBackgroundBridge.swift`,
/// Vision odam niqobi + Core Image). Android'da hozircha yo'q ([isSupported] — false): odam niqobi uchun
/// ML Kit kerak (yangi paket — egasi qarori).
///
/// Kadrlar telefondan chiqmaydi va saqlanmaydi; bu yerda faqat effekt nomi, fon rasmi (PNG) va trek id'si.
class CallBackgroundChannel {
  const CallBackgroundChannel();

  static const _channel = MethodChannel('tezkor/call_background');

  /// Telefon fon effektini ko'taradimi. Boshqa platforma yoki xato — false.
  Future<bool> isSupported() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return false;
    try {
      return await _channel.invokeMethod<bool>('isSupported') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Effekt: `none` | `blur_light` | `blur` | `image` (fon rasmi — [image], PNG). false — qo'llanmadi
  /// (oldingi effekt qoladi).
  Future<bool> setEffect(String mode, {Uint8List? image}) async {
    try {
      return await _channel.invokeMethod<bool>('setEffect', {'mode': mode, 'image': ?image}) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Kamera trekiga ishlovchi qo'shadi (flutter_webrtc trek id'si). false — trek topilmadi.
  Future<bool> attach(String trackId) async {
    try {
      return await _channel.invokeMethod<bool>('attach', {'trackId': trackId}) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> detach(String trackId) async {
    try {
      await _channel.invokeMethod<void>('detach', {'trackId': trackId});
    } catch (_) {
      // Trek allaqachon yopilgan.
    }
  }
}

final callBackgroundChannelProvider = Provider<CallBackgroundChannel>((ref) => const CallBackgroundChannel());
