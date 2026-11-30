import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';

import 'package:tezkor_himoya_app/core/security/biometric_authenticator.dart';

import '../../../test_preview/fakes/app_lock_fakes.dart';

const _texts = BioTexts(reason: 'Tasdiqlang');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('tezkor/app_lock');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  void native(Object? Function(MethodCall c) answer) =>
      messenger.setMockMethodCallHandler(channel, (call) async => answer(call));

  group('iOS probe', () {
    test('from the native map, every status', () async {
      final api = FakeLocalAuthApi();
      final bio = LocalAuthBiometrics(api: api, platform: TargetPlatform.iOS);
      const cases = {
        'ready': BioStatus.ready,
        'notEnrolled': BioStatus.notEnrolled,
        'lockedOut': BioStatus.lockedOut,
        'noHardware': BioStatus.noHardware,
        'permissionDenied': BioStatus.permissionDenied,
        'weird': BioStatus.unknown,
      };
      for (final e in cases.entries) {
        native((c) => {'type': 'face', 'status': e.key});
        expect(await bio.probe(), BiometricSupport(BioKind.face, e.value), reason: e.key);
      }
      native((c) => {'type': 'touch', 'status': 'ready'});
      expect((await bio.probe()).kind, BioKind.touch);
      native((c) => {'type': 'optic', 'status': 'ready'});
      expect((await bio.probe()).kind, BioKind.other);
      native((c) => {'type': 'none', 'status': 'noHardware'});
      expect(await bio.probe(), const BiometricSupport(BioKind.none, BioStatus.noHardware));
    });

    test('falls back to local_auth when the native side is missing', () async {
      final api = FakeLocalAuthApi(available: [BiometricType.face]);
      final bio = LocalAuthBiometrics(api: api, platform: TargetPlatform.iOS);
      expect(await bio.probe(), const BiometricSupport(BioKind.face, BioStatus.ready));
      api.available = [BiometricType.fingerprint];
      expect(await bio.probe(), const BiometricSupport(BioKind.touch, BioStatus.ready));
      api.available = [];
      expect(await bio.probe(), BiometricSupport.unknown);
    });
  });

  group('Android probe', () {
    test('status from local_auth classes', () async {
      native((c) => {'fingerprint': true, 'face': false, 'iris': false});
      final api = FakeLocalAuthApi(available: [BiometricType.strong, BiometricType.weak]);
      final bio = LocalAuthBiometrics(api: api, platform: TargetPlatform.android);
      expect((await bio.probe()).status, BioStatus.ready);
      api.available = [BiometricType.weak];
      expect((await bio.probe()).status, BioStatus.weakOnly);
      api.available = [];
      expect((await bio.probe()).status, BioStatus.notEnrolled);
      api.canCheck = false;
      expect((await bio.probe()).status, BioStatus.noHardware);
      api.throwOnAvailable = true;
      expect((await bio.probe()).status, BioStatus.unknown);
    });

    test('kind from hardware features', () async {
      final api = FakeLocalAuthApi(available: [BiometricType.strong]);
      final bio = LocalAuthBiometrics(api: api, platform: TargetPlatform.android);
      native((c) => {'fingerprint': true, 'face': true, 'iris': false});
      expect((await bio.probe()).kind, BioKind.fingerprintOrFace);
      native((c) => {'fingerprint': true, 'face': false, 'iris': false});
      expect((await bio.probe()).kind, BioKind.fingerprint);
      native((c) => {'fingerprint': false, 'face': true, 'iris': false});
      expect((await bio.probe()).kind, BioKind.faceUnlock);
      native((c) => {'fingerprint': false, 'face': false, 'iris': true});
      expect((await bio.probe()).kind, BioKind.other);
      messenger.setMockMethodCallHandler(channel, null);
      expect((await bio.probe()).kind, BioKind.other);
    });
  });

  test('authenticate: true → success, false → failed, every exception code mapped', () async {
    final api = FakeLocalAuthApi();
    final bio = LocalAuthBiometrics(api: api, platform: TargetPlatform.iOS);
    expect(await bio.authenticate(_texts), BioOutcome.success);
    api.next = false;
    expect(await bio.authenticate(_texts), BioOutcome.failed);
    const table = {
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
    expect(table.length, LocalAuthExceptionCode.values.length, reason: 'every code is covered');
    for (final e in table.entries) {
      api.next = LocalAuthException(code: e.key, description: 'secret detail');
      expect(await bio.authenticate(_texts), e.value, reason: e.key.name);
    }
    api.next = PlatformException(code: 'other');
    expect(await bio.authenticate(_texts), BioOutcome.error);
    api.next = StateError('x');
    expect(await bio.authenticate(_texts), BioOutcome.error);
  });

  test('Android: only the strong (Class 3) native prompt; key-bound when unlocking', () async {
    final calls = <MethodCall>[];
    var answer = 'success';
    native((c) {
      calls.add(c);
      return c.method == 'authenticate' ? answer : null;
    });
    final api = FakeLocalAuthApi();
    final bio = LocalAuthBiometrics(api: api, platform: TargetPlatform.android);
    const texts = BioTexts(
      reason: 'Ilovaga kirish uchun tasdiqlang',
      androidTitle: 'Tezkor Himoya',
      androidHint: 'Barmoq izi bilan kirish',
      androidCancel: 'PIN-kodni kiritish',
    );
    expect(await bio.authenticate(texts, unlock: true), BioOutcome.success);
    final call = calls.single;
    expect(call.method, 'authenticate');
    expect(call.arguments, {
      'title': 'Tezkor Himoya',
      'subtitle': 'Barmoq izi bilan kirish',
      'description': 'Ilovaga kirish uchun tasdiqlang',
      'negative': 'PIN-kodni kiritish',
      'bound': true,
    });
    expect(await bio.authenticate(texts), BioOutcome.success);
    expect((calls.last.arguments as Map)['bound'], isFalse, reason: 'enabling: the key does not exist yet');
    const table = {
      'userCanceled': BioOutcome.userCanceled,
      'systemCanceled': BioOutcome.systemCanceled,
      'lockedOut': BioOutcome.lockedOut,
      'notEnrolled': BioOutcome.notEnrolled,
      'unavailable': BioOutcome.unavailable,
      'changed': BioOutcome.changed,
      'ignored': BioOutcome.ignored,
      'error': BioOutcome.error,
      'something new': BioOutcome.error,
    };
    for (final e in table.entries) {
      answer = e.key;
      expect(await bio.authenticate(texts, unlock: true), e.value, reason: e.key);
    }
    // local_auth (kuchsiz yuzni ham o'tkazadi) Android'da ishlatilmaydi.
    api.next = true;
    messenger.setMockMethodCallHandler(channel, null);
    expect(await bio.authenticate(texts, unlock: true), BioOutcome.error, reason: 'no native side → fail closed');
  });

  test('enrolment calls pass through; a null token is unknown', () async {
    final calls = <String>[];
    native((c) {
      calls.add(c.method);
      return switch (c.method) {
        'enrollmentCapture' => 'e:hash',
        'enrollmentCheck' => 'same',
        _ => null,
      };
    });
    final bio = LocalAuthBiometrics(api: FakeLocalAuthApi(), platform: TargetPlatform.iOS);
    expect(await bio.captureEnrollment(), 'e:hash');
    expect(await bio.checkEnrollment('e:hash'), EnrollmentState.same);
    expect(await bio.checkEnrollment(null), EnrollmentState.unknown);
    await bio.forgetEnrollment();
    expect(calls, ['enrollmentCapture', 'enrollmentCheck', 'enrollmentForget']);
  });

  test('cancel stops the prompt (Android) and never throws', () async {
    final methods = <String>[];
    native((c) {
      methods.add(c.method);
      return null;
    });
    final api = FakeLocalAuthApi();
    await LocalAuthBiometrics(api: api, platform: TargetPlatform.android).cancel();
    expect(api.stops, 1);
    expect(methods, ['authenticateCancel']);
    messenger.setMockMethodCallHandler(channel, null);
    await LocalAuthBiometrics(api: api, platform: TargetPlatform.android).cancel();
  });
}
