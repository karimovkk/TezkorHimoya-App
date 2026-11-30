import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/platform/call_background.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/calls/logic/background/call_backdrops.dart';
import 'package:tezkor_himoya_app/features/calls/logic/background/call_background.dart';
import 'package:tezkor_himoya_app/features/calls/logic/background/call_background_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/background/call_background_processor.dart';

/// Native kanal o'rnida: chaqiruvlar yoziladi, javoblar sozlanadi.
class FakeBackgroundChannel implements CallBackgroundChannel {
  FakeBackgroundChannel({this.supported = true, Set<String>? reject}) : reject = reject ?? {};

  bool supported;
  final Set<String> reject;
  final calls = <String>[];
  Uint8List? lastImage;

  @override
  Future<bool> isSupported() async {
    calls.add('isSupported');
    return supported;
  }

  @override
  Future<bool> setEffect(String mode, {Uint8List? image}) async {
    calls.add('setEffect:$mode');
    if (image != null) lastImage = image;
    return !reject.contains(mode);
  }

  @override
  Future<bool> attach(String trackId) async {
    calls.add('attach:$trackId');
    return true;
  }

  @override
  Future<void> detach(String trackId) async => calls.add('detach:$trackId');

  List<String> get effects => [
    for (final c in calls)
      if (c.startsWith('setEffect:')) c.substring(10),
  ];
}

Future<(ProviderContainer, FakeBackgroundChannel, Prefs)> _container({
  FakeBackgroundChannel? channel,
  Map<String, Object> saved = const {},
}) async {
  SharedPreferences.setMockInitialValues(saved);
  final prefs = Prefs(await SharedPreferences.getInstance());
  final fake = channel ?? FakeBackgroundChannel();
  final c = ProviderContainer(
    overrides: [prefsProvider.overrideWithValue(prefs), callBackgroundChannelProvider.overrideWithValue(fake)],
  );
  addTearDown(c.dispose);
  return (c, fake, prefs);
}

bool _isPng(Uint8List? bytes) =>
    bytes != null && bytes.length > 8 && bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CallBackground', () {
    test('id round trip; unknown → none', () {
      final all = [
        CallBackground.none,
        CallBackground.blurLight,
        CallBackground.blur,
        for (final b in CallBackdrop.values) CallBackground.image(b),
      ];
      for (final b in all) {
        expect(CallBackground.parse(b.id), b, reason: b.id);
      }
      expect(CallBackground.parse(null), CallBackground.none);
      expect(CallBackground.parse('bg:castle'), CallBackground.none);
      expect(CallBackground.parse('sepia'), CallBackground.none);
      expect(CallBackground.image(CallBackdrop.office).mode, 'image');
      expect(CallBackground.blurLight.mode, 'blur_light');
    });
  });

  group('CallBackgroundController', () {
    test('select: native gets the effect, the choice is saved for the next call', () async {
      final (c, fake, prefs) = await _container();
      final bg = c.read(callBackgroundProvider.notifier);
      expect(await bg.select(CallBackground.blur), isTrue);
      expect(fake.effects, ['blur']);
      expect(c.read(callBackgroundProvider).selected, CallBackground.blur);
      expect(prefs.callBackground, 'blur');

      expect(await bg.select(CallBackground.image(CallBackdrop.office)), isTrue);
      expect(fake.effects.last, 'image');
      expect(_isPng(fake.lastImage), isTrue, reason: 'the backdrop goes as a PNG');
      expect(prefs.callBackground, 'bg:office');

      expect(await bg.select(CallBackground.none), isTrue);
      expect(fake.effects.last, 'none');
      expect(prefs.callBackground, isNull, reason: '"Off" removes the saved choice');
    });

    test('a rejected choice keeps the previous one and says so', () async {
      final (c, fake, _) = await _container(channel: FakeBackgroundChannel(reject: {'image'}));
      final bg = c.read(callBackgroundProvider.notifier);
      await bg.select(CallBackground.blurLight);
      expect(await bg.select(CallBackground.image(CallBackdrop.brand)), isFalse);
      final s = c.read(callBackgroundProvider);
      expect(s.selected, CallBackground.blurLight);
      expect(s.failed, isTrue);
      expect(s.busy, isNull);
      // Native: blur_light → image (rejected) → nothing more (blur_light is still there).
      expect(fake.effects, ['blur_light', 'image']);
    });

    test('back camera turns the effect off, the front camera brings it back; no repeats', () async {
      final (c, fake, _) = await _container();
      final bg = c.read(callBackgroundProvider.notifier);
      await bg.select(CallBackground.blur);
      await bg.setFrontCamera(false);
      expect(c.read(callBackgroundProvider).front, isFalse);
      await bg.setFrontCamera(false);
      await bg.setFrontCamera(true);
      expect(fake.effects, ['blur', 'none', 'blur']);
      expect(c.read(callBackgroundProvider).front, isTrue);
    });

    test('ready: the saved backdrop is ready before the camera; if it cannot be set — strong blur', () async {
      final (c, fake, _) = await _container(saved: {'call_background': 'bg:warm'});
      expect(c.read(callBackgroundProvider).selected, CallBackground.image(CallBackdrop.warm));
      await c.read(callBackgroundProvider.notifier).ready();
      expect(fake.effects, ['image']);

      final (c2, fake2, _) = await _container(
        channel: FakeBackgroundChannel(reject: {'image'}),
        saved: {'call_background': 'bg:warm'},
      );
      await c2.read(callBackgroundProvider.notifier).ready();
      expect(fake2.effects, ['image', 'blur'], reason: 'the room must stay hidden');
    });

    test('unsupported phone: nothing is sent', () async {
      final (c, fake, _) = await _container(channel: FakeBackgroundChannel(supported: false));
      final bg = c.read(callBackgroundProvider.notifier);
      expect(await bg.select(CallBackground.blur), isFalse);
      await bg.ready();
      await bg.setFrontCamera(false);
      expect(fake.effects, isEmpty);
      expect(c.read(callBackgroundProvider).supported, isFalse);
    });

    test('mayBeSupported: only iOS, and not after a "no"', () async {
      final (c, _, _) = await _container(channel: FakeBackgroundChannel(supported: false));
      final bg = c.read(callBackgroundProvider.notifier);
      expect(bg.mayBeSupported, isFalse, reason: 'tests run as Android');
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      expect(bg.mayBeSupported, isTrue);
      await bg.supported();
      expect(bg.mayBeSupported, isFalse);
    });

    test('works without saved settings (no prefs yet)', () {
      final c = ProviderContainer(
        overrides: [callBackgroundChannelProvider.overrideWithValue(FakeBackgroundChannel())],
      );
      addTearDown(c.dispose);
      expect(c.read(callBackgroundProvider).selected, CallBackground.none);
    });
  });

  group('CallBackgroundTrackProcessor', () {
    test('follows the camera track: new track → old one detached first; destroy detaches', () async {
      final fake = FakeBackgroundChannel();
      final p = CallBackgroundTrackProcessor(fake);
      await p.attachTrack('cam-1');
      await p.attachTrack('cam-1');
      await p.attachTrack('cam-2');
      expect(p.trackId, 'cam-2');
      await p.destroy();
      await p.destroy();
      expect(fake.calls, ['attach:cam-1', 'attach:cam-1', 'detach:cam-1', 'attach:cam-2', 'detach:cam-2']);
      expect(p.processedTrack, isNull);
    });

    test('a track without an id is not attached', () async {
      final fake = FakeBackgroundChannel();
      final p = CallBackgroundTrackProcessor(fake);
      await p.attachTrack(null);
      await p.attachTrack('');
      expect(fake.calls, isEmpty);
      expect(p.trackId, isNull);
    });
  });

  group('backdrops', () {
    test('every backdrop renders to a square PNG', () async {
      for (final b in CallBackdrop.values) {
        final png = await renderCallBackdrop(b, size: 64);
        expect(_isPng(png), isTrue, reason: b.name);
      }
    });
  });
}
