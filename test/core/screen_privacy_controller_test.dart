import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/platform/screen_privacy_channel.dart';
import 'package:tezkor_himoya_app/core/platform/screen_privacy_controller.dart';

import '../helpers/screen_privacy_fake.dart';

ProviderContainer _container(FakeScreenPrivacy fake, {bool enabled = true}) {
  final c = ProviderContainer(overrides: [enabled ? fake.override : FakeScreenPrivacy.disabled]);
  addTearDown(c.dispose);
  return c;
}

void main() {
  testWidgets('hold turns protection on once, and the text is revealed only after native confirms', (tester) async {
    final fake = FakeScreenPrivacy(tester);
    final c = _container(fake);
    final ctl = c.read(screenPrivacyProvider.notifier);
    expect(c.read(screenPrivacyProvider), const ScreenPrivacyState(supported: true));
    expect(c.read(screenPrivacyProvider).reveal, isFalse);

    ctl.hold(#page);
    // Holat sinxron o'zgarmaydi (vidjet qurilishi paytida chaqiriladi).
    expect(fake.calls, isEmpty);
    expect(c.read(screenPrivacyProvider).active, isFalse);
    await flushPrivacy(tester);
    expect(fake.calls, [true]);
    expect(c.read(screenPrivacyProvider), const ScreenPrivacyState(supported: true, active: true));
    expect(c.read(screenPrivacyProvider).reveal, isTrue);
  });

  testWidgets('two holders share one call; the last release turns it off after 300 ms', (tester) async {
    final fake = FakeScreenPrivacy(tester);
    final c = _container(fake);
    final ctl = c.read(screenPrivacyProvider.notifier);
    ctl
      ..hold(#a)
      ..hold(#b);
    await flushPrivacy(tester);
    expect(fake.calls, [true]);

    ctl.release(#a);
    await tester.pump(const Duration(seconds: 1));
    expect(fake.calls, [true]);

    ctl.release(#b);
    await tester.pump(const Duration(milliseconds: 299));
    expect(fake.calls, [true]);
    expect(c.read(screenPrivacyProvider).active, isTrue);
    await tester.pump(const Duration(milliseconds: 1));
    await flushPrivacy(tester);
    expect(fake.calls, [true, false]);
    expect(c.read(screenPrivacyProvider), const ScreenPrivacyState(supported: true));
  });

  testWidgets('a new hold within 300 ms of the release cancels the switch-off', (tester) async {
    final fake = FakeScreenPrivacy(tester);
    final c = _container(fake);
    final ctl = c.read(screenPrivacyProvider.notifier);
    ctl.hold(#a);
    await flushPrivacy(tester);
    ctl.release(#a);
    await tester.pump(const Duration(milliseconds: 200));
    ctl.hold(#b);
    await tester.pump(const Duration(seconds: 1));
    await flushPrivacy(tester);
    expect(fake.calls, [true]);
    expect(c.read(screenPrivacyProvider).active, isTrue);
  });

  testWidgets('rapid hold / release / hold is serialized and the last wish wins', (tester) async {
    final fake = FakeScreenPrivacy(tester)..gate = Completer<void>();
    final c = _container(fake);
    final ctl = c.read(screenPrivacyProvider.notifier);

    ctl.hold(#a);
    await flushPrivacy(tester);
    expect(fake.calls, [true]);
    // Javob kelmasdan: chiqib ketildi va o'chirish vaqti keldi.
    ctl.release(#a);
    await tester.pump(const Duration(milliseconds: 300));
    expect(fake.calls, [true]);
    fake.gate!.complete();
    fake.gate = null;
    await flushPrivacy(tester);
    // Yoqish javobi eskirgan: matn ochilmaydi, o'chirish yuboriladi.
    expect(fake.calls, [true, false]);
    expect(c.read(screenPrivacyProvider).active, isFalse);

    // Qaytib kirildi: yana yoqiladi.
    ctl.hold(#b);
    await flushPrivacy(tester);
    expect(fake.calls, [true, false, true]);
    expect(c.read(screenPrivacyProvider).active, isTrue);
  });

  testWidgets('switching off hides the text before the native call, not after', (tester) async {
    final fake = FakeScreenPrivacy(tester);
    final c = _container(fake);
    final ctl = c.read(screenPrivacyProvider.notifier);
    ctl.hold(#a);
    await flushPrivacy(tester);
    fake.gate = Completer<void>();
    ctl.release(#a);
    await tester.pump(const Duration(milliseconds: 300));
    await flushPrivacy(tester);
    expect(fake.calls, [true, false]);
    // O'chirish javobi hali kelmagan, lekin matn allaqachon yashirin.
    expect(c.read(screenPrivacyProvider).active, isFalse);
    fake.gate!.complete();
    await flushPrivacy(tester);
  });

  testWidgets('a platform error keeps the text hidden (fail closed) and retry recovers', (tester) async {
    final fake = FakeScreenPrivacy(tester)..error = PlatformException(code: 'failed');
    final c = _container(fake);
    final ctl = c.read(screenPrivacyProvider.notifier);
    ctl.hold(#a);
    await flushPrivacy(tester);
    expect(fake.calls, [true]);
    var s = c.read(screenPrivacyProvider);
    expect(s.failed, isTrue);
    expect(s.active, isFalse);
    expect(s.reveal, isFalse);

    fake.error = null;
    ctl.retry();
    expect(c.read(screenPrivacyProvider).failed, isFalse);
    await flushPrivacy(tester);
    expect(fake.calls, [true, true]);
    s = c.read(screenPrivacyProvider);
    expect(s.active, isTrue);
    expect(s.failed, isFalse);
  });

  testWidgets('native that cannot confirm protection counts as a failure', (tester) async {
    final fake = FakeScreenPrivacy(tester)..secure = false;
    final c = _container(fake);
    c.read(screenPrivacyProvider.notifier).hold(#a);
    await flushPrivacy(tester);
    final s = c.read(screenPrivacyProvider);
    expect(s.failed, isTrue);
    expect(s.reveal, isFalse);
  });

  testWidgets('a missing native side fails closed', (tester) async {
    // Native qism ro'yxatdan o'tmagan (eski build): MissingPluginException.
    final fake = FakeScreenPrivacy(tester)..error = MissingPluginException();
    final c = _container(fake);
    c.read(screenPrivacyProvider.notifier).hold(#a);
    await flushPrivacy(tester);
    expect(c.read(screenPrivacyProvider).failed, isTrue);
    expect(c.read(screenPrivacyProvider).reveal, isFalse);
  });

  testWidgets('capture state comes from the reply and from native events while held', (tester) async {
    final fake = FakeScreenPrivacy(tester)..captured = true;
    final c = _container(fake);
    final ctl = c.read(screenPrivacyProvider.notifier);
    ctl.hold(#a);
    await flushPrivacy(tester);
    expect(c.read(screenPrivacyProvider).captured, isTrue);

    await fake.send('captured', {'captured': false});
    expect(c.read(screenPrivacyProvider).captured, isFalse);
    await fake.send('captured', {'captured': true});
    expect(c.read(screenPrivacyProvider).captured, isTrue);

    // Himoya o'chgach: holat tozalanadi, eski hodisalar e'tiborsiz.
    ctl.release(#a);
    await tester.pump(const Duration(milliseconds: 300));
    await flushPrivacy(tester);
    expect(c.read(screenPrivacyProvider).captured, isFalse);
    await fake.send('captured', {'captured': true});
    expect(c.read(screenPrivacyProvider).captured, isFalse);
  });

  testWidgets('screenshot events reach listeners only while protection is held', (tester) async {
    final fake = FakeScreenPrivacy(tester);
    final c = _container(fake);
    final ctl = c.read(screenPrivacyProvider.notifier);
    var shots = 0;
    final sub = ctl.screenshots.listen((_) => shots++);
    addTearDown(sub.cancel);

    await fake.send('screenshot');
    await tester.pump();
    expect(shots, 0);

    ctl.hold(#a);
    await flushPrivacy(tester);
    await fake.send('screenshot');
    await tester.pump();
    expect(shots, 1);
  });

  testWidgets('protection lost on the native side hides the text until it comes back', (tester) async {
    final fake = FakeScreenPrivacy(tester);
    final c = _container(fake);
    c.read(screenPrivacyProvider.notifier).hold(#a);
    await flushPrivacy(tester);
    expect(c.read(screenPrivacyProvider).reveal, isTrue);

    await fake.send('secure', {'secure': false});
    expect(c.read(screenPrivacyProvider).reveal, isFalse);
    expect(c.read(screenPrivacyProvider).failed, isTrue);
    await fake.send('secure', {'secure': true});
    expect(c.read(screenPrivacyProvider).reveal, isTrue);
    expect(c.read(screenPrivacyProvider).failed, isFalse);
  });

  testWidgets('disabled (tests, web, debug switch): no native calls and the text is shown', (tester) async {
    final fake = FakeScreenPrivacy(tester);
    final c = _container(fake, enabled: false);
    final ctl = c.read(screenPrivacyProvider.notifier);
    ctl.hold(#a);
    await flushPrivacy(tester);
    ctl.release(#a);
    await tester.pump(const Duration(seconds: 1));
    expect(fake.calls, isEmpty);
    final s = c.read(screenPrivacyProvider);
    expect(s.supported, isFalse);
    expect(s.reveal, isTrue);
  });

  test('reply parsing: anything but a map with secure=true is not protected', () {
    expect(ScreenPrivacyReply.fromNative(null).secure, isFalse);
    expect(ScreenPrivacyReply.fromNative('yes').secure, isFalse);
    expect(ScreenPrivacyReply.fromNative({'secure': 'true'}).secure, isFalse);
    final r = ScreenPrivacyReply.fromNative({'secure': true, 'layer': true, 'captured': true});
    expect(r.secure, isTrue);
    expect(r.layer, isTrue);
    expect(r.captured, isTrue);
  });
}
