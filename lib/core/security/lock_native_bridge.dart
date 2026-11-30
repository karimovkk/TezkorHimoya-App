import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Biometrik ma'lumotlar o'zgarganmi (Face ID / barmoq izi qo'shilgan yoki
/// o'chirilgan): [same] — yo'q, [changed] — ha, [unknown] — bilib bo'lmadi.
enum EnrollmentState { same, changed, unknown }

/// Ilova qulfining native qismi — kanal `tezkor/app_lock` (iOS
/// `AppDelegate.swift` → `AppLockShield`, Android `MainActivity.kt`).
///
/// Har chaqiruv xatosiz: kanal yo'q (testlar, eski versiya) yoki platforma
/// xatosi — hujjatlashtirilgan standart qiymat. Xato matnlari hech qayerga
/// yozilmaydi.
class LockNativeBridge {
  const LockNativeBridge([this._channel = const MethodChannel('tezkor/app_lock')]);

  final MethodChannel _channel;

  /// Fonga o'tganda native parda (iOS) / so'nggi ilovalar rasmi yashirilsin
  /// (Android 13+). [colors] — parda gradienti (ARGB, tepadan pastga).
  Future<void> setArmed(bool armed, List<int> colors) async {
    try {
      await _channel.invokeMethod<void>('setArmed', {'armed': armed, 'colors': colors});
    } catch (_) {}
  }

  /// Native pardani olib tashlash (iOS). [animated] — 0,15 s da so'nadi.
  Future<void> reveal({required bool animated}) async {
    try {
      await _channel.invokeMethod<void>('reveal', {'animated': animated});
    } catch (_) {}
  }

  /// Qulflanganda ilova ustidagi tizim oynalari (QuickLook, Safari, ulashish) yopiladi (iOS).
  Future<void> dismissPresented() async {
    try {
      await _channel.invokeMethod<void>('dismissPresented');
    } catch (_) {}
  }

  /// Biometrik qurilma: iOS — `{type: face|touch|optic|none, status}`,
  /// Android — `{fingerprint, face, iris}` (bool). Xato yoki kanal yo'q — null.
  Future<Map<String, Object?>?> biometry() async {
    try {
      final r = await _channel.invokeMethod<Object?>('biometry');
      if (r is! Map) return null;
      return {for (final e in r.entries) '${e.key}': e.value};
    } catch (_) {
      return null;
    }
  }

  /// Joriy biometrik holat belgisi (iOS — holat xeshi, Android — Keystore
  /// kaliti yaratiladi va "ks1"). Bilib bo'lmasa — null.
  Future<String?> enrollmentCapture() async {
    try {
      final r = await _channel.invokeMethod<Object?>('enrollmentCapture');
      return r is String && r.isNotEmpty ? r : null;
    } catch (_) {
      return null;
    }
  }

  /// [token] olingandan keyin biometrik ma'lumotlar o'zgarganmi.
  Future<EnrollmentState> enrollmentCheck(String? token) async {
    if (token == null || token.isEmpty) return EnrollmentState.unknown;
    try {
      final r = await _channel.invokeMethod<Object?>('enrollmentCheck', {'token': token});
      return switch (r) {
        'same' => EnrollmentState.same,
        'changed' => EnrollmentState.changed,
        _ => EnrollmentState.unknown,
      };
    } catch (_) {
      return EnrollmentState.unknown;
    }
  }

  /// Android: faqat kuchli (Class 3) biometrika qabul qilinadigan tizim oynasi
  /// (`androidx.biometric`, `BIOMETRIC_STRONG`). [bound] — oyna Keystore
  /// kaliti bilan bog'langan (biometrik ma'lumot qo'shilsa yoki o'chirilsa
  /// kalit yaroqsiz): muvaffaqiyat faqat kalit bilan amal bajarilsa.
  ///
  /// Natija: `success` | `userCanceled` | `systemCanceled` | `lockedOut` |
  /// `notEnrolled` | `unavailable` | `changed` | `ignored` | `error`. Kanal yo'q
  /// yoki xato — null (chaqiruvchi "tasdiqlanmadi" deb hisoblaydi).
  Future<String?> authenticate({
    required String title,
    String? subtitle,
    required String description,
    required String negative,
    required bool bound,
  }) async {
    try {
      final r = await _channel.invokeMethod<Object?>('authenticate', {
        'title': title,
        'subtitle': subtitle,
        'description': description,
        'negative': negative,
        'bound': bound,
      });
      return r is String ? r : null;
    } catch (_) {
      return null;
    }
  }

  /// Android: ochiq biometrik oynani yopish.
  Future<void> authenticateCancel() async {
    try {
      await _channel.invokeMethod<void>('authenticateCancel');
    } catch (_) {}
  }

  /// Belgini unutish (Android — Keystore kaliti o'chiriladi).
  Future<void> enrollmentForget() async {
    try {
      await _channel.invokeMethod<void>('enrollmentForget');
    } catch (_) {}
  }

  /// Telefon sozlamalari (iOS — ilova sozlamalari, Android — biometrik
  /// ro'yxatdan o'tkazish). Ochilmadi — false.
  Future<bool> openSettings() async {
    try {
      return await _channel.invokeMethod<bool>('openSettings') ?? false;
    } catch (_) {
      return false;
    }
  }
}

final lockNativeBridgeProvider = Provider<LockNativeBridge>((ref) => const LockNativeBridge());
