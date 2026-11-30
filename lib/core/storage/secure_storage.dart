import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Tokenlar va keshlangan sessiya FAQAT shu yerda (Keychain / Keystore).
/// `shared_preferences`, fayl yoki logga yozilmaydi.
///
/// Ilova qulfi kalitlari ([appLockKey], [appLockAttemptsKey]) alohida
/// nusxada: Android'da standart `resetOnError: true` shifrini ochib
/// bo'lmagan kalitni jimgina o'chirib, "yo'q" qaytaradi — qulf uchun bu
/// "qulf o'chiq" yoki "urinishlar nolga qaytdi" degani bo'lardi. Alohida nomlar
/// fazosida `resetOnError: false`: xato — [SecureStoreException], qulf yopiq
/// holda xato bosqichiga o'tadi. ([storage] berilsa (testlar) — ikkalasi uchun.)
class SecureStore {
  SecureStore([FlutterSecureStorage? storage, FlutterSecureStorage? lockStorage])
    : _s = storage ?? const FlutterSecureStorage(),
      _lock = lockStorage ?? storage ?? const FlutterSecureStorage(aOptions: _lockAndroid);

  final FlutterSecureStorage _s;

  /// Ilova qulfi kalitlari uchun (Android: alohida nomlar fazosi, xatoda o'chirmaydi).
  final FlutterSecureStorage _lock;

  static const _lockAndroid = AndroidOptions(storageNamespace: 'app_lock', resetOnError: false);

  static const _access = 'access_token';
  static const _refresh = 'refresh_token';
  static const _user = 'session_user';

  static const _guestAiToken = 'guest_ai_token';

  /// Ilova qulfi yozuvi (sozlamalar va PIN-kod xeshi — `core/security/`).
  static const appLockKey = 'app_lock';

  /// Ilova qulfi: noto'g'ri urinishlar soni va kutish vaqti.
  static const appLockAttemptsKey = 'app_lock_attempts';

  /// Ishdagi "AI vositalari"ning tasdiqlangan natijalari (kalit —
  /// `case_ai.<foydalanuvchi>.<ish>.<vosita>`, advokat bo'limi yozadi) — yadro
  /// bo'limni import qila olmaydi, shuning uchun chiqishda prefiks bo'yicha
  /// o'chiriladi.
  static const caseAiPrefix = 'case_ai.';

  /// Qat'iy o'qish (ilova qulfi kalitlari): faqat kalit yo'q bo'lsa null;
  /// platforma xatosi — [SecureStoreException] (matnsiz). Ilova qulfi "yo'q"
  /// va "o'qib bo'lmadi" ni ajratishi shart (xatoda qulf ochilib ketmasin).
  Future<String?> readStrict(String key) async {
    try {
      return await _lock.read(key: key);
    } catch (_) {
      throw const SecureStoreException();
    }
  }

  /// Qat'iy yozish (ilova qulfi kalitlari): null — o'chirish. Xato — [SecureStoreException].
  Future<void> writeStrict(String key, String? value) async {
    try {
      if (value == null) {
        await _lock.delete(key: key);
      } else {
        await _lock.write(key: key, value: value);
      }
    } catch (_) {
      throw const SecureStoreException();
    }
  }

  Future<String?> readAccess() => _read(_access);
  Future<String?> readRefresh() => _read(_refresh);

  Future<void> saveTokens(String access, String refresh) async {
    await _s.write(key: _access, value: access);
    await _s.write(key: _refresh, value: refresh);
  }

  /// `/auth/me` javobi: ilova oflayn ochilganda rol va holatni bilish uchun.
  Future<Map<String, dynamic>?> readUser() async {
    final raw = await _read(_user);
    if (raw == null) return null;
    try {
      final v = jsonDecode(raw);
      return v is Map<String, dynamic> ? v : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveUser(Map<String, dynamic> user) => _s.write(key: _user, value: jsonEncode(user));

  /// Mehmon AI suhbati tokeni (`X-Guest-Token` — `POST /clients/{id}/chats`
  /// javob sarlavhasi, 2026-11-23). Hisobga bog'liq emas (chiqishda o'chmaydi):
  /// kirgandan keyin `claim-guest` bilan suhbatlar hisobga o'tadi va u tashlanadi.
  Future<String?> readGuestAiToken() => _read(_guestAiToken);

  /// null yoki bo'sh — o'chirish. Xotira ishlamasa — jim (mehmon suhbati
  /// shunchaki hisobga o'tmaydi).
  Future<void> saveGuestAiToken(String? token) async {
    try {
      if (token == null || token.trim().isEmpty) {
        await _s.delete(key: _guestAiToken);
      } else {
        await _s.write(key: _guestAiToken, value: token.trim());
      }
    } catch (_) {}
  }

  /// Chiqishda hammasi: tokenlar, foydalanuvchi, ilova qulfi (qulf hisobga
  /// bog'liq — sessiya tugashida ham o'chadi) va ishdagi tasdiqlangan AI
  /// natijalari ([caseAiPrefix]). Qulf va AI kalitlarini o'chirib bo'lmasa ham
  /// chiqish to'xtamaydi (yozuv boshqa hisobniki bo'lib qoladi — qulf ham, AI
  /// xotirasi ham uni tan olmaydi va o'chiradi).
  Future<void> clear() async {
    await _s.delete(key: _access);
    await _s.delete(key: _refresh);
    await _s.delete(key: _user);
    try {
      await _lock.delete(key: appLockKey);
    } catch (_) {}
    try {
      await _lock.delete(key: appLockAttemptsKey);
    } catch (_) {}
    try {
      final keys = (await _s.readAll()).keys.where((k) => k.startsWith(caseAiPrefix)).toList();
      for (final k in keys) {
        await _s.delete(key: k);
      }
    } catch (_) {}
  }

  Future<String?> _read(String key) async {
    try {
      final v = await _s.read(key: key);
      return (v == null || v.isEmpty) ? null : v;
    } catch (_) {
      // Keystore buzilgan bo'lsa (masalan, ilova qayta o'rnatilgan) — yo'q deb hisoblaymiz.
      return null;
    }
  }
}

/// Himoyalangan xotirani o'qib/yozib bo'lmadi (Keychain / Keystore xatosi).
/// Matnida kalit va qiymat yo'q.
class SecureStoreException implements Exception {
  const SecureStoreException();

  @override
  String toString() => 'SecureStoreException';
}
