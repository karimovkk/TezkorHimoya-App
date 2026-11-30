// Ilova qulfi uchun soxta bog'liqliklar: testlar, ko'rinishlar (test_preview)
// va simulyator sayohatlari. Haqiqiy Keychain/Keystore, `local_auth` va native
// kanalga hech narsa ketmaydi. FAQAT testlar uchun — `lib/` ga kirmaydi.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart' show AuthMessages;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/security/app_lock_store.dart';
import 'package:tezkor_himoya_app/core/security/biometric_authenticator.dart';
import 'package:tezkor_himoya_app/core/security/lock_attempts.dart';
import 'package:tezkor_himoya_app/core/security/lock_clock.dart';
import 'package:tezkor_himoya_app/core/security/lock_config.dart';
import 'package:tezkor_himoya_app/core/security/pin_hasher.dart';
import 'package:tezkor_himoya_app/core/security/privacy_shield.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

/// Qo'lda boshqariladigan soat (devor va monoton).
class FakeClock implements LockClock {
  FakeClock({DateTime? wall, this.mono = const Duration(hours: 1)}) : wall = wall ?? DateTime.utc(2026, 11, 20, 10);

  DateTime wall;
  Duration mono;

  /// Ikkala soat birga (oddiy vaqt o'tishi).
  void advance(Duration d) {
    wall = wall.add(d);
    mono += d;
  }

  @override
  DateTime now() => wall;

  @override
  Duration monotonic() => mono;
}

/// Xotiradagi ombor: kechikish, xato va yozuvlar jurnali bilan.
class MemoryLockStore implements AppLockStore {
  MemoryLockStore({this.config, this.attempts});

  LockConfig? config;
  LockAttempts? attempts;

  /// O'qish shu tugaguncha kutadi (sekin Keychain).
  Completer<void>? readGate;

  /// Yozuv shu tugaguncha kutadi.
  Completer<void>? writeGate;

  /// O'qish xatosi (io | invalid | unsupported); null — xatosiz.
  LockStoreErrorKind? throwOnRead;
  bool throwOnWrite = false;

  /// Faqat urinishlar yozuvi xato bersin.
  bool throwOnAttemptsWrite = false;

  /// Yozuvlar jurnali: `config:<null|set>`, `attempts:<failed|null>`.
  final writes = <String>[];

  int reads = 0;

  Future<void> _readWait() async {
    reads++;
    final gate = readGate;
    if (gate != null) await gate.future;
    final kind = throwOnRead;
    if (kind != null) throw LockStoreException(kind);
  }

  @override
  Future<LockConfig?> readConfig() async {
    await _readWait();
    return config;
  }

  @override
  Future<LockAttempts?> readAttempts() async {
    final gate = readGate;
    if (gate != null) await gate.future;
    return attempts;
  }

  @override
  Future<void> writeConfig(LockConfig? c) async {
    final gate = writeGate;
    if (gate != null) await gate.future;
    if (throwOnWrite) throw const LockStoreException(LockStoreErrorKind.io);
    writes.add('config:${c == null ? 'null' : 'set'}');
    config = c;
  }

  @override
  Future<void> writeAttempts(LockAttempts? a) async {
    final gate = writeGate;
    if (gate != null) await gate.future;
    if (throwOnWrite || throwOnAttemptsWrite) throw const LockStoreException(LockStoreErrorKind.io);
    writes.add('attempts:${a == null ? 'null' : a.failed}');
    attempts = a;
  }
}

/// Darhol ishlaydigan soxta xesh: yozuvning "xesh" baytlarida raqamlar
/// saqlanadi (FAQAT test uchun). Berilgan buferlarni yozib boradi (keyin
/// nollanganini tekshirish uchun).
class FakeHasher implements PinHasher {
  FakeHasher({this.gate});

  /// Tekshiruv shu tugaguncha kutadi (urinish oldindan yozilganini ko'rish uchun).
  Completer<void>? gate;

  /// Tekshiruvda xato tashlansin.
  bool throwOnVerify = false;

  /// Berilgan buferlar (havolalar — nollanganini tekshirish uchun).
  final captured = <Uint8List>[];
  int verifies = 0;

  static PinRecord recordFor(List<int> pin) {
    final hash = Uint8List(PinRecord.hashBytes);
    for (var i = 0; i < pin.length; i++) {
      hash[i] = pin[i] + 1;
    }
    return PinRecord(
      iter: 10000,
      len: pin.length,
      salt: Uint8List(PinRecord.saltBytes),
      hash: hash,
      setAt: '2026-11-20T10:00:00.000Z',
    );
  }

  @override
  Future<PinRecord> create(Uint8List pin) async {
    captured.add(pin);
    return recordFor(List<int>.of(pin));
  }

  @override
  Future<bool> verify(Uint8List pin, PinRecord record) async {
    captured.add(pin);
    verifies++;
    final copy = List<int>.of(pin);
    final g = gate;
    if (g != null) await g.future;
    if (throwOnVerify) throw StateError('hasher');
    record.validate();
    if (copy.length != record.len) return false;
    for (var i = 0; i < copy.length; i++) {
      if (record.hash[i] != copy[i] + 1) return false;
    }
    return true;
  }
}

/// Soxta biometrika: tekshiruv natijasi va tizim oynasi javoblari navbati.
class FakeBio implements BiometricAuthenticator {
  FakeBio({this.support = const BiometricSupport(BioKind.none, BioStatus.noHardware), List<BioOutcome>? outcomes})
    : outcomes = outcomes ?? [];

  BiometricSupport support;
  final List<BioOutcome> outcomes;
  EnrollmentState enrollment = EnrollmentState.same;
  String? token = 'tok-1';

  /// Tizim oynasi shu tugaguncha "ochiq".
  Completer<void>? promptGate;

  final calls = <String>[];
  int prompts = 0;

  @override
  Future<BiometricSupport> probe() async {
    calls.add('probe');
    return support;
  }

  /// Har oyna: qulfni ochishmi (Android — kalit bilan bog'langan) yoki sozlamada yoqish.
  final unlocks = <bool>[];

  @override
  Future<BioOutcome> authenticate(BioTexts texts, {bool unlock = false}) async {
    calls.add('authenticate');
    unlocks.add(unlock);
    prompts++;
    final gate = promptGate;
    if (gate != null) await gate.future;
    return outcomes.isEmpty ? BioOutcome.success : outcomes.removeAt(0);
  }

  @override
  Future<void> cancel() async => calls.add('cancel');

  @override
  Future<String?> captureEnrollment() async {
    calls.add('capture');
    return token;
  }

  @override
  Future<EnrollmentState> checkEnrollment(String? token) async {
    calls.add('check');
    return token == null ? EnrollmentState.unknown : enrollment;
  }

  @override
  Future<void> forgetEnrollment() async => calls.add('forget');
}

/// Native pardaning chaqiruvlari tartibi.
class FakeShield implements PrivacyShield {
  final calls = <String>[];
  bool armed = false;

  @override
  Future<void> setArmed(bool armed, List<Color> colors) async {
    this.armed = armed;
    calls.add('setArmed:$armed');
  }

  @override
  Future<void> reveal({required bool animated}) async => calls.add('reveal');

  @override
  Future<void> dismissPresented() async => calls.add('dismissPresented');

  @override
  Future<bool> openSystemSettings() async {
    calls.add('openSettings');
    return true;
  }
}

/// `local_auth` o'rnida: natijalar va xatolar qo'lda.
class FakeLocalAuthApi implements LocalAuthApi {
  FakeLocalAuthApi({this.available = const [], this.canCheck = true});

  List<BiometricType> available;
  bool canCheck;

  /// `authenticate` javobi: bool yoki tashlanadigan xato.
  Object? next = true;
  bool throwOnAvailable = false;
  int stops = 0;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    required Iterable<AuthMessages> authMessages,
    required bool biometricOnly,
    required bool sensitiveTransaction,
    required bool persistAcrossBackgrounding,
  }) async {
    final n = next;
    if (n is Exception) throw n;
    if (n is Error) throw n;
    return n == true;
  }

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async {
    if (throwOnAvailable) throw PlatformException(code: 'x');
    return available;
  }

  @override
  Future<bool> canCheckBiometrics() async => canCheck;

  @override
  Future<bool> stopAuthentication() async {
    stops++;
    return true;
  }
}

/// Kirgan foydalanuvchi (Ali Valiyev); chiqish faqat holatni o'zgartiradi
/// (production'ga so'rov ketmaydi) va sanaladi.
class RecordingSession extends SessionController {
  RecordingSession({this.initial});

  final SessionState? initial;
  int signOuts = 0;

  /// true — `signOut` xato tashlaydi.
  bool failSignOut = false;

  static SessionState signedIn(String id) => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({
      'id': id,
      'role': 'client',
      'name': 'Ali Valiyev',
      'first_name': 'Ali',
      'last_name': 'Valiyev',
      'phone': '+998901234567',
    }),
  );

  @override
  SessionState build() => initial ?? signedIn('u1');

  @override
  Future<void> signOut({bool expired = false}) async {
    signOuts++;
    if (failSignOut) throw StateError('sign out');
    state = SessionState(status: AuthStatus.signedOut, notice: expired ? SessionNotice.expired : null);
  }

  void debugSignIn(String id) => state = signedIn(id);

  void debugUnknown() => state = const SessionState();

  void debugSignedOut() => state = const SessionState(status: AuthStatus.signedOut);

  /// `/auth/me` qayta o'qildi (`refreshUser`): holat o'sha (`signedIn`), foydalanuvchi yangi.
  void debugRefreshUser(Map<String, dynamic> json) => state = state.copyWith(user: AppUser.fromJson(json));
}

/// Yoqilgan qulf yozuvi (soxta xesh bilan). [pin] — raqamlar.
LockConfig fakeLockConfig({
  String uid = 'u1',
  List<int> pin = const [1, 3, 5, 7],
  bool biometric = false,
  int delaySec = 0,
  String? bioToken,
}) => LockConfig(
  uid: uid,
  settings: LockSettings(
    enabled: true,
    biometric: biometric,
    delaySec: delaySec,
    updatedAt: '2026-11-20T10:00:00.000Z',
  ),
  pin: FakeHasher.recordFor(pin),
  bioToken: bioToken ?? (biometric ? 'tok-1' : null),
);

/// Ilova qulfi soxta bog'liqliklari. Standart — qulf yo'q, biometrika yo'q.
List<Override> appLockTestOverrides({
  LockConfig? config,
  LockAttempts? attempts,
  BiometricSupport bio = const BiometricSupport(BioKind.none, BioStatus.noHardware),
  FakeClock? clock,
  MemoryLockStore? store,
  FakeHasher? hasher,
  FakeBio? fakeBio,
  FakeShield? shield,
}) => [
  appLockStoreProvider.overrideWithValue(store ?? MemoryLockStore(config: config, attempts: attempts)),
  pinHasherProvider.overrideWithValue(hasher ?? FakeHasher()),
  biometricAuthenticatorProvider.overrideWithValue(fakeBio ?? FakeBio(support: bio)),
  privacyShieldProvider.overrideWithValue(shield ?? FakeShield()),
  lockClockProvider.overrideWithValue(clock ?? FakeClock()),
];
