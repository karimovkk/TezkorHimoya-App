import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/utils/links.dart';

const _external = PreferredLaunchMode.externalApplication;

/// Soxta url_launcher platformasi: har `launchUrl` (havola va rejim) yoziladi;
/// natija sozlanadi (qiymat qaytaradi yoki xato tashlaydi).
class _FakeLauncher extends UrlLauncherPlatform {
  _FakeLauncher({Future<bool> Function()? result}) : _result = result ?? (() async => true);

  final Future<bool> Function() _result;
  final launches = <({String url, LaunchOptions options})>[];

  List<(String, PreferredLaunchMode)> get opened => [for (final l in launches) (l.url, l.options.mode)];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async => true;

  @override
  Future<bool> supportsMode(PreferredLaunchMode mode) async => true;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) {
    launches.add((url: url, options: options));
    return _result();
  }
}

void main() {
  late UrlLauncherPlatform original;

  setUp(() => original = UrlLauncherPlatform.instance);
  tearDown(() => UrlLauncherPlatform.instance = original);

  _FakeLauncher install(_FakeLauncher fake) {
    UrlLauncherPlatform.instance = fake;
    return fake;
  }

  group('Links', () {
    test('openHttps: only https, opened in the system browser', () async {
      final fake = install(_FakeLauncher());
      expect(await Links.openHttps(' https://tezkorhimoya.uz/uz/legal '), isTrue);
      expect(fake.opened, [('https://tezkorhimoya.uz/uz/legal', _external)]);
      for (final bad in ['http://tezkorhimoya.uz', 'javascript:alert(1)', 'tg://resolve?domain=x', 'file:///etc', '']) {
        expect(await Links.openHttps(bad), isFalse, reason: bad);
      }
      expect(fake.launches, hasLength(1));
    });

    test('openTelegram: https or tg only', () async {
      final fake = install(_FakeLauncher());
      expect(await Links.openTelegram('tg://resolve?domain=tezkorhimoya_bot'), isTrue);
      expect(await Links.openTelegram('https://t.me/tezkorhimoya_bot'), isTrue);
      expect(await Links.openTelegram('http://t.me/x'), isFalse);
      expect(fake.launches, hasLength(2));
    });

    test('openOtpAuth: otpauth only', () async {
      final fake = install(_FakeLauncher());
      expect(await Links.openOtpAuth('otpauth://totp/Tezkor%20Himoya?secret=ABC'), isTrue);
      expect(await Links.openOtpAuth('https://tezkorhimoya.uz'), isFalse);
      expect(fake.launches, hasLength(1));
    });

    test('call: digits and + only', () async {
      final fake = install(_FakeLauncher());
      expect(await Links.call('+998 78 777-00-00'), isTrue);
      expect(fake.opened.single.$1, 'tel:+998787770000');
    });

    test('a platform failure is false, nothing is thrown', () async {
      install(_FakeLauncher(result: () async => throw PlatformException(code: 'ACTIVITY_NOT_FOUND')));
      expect(await Links.openHttps('https://tezkorhimoya.uz'), isFalse);
      install(_FakeLauncher(result: () async => false));
      expect(await Links.openHttps('https://tezkorhimoya.uz'), isFalse);
    });
  });

  group('app lock trip', () {
    test('every open arms the trip once', () async {
      install(_FakeLauncher());
      var trips = 0;
      final unregister = AppLockTrip.register(() => trips++);
      addTearDown(unregister);
      await Links.openHttps('https://tezkorhimoya.uz');
      expect(trips, 1);
      await Links.openTelegram('tg://resolve?domain=x');
      expect(trips, 2);
    });

    test('while the lock covers the app nothing is launched (no browser over the lock panel)', () async {
      final fake = install(_FakeLauncher());
      var blocking = true;
      final unregister = AppLockTrip.registerBlocking(() => blocking);
      addTearDown(unregister);
      expect(await Links.openHttps('https://tezkorhimoya.uz'), isFalse);
      expect(await Links.openTelegram('tg://resolve?domain=x'), isFalse);
      expect(fake.launches, isEmpty);
      blocking = false;
      expect(await Links.openHttps('https://tezkorhimoya.uz'), isTrue);
      expect(fake.opened, [('https://tezkorhimoya.uz', _external)]);
    });
  });
}
