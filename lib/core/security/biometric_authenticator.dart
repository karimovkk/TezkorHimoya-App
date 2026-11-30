import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';

import 'package:tezkor_himoya_app/core/security/lock_native_bridge.dart';

export 'package:tezkor_himoya_app/core/security/lock_native_bridge.dart' show EnrollmentState;

/// Biometrik usul turi (nomi va belgisi shunga qarab).
enum BioKind {
  /// iOS Face ID.
  face,

  /// iOS Touch ID.
  touch,

  /// Android: faqat barmoq izi.
  fingerprint,

  /// Android: faqat yuz.
  faceUnlock,

  /// Android: barmoq izi va yuz.
  fingerprintOrFace,

  /// Boshqa (iris, Optic ID…).
  other,

  /// Yo'q.
  none,
}

/// Biometrik usul holati.
enum BioStatus {
  /// Hali bilinmaydi (tekshirilmagan yoki tekshirib bo'lmadi).
  unknown,

  /// Ishlatish mumkin (Android — faqat kuchli, Class 3).
  ready,

  /// Android: faqat kuchsiz (Class 2) usul — qulf uchun yetarli emas.
  weakOnly,

  /// Telefonda sozlanmagan (barmoq izi / yuz qo'shilmagan, parol yo'q).
  notEnrolled,

  /// iOS: foydalanuvchi Face ID'ga ruxsat bermagan.
  permissionDenied,

  /// Ko'p xatodan keyin vaqtincha bloklangan.
  lockedOut,

  /// Qurilmada yo'q.
  noHardware,
}

/// Qurilmadagi biometrik usul: tur va holat.
@immutable
class BiometricSupport {
  const BiometricSupport(this.kind, this.status);

  static const unknown = BiometricSupport(BioKind.none, BioStatus.unknown);

  final BioKind kind;
  final BioStatus status;

  bool get ready => status == BioStatus.ready && kind != BioKind.none;

  @override
  bool operator ==(Object other) => other is BiometricSupport && other.kind == kind && other.status == status;

  @override
  int get hashCode => Object.hash(kind, status);

  @override
  String toString() => 'BiometricSupport(${kind.name}, ${status.name})';
}

/// Tizim oynasi matnlari (ilova tilida).
@immutable
class BioTexts {
  const BioTexts({
    required this.reason,
    this.iosCancel,
    this.iosFallback,
    this.androidTitle,
    this.androidHint,
    this.androidCancel,
  });

  /// Nima uchun so'ralmoqda (iOS oynasida ko'rinadi).
  final String reason;
  final String? iosCancel;

  /// iOS "boshqa usul" tugmasi; bo'sh satr — yashirin, null — tizimniki.
  final String? iosFallback;
  final String? androidTitle;
  final String? androidHint;
  final String? androidCancel;
}

/// Tizim biometrik oynasi natijasi.
enum BioOutcome {
  /// Tasdiqlandi.
  success,

  /// Tasdiqlanmadi (yuz/barmoq mos kelmadi).
  failed,

  /// Foydalanuvchi bekor qildi yoki "PIN-kodni kiritish" ni tanladi.
  userCanceled,

  /// Tizim bekor qildi (ilova fonga o'tdi, vaqt tugadi).
  systemCanceled,

  /// Ko'p xatodan keyin bloklangan.
  lockedOut,

  /// Telefondagi biometrik ma'lumotlar o'zgargan (Android: Keystore kaliti yaroqsiz).
  changed,

  /// Biometrik ma'lumot o'chirilgan (sozlanmagan).
  notEnrolled,

  /// Qurilma hozir ishlamaydi yoki parol o'rnatilmagan.
  unavailable,

  /// E'tiborsiz (oyna ko'rsatib bo'lmadi, boshqa oyna ochiq).
  ignored,

  /// Boshqa xato.
  error,
}

/// Biometrik tasdiq (Face ID, Touch ID, barmoq izi). Testlarda soxtasi.
abstract interface class BiometricAuthenticator {
  Future<BiometricSupport> probe();

  /// Tizim oynasi. [unlock] — qulfni ochish (Android: oyna Keystore kaliti
  /// bilan bog'lanadi); false — sozlamada yoqish (kalit hali yo'q).
  Future<BioOutcome> authenticate(BioTexts texts, {bool unlock = false});

  /// Ochiq oynani yopish (Android; iOS'da imkon yo'q).
  Future<void> cancel();

  Future<String?> captureEnrollment();

  Future<EnrollmentState> checkEnrollment(String? token);

  Future<void> forgetEnrollment();
}

/// `local_auth` ning yupqa o'rami (testlarda soxtasi qo'yiladi).
abstract interface class LocalAuthApi {
  Future<bool> authenticate({
    required String localizedReason,
    required Iterable<AuthMessages> authMessages,
    required bool biometricOnly,
    required bool sensitiveTransaction,
    required bool persistAcrossBackgrounding,
  });

  Future<List<BiometricType>> getAvailableBiometrics();

  Future<bool> canCheckBiometrics();

  Future<bool> stopAuthentication();
}

class PluginLocalAuthApi implements LocalAuthApi {
  PluginLocalAuthApi([LocalAuthentication? auth]) : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    required Iterable<AuthMessages> authMessages,
    required bool biometricOnly,
    required bool sensitiveTransaction,
    required bool persistAcrossBackgrounding,
  }) => _auth.authenticate(
    localizedReason: localizedReason,
    authMessages: authMessages,
    biometricOnly: biometricOnly,
    sensitiveTransaction: sensitiveTransaction,
    persistAcrossBackgrounding: persistAcrossBackgrounding,
  );

  @override
  Future<List<BiometricType>> getAvailableBiometrics() => _auth.getAvailableBiometrics();

  @override
  Future<bool> canCheckBiometrics() => _auth.canCheckBiometrics;

  @override
  Future<bool> stopAuthentication() => _auth.stopAuthentication();
}

/// `local_auth` (flutter.dev) va native ko'prik (`tezkor/app_lock`) orqali.
///
/// Natija va xato matnlari hech qayerga yozilmaydi.
class LocalAuthBiometrics implements BiometricAuthenticator {
  LocalAuthBiometrics({LocalAuthApi? api, this.bridge = const LockNativeBridge(), this.platform})
    : _api = api ?? PluginLocalAuthApi();

  final LocalAuthApi _api;

  /// Native qism (`tezkor/app_lock`).
  final LockNativeBridge bridge;

  /// Testlar uchun; null — joriy platforma.
  final TargetPlatform? platform;

  LockNativeBridge get _bridge => bridge;

  TargetPlatform get _os => platform ?? defaultTargetPlatform;

  @override
  Future<BiometricSupport> probe() => _os == TargetPlatform.iOS ? _probeIos() : _probeAndroid();

  Future<BiometricSupport> _probeIos() async {
    final m = await _bridge.biometry();
    if (m != null) {
      final kind = switch (m['type']) {
        'face' => BioKind.face,
        'touch' => BioKind.touch,
        'optic' => BioKind.other,
        _ => BioKind.none,
      };
      final status = switch (m['status']) {
        'ready' => BioStatus.ready,
        'notEnrolled' => BioStatus.notEnrolled,
        'lockedOut' => BioStatus.lockedOut,
        'noHardware' => BioStatus.noHardware,
        'permissionDenied' => BioStatus.permissionDenied,
        _ => BioStatus.unknown,
      };
      return BiometricSupport(kind, status);
    }
    // Native qism yo'q — `local_auth` dan (holatni aniq bilib bo'lmaydi).
    try {
      final types = await _api.getAvailableBiometrics();
      if (types.contains(BiometricType.face)) return const BiometricSupport(BioKind.face, BioStatus.ready);
      if (types.contains(BiometricType.fingerprint)) return const BiometricSupport(BioKind.touch, BioStatus.ready);
      return BiometricSupport.unknown;
    } catch (_) {
      return BiometricSupport.unknown;
    }
  }

  Future<BiometricSupport> _probeAndroid() async {
    BioStatus status;
    try {
      final types = await _api.getAvailableBiometrics();
      if (types.contains(BiometricType.strong)) {
        status = BioStatus.ready;
      } else if (types.contains(BiometricType.weak)) {
        status = BioStatus.weakOnly;
      } else if (types.isEmpty) {
        status = await _api.canCheckBiometrics() ? BioStatus.notEnrolled : BioStatus.noHardware;
      } else {
        // Eski qurilmalar sinfsiz tur qaytaradi — kuchli deb bo'lmaydi.
        status = BioStatus.weakOnly;
      }
    } catch (_) {
      status = BioStatus.unknown;
    }
    final m = await _bridge.biometry();
    final finger = m?['fingerprint'] == true;
    final face = m?['face'] == true;
    final kind = switch ((finger, face)) {
      (true, true) => BioKind.fingerprintOrFace,
      (true, false) => BioKind.fingerprint,
      (false, true) => BioKind.faceUnlock,
      _ => BioKind.other,
    };
    return BiometricSupport(kind, status);
  }

  @override
  Future<BioOutcome> authenticate(BioTexts t, {bool unlock = false}) async {
    // Android: `local_auth` kuchsiz (Class 2) usulni ham qabul qiladi — o'zimizning
    // native oyna faqat kuchli (Class 3) usul bilan.
    if (_os == TargetPlatform.android) return _authenticateAndroid(t, bound: unlock);
    try {
      final ok = await _api.authenticate(
        localizedReason: t.reason,
        authMessages: [
          IOSAuthMessages(cancelButton: t.iosCancel, localizedFallbackTitle: t.iosFallback),
          AndroidAuthMessages(signInTitle: t.androidTitle, signInHint: t.androidHint, cancelButton: t.androidCancel),
        ],
        biometricOnly: true,
        sensitiveTransaction: false,
        persistAcrossBackgrounding: false,
      );
      return ok ? BioOutcome.success : BioOutcome.failed;
    } on LocalAuthException catch (e) {
      return outcomeOf(e.code);
    } catch (_) {
      return BioOutcome.error;
    }
  }

  Future<BioOutcome> _authenticateAndroid(BioTexts t, {required bool bound}) async {
    final code = await _bridge.authenticate(
      title: t.androidTitle ?? t.reason,
      subtitle: t.androidHint,
      description: t.reason,
      negative: t.androidCancel ?? '',
      bound: bound,
    );
    return androidOutcomeOf(code);
  }

  /// Android native oyna natijasi → natija. Noma'lum yoki null — [BioOutcome.error].
  static BioOutcome androidOutcomeOf(String? code) => switch (code) {
    'success' => BioOutcome.success,
    'failed' => BioOutcome.failed,
    'userCanceled' => BioOutcome.userCanceled,
    'systemCanceled' => BioOutcome.systemCanceled,
    'lockedOut' => BioOutcome.lockedOut,
    'notEnrolled' => BioOutcome.notEnrolled,
    'unavailable' => BioOutcome.unavailable,
    'changed' => BioOutcome.changed,
    'ignored' => BioOutcome.ignored,
    _ => BioOutcome.error,
  };

  /// `local_auth` xato kodi → natija. Kelajakdagi yangi kod — [BioOutcome.error].
  static BioOutcome outcomeOf(LocalAuthExceptionCode code) => _outcomes[code] ?? BioOutcome.error;

  static const _outcomes = <LocalAuthExceptionCode, BioOutcome>{
    LocalAuthExceptionCode.userCanceled: BioOutcome.userCanceled,
    LocalAuthExceptionCode.userRequestedFallback: BioOutcome.userCanceled,
    LocalAuthExceptionCode.systemCanceled: BioOutcome.systemCanceled,
    LocalAuthExceptionCode.timeout: BioOutcome.systemCanceled,
    LocalAuthExceptionCode.temporaryLockout: BioOutcome.lockedOut,
    LocalAuthExceptionCode.biometricLockout: BioOutcome.lockedOut,
    LocalAuthExceptionCode.noBiometricsEnrolled: BioOutcome.notEnrolled,
    LocalAuthExceptionCode.noBiometricHardware: BioOutcome.unavailable,
    LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable: BioOutcome.unavailable,
    LocalAuthExceptionCode.noCredentialsSet: BioOutcome.unavailable,
    LocalAuthExceptionCode.uiUnavailable: BioOutcome.ignored,
    LocalAuthExceptionCode.authInProgress: BioOutcome.ignored,
    LocalAuthExceptionCode.deviceError: BioOutcome.error,
    LocalAuthExceptionCode.unknownError: BioOutcome.error,
  };

  @override
  Future<void> cancel() async {
    if (_os == TargetPlatform.android) await _bridge.authenticateCancel();
    try {
      await _api.stopAuthentication();
    } catch (_) {}
  }

  @override
  Future<String?> captureEnrollment() => _bridge.enrollmentCapture();

  @override
  Future<EnrollmentState> checkEnrollment(String? token) => _bridge.enrollmentCheck(token);

  @override
  Future<void> forgetEnrollment() => _bridge.enrollmentForget();
}

final biometricAuthenticatorProvider = Provider<BiometricAuthenticator>(
  (ref) => LocalAuthBiometrics(bridge: ref.watch(lockNativeBridgeProvider)),
);
