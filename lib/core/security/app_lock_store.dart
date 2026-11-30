import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/security/lock_attempts.dart';
import 'package:tezkor_himoya_app/core/security/lock_config.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';

/// Ombor xatosi turi: [io] — himoyalangan xotira ishlamadi; [invalid] —
/// yozuv buzilgan; [unsupported] — yangi (tanilmaydigan) shakl.
enum LockStoreErrorKind { io, invalid, unsupported }

/// Qulf omborini o'qib/yozib bo'lmadi. Matnida yozuv mazmuni yo'q.
class LockStoreException implements Exception {
  const LockStoreException(this.kind);

  final LockStoreErrorKind kind;

  @override
  String toString() => 'LockStoreException(${kind.name})';
}

/// Ilova qulfi ombori: sozlamalar va PIN-kod xeshi, noto'g'ri urinishlar.
abstract interface class AppLockStore {
  /// null — yozuv yo'q. Xato — [LockStoreException] (io | invalid | unsupported).
  Future<LockConfig?> readConfig();

  Future<LockAttempts?> readAttempts();

  /// null — o'chirish. Xato — [LockStoreException] (io).
  Future<void> writeConfig(LockConfig? c);

  Future<void> writeAttempts(LockAttempts? a);
}

/// Himoyalangan xotirada ([SecureStore], tokenlar bilan bir joyda; Keychain /
/// Keystore). Yozuvlar chaqirilgan tartibda bajariladi (oldingisi xato bersa
/// ham keyingilari to'xtamaydi — har chaqiruvchi o'z xatosini oladi).
class SecureAppLockStore implements AppLockStore {
  SecureAppLockStore(this._store);

  final SecureStore _store;
  Future<void> _tail = Future<void>.value();

  @override
  Future<LockConfig?> readConfig() => _read(SecureStore.appLockKey, LockConfig.parse);

  @override
  Future<LockAttempts?> readAttempts() => _read(SecureStore.appLockAttemptsKey, LockAttempts.parse);

  @override
  Future<void> writeConfig(LockConfig? c) => _write(SecureStore.appLockKey, c?.encode());

  @override
  Future<void> writeAttempts(LockAttempts? a) => _write(SecureStore.appLockAttemptsKey, a?.encode());

  /// O'qish ham navbatda (kutilayotgan yozuvlardan keyin) — eski qiymat o'qilmasin.
  Future<T?> _read<T>(String key, T Function(String raw) parse) {
    final run = _tail.then((_) => _store.readStrict(key));
    _tail = run.then<void>((_) {}, onError: (Object _) {});
    return run.then((raw) {
      if (raw == null) return null;
      try {
        return parse(raw);
      } on LockRecordException catch (e) {
        throw LockStoreException(
          e.kind == LockRecordKind.unsupported ? LockStoreErrorKind.unsupported : LockStoreErrorKind.invalid,
        );
      }
    }, onError: (Object _) => throw const LockStoreException(LockStoreErrorKind.io));
  }

  Future<void> _write(String key, String? value) {
    final run = _tail.then((_) => _store.writeStrict(key, value));
    _tail = run.then<void>((_) {}, onError: (Object _) {});
    return run.then<void>((_) {}, onError: (Object _) => throw const LockStoreException(LockStoreErrorKind.io));
  }
}

/// Ilova qulfi ombori. Testlarda soxtasi qo'yiladi.
final appLockStoreProvider = Provider<AppLockStore>((ref) => SecureAppLockStore(ref.watch(secureStoreProvider)));
