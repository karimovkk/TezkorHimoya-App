import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/security/app_lock_store.dart';
import 'package:tezkor_himoya_app/core/security/lock_attempts.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';

import '../../../test_preview/fakes/app_lock_fakes.dart';

/// Yozilgan/o'chirilgan kalitlar tartibini yozadigan, kerak bo'lsa xato
/// beradigan yoki sekinlashadigan xotira.
class _Storage extends FlutterSecureStorage {
  _Storage();

  final values = <String, String>{};
  final log = <String>[];
  final throwOn = <String>{};
  final gates = <String, Completer<void>>{};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (throwOn.contains('read:$key')) throw PlatformException(code: 'keystore');
    return values[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    final gate = gates.remove(key);
    if (gate != null) await gate.future;
    if (throwOn.contains('write:$key')) throw PlatformException(code: 'keystore');
    log.add('write:$key');
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    log.add('delete:$key');
    if (throwOn.contains('delete:$key')) throw PlatformException(code: 'keystore');
    values.remove(key);
  }
}

Matcher _kind(LockStoreErrorKind k) => throwsA(isA<LockStoreException>().having((e) => e.kind, 'kind', k));

void main() {
  late _Storage storage;
  late SecureAppLockStore store;

  setUp(() {
    storage = _Storage();
    store = SecureAppLockStore(SecureStore(storage));
  });

  test('absent → null', () async {
    expect(await store.readConfig(), isNull);
    expect(await store.readAttempts(), isNull);
  });

  test('round trip', () async {
    final config = fakeLockConfig(biometric: true);
    await store.writeConfig(config);
    await store.writeAttempts(const LockAttempts(uid: 'u1', failed: 3, at: 7));
    final back = await store.readConfig();
    expect(back!.uid, 'u1');
    expect(back.settings.biometric, isTrue);
    expect(back.bioToken, 'tok-1');
    expect((await store.readAttempts())!.failed, 3);
    await store.writeConfig(null);
    expect(await store.readConfig(), isNull);
  });

  test('malformed JSON → invalid; a future version → unsupported; empty → invalid', () async {
    storage.values[SecureStore.appLockKey] = '{broken';
    await expectLater(store.readConfig(), _kind(LockStoreErrorKind.invalid));
    storage.values[SecureStore.appLockKey] = '{"v":5}';
    await expectLater(store.readConfig(), _kind(LockStoreErrorKind.unsupported));
    storage.values[SecureStore.appLockKey] = '';
    await expectLater(store.readConfig(), _kind(LockStoreErrorKind.invalid));
  });

  test('platform error → io (reading and writing)', () async {
    storage.throwOn.add('read:${SecureStore.appLockKey}');
    await expectLater(store.readConfig(), _kind(LockStoreErrorKind.io));
    storage.throwOn.add('write:${SecureStore.appLockAttemptsKey}');
    await expectLater(
      store.writeAttempts(const LockAttempts(uid: 'u1', failed: 1, at: 1)),
      _kind(LockStoreErrorKind.io),
    );
  });

  test('writes apply in call order: a slow first write, the later value wins', () async {
    final gate = Completer<void>();
    storage.gates[SecureStore.appLockAttemptsKey] = gate;
    final first = store.writeAttempts(const LockAttempts(uid: 'u1', failed: 1, at: 1));
    final second = store.writeAttempts(const LockAttempts(uid: 'u1', failed: 2, at: 2));
    await Future<void>.delayed(Duration.zero);
    gate.complete();
    await Future.wait([first, second]);
    expect((await store.readAttempts())!.failed, 2);
  });

  test('a failed write does not block the next one', () async {
    storage.throwOn.add('write:${SecureStore.appLockKey}');
    final failing = store.writeConfig(fakeLockConfig());
    final next = store.writeAttempts(const LockAttempts(uid: 'u1', failed: 4, at: 1));
    await expectLater(failing, _kind(LockStoreErrorKind.io));
    await next;
    expect((await store.readAttempts())!.failed, 4);
  });

  group('SecureStore.clear()', () {
    test('order: the three session keys, then app_lock, then app_lock_attempts', () async {
      await SecureStore(storage).clear();
      expect(storage.log, [
        'delete:access_token',
        'delete:refresh_token',
        'delete:session_user',
        'delete:${SecureStore.appLockKey}',
        'delete:${SecureStore.appLockAttemptsKey}',
      ]);
    });

    test('a failing lock delete does not throw out of clear()', () async {
      storage.throwOn.add('delete:${SecureStore.appLockKey}');
      await SecureStore(storage).clear();
      expect(storage.log.last, 'delete:${SecureStore.appLockAttemptsKey}');
    });

    test('the lock keys live in their own storage (Android: no reset on error)', () async {
      final lock = _Storage();
      final both = SecureStore(storage, lock);
      final lockStore = SecureAppLockStore(both);
      await lockStore.writeAttempts(const LockAttempts(uid: 'u1', failed: 2, at: 1));
      expect(lock.values.keys, [SecureStore.appLockAttemptsKey]);
      expect(storage.values, isEmpty, reason: 'tokens storage untouched');
      lock.throwOn.add('read:${SecureStore.appLockKey}');
      await expectLater(lockStore.readConfig(), _kind(LockStoreErrorKind.io));
      await both.clear();
      expect(lock.log, contains('delete:${SecureStore.appLockKey}'));
      expect(lock.values, isEmpty);
      expect(storage.log.where((e) => e.contains('app_lock')), isEmpty);
    });

    test('a failing token delete throws and leaves the lock keys', () async {
      storage.values[SecureStore.appLockKey] = 'x';
      storage.throwOn.add('delete:access_token');
      await expectLater(SecureStore(storage).clear(), throwsA(isA<PlatformException>()));
      expect(storage.values[SecureStore.appLockKey], 'x');
    });
  });
}
