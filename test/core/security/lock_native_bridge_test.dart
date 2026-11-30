import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/security/lock_native_bridge.dart';
import 'package:tezkor_himoya_app/core/security/privacy_shield.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('tezkor/app_lock');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const bridge = LockNativeBridge();

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Future<void> expectDefaults() async {
    await bridge.setArmed(true, const [1, 2]);
    await bridge.reveal(animated: true);
    await bridge.dismissPresented();
    expect(await bridge.biometry(), isNull);
    expect(await bridge.enrollmentCapture(), isNull);
    expect(await bridge.enrollmentCheck('d:x'), EnrollmentState.unknown);
    await bridge.enrollmentForget();
    expect(await bridge.openSettings(), isFalse);
    expect(await bridge.authenticate(title: 't', description: 'd', negative: 'n', bound: true), isNull);
    await bridge.authenticateCancel();
  }

  test('no native side (MissingPluginException) → documented defaults', () async {
    await expectDefaults();
  });

  test('platform error → documented defaults', () async {
    messenger.setMockMethodCallHandler(channel, (call) async => throw PlatformException(code: 'boom'));
    await expectDefaults();
  });

  test('a null or empty token is unknown without asking the native side', () async {
    var asked = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      asked = true;
      return 'same';
    });
    expect(await bridge.enrollmentCheck(null), EnrollmentState.unknown);
    expect(await bridge.enrollmentCheck(''), EnrollmentState.unknown);
    expect(asked, isFalse);
  });

  test('answers are mapped; setArmed sends ARGB ints', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return switch (call.method) {
        'biometry' => {'type': 'face', 'status': 'ready'},
        'enrollmentCapture' => 'd:abc',
        'enrollmentCheck' => 'changed',
        'openSettings' => true,
        _ => null,
      };
    });
    expect(await bridge.biometry(), {'type': 'face', 'status': 'ready'});
    expect(await bridge.enrollmentCapture(), 'd:abc');
    expect(await bridge.enrollmentCheck('d:abc'), EnrollmentState.changed);
    expect(await bridge.openSettings(), isTrue);

    final colors = AppColors.menuGradient(AppColors.light);
    await const ChannelPrivacyShield(bridge).setArmed(true, colors);
    final armed = calls.lastWhere((c) => c.method == 'setArmed');
    expect(armed.arguments, {
      'armed': true,
      'colors': [for (final c in colors) c.toARGB32()],
    });
  });
}
