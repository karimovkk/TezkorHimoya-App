import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/platform/voice_text_channel.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_lang.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_engine.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_failure.dart';

// Kanal `tezkor/voice_text`: javob va xatolarni o'qish, native → Dart
// hodisalari, native qism yo'q (MissingPluginException) → unavailable.

const _name = 'tezkor/voice_text';
const _channel = MethodChannel(_name);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(_channel, null));

  /// Native → Dart chaqiruvi (progress / partial).
  Future<void> nativeSends(String method, Object? args) => messenger.handlePlatformMessage(
    _name,
    const StandardMethodCodec().encodeMethodCall(MethodCall(method, args)),
    (_) {},
  );

  test('capabilities: the native map → caps; missing plugin or an error → none', () async {
    messenger.setMockMethodCallHandler(_channel, (call) async {
      expect(call.method, 'capabilities');
      return {
        'engine': 'analyzer',
        'langs': {'uz': 'unsupported', 'ru': 'ready', 'en': 'download'},
      };
    });
    final caps = await VoiceTextChannel(enabled: true).capabilities();
    expect(caps.engine, VoiceTextEngineKind.analyzer);
    expect(caps.of(VoiceLang.uz), VoiceLangStatus.unsupported);
    expect(caps.of(VoiceLang.ru), VoiceLangStatus.ready);
    expect(caps.of(VoiceLang.en), VoiceLangStatus.download);
    expect(caps.available, isTrue);

    messenger.setMockMethodCallHandler(_channel, null);
    expect(await VoiceTextChannel(enabled: true).capabilities(), VoiceTextCaps.none);

    messenger.setMockMethodCallHandler(_channel, (_) async => throw PlatformException(code: 'failed'));
    expect(await VoiceTextChannel(enabled: true).capabilities(), VoiceTextCaps.none);

    messenger.setMockMethodCallHandler(_channel, (_) async => {'engine': 'none'});
    final none = await VoiceTextChannel(enabled: true).capabilities();
    expect(none.available, isFalse);
    expect(none.of(VoiceLang.ru), VoiceLangStatus.unsupported);
  });

  test('caps parsing is lenient: unknown values → unsupported, junk → none', () {
    expect(VoiceTextCaps.fromNative('junk'), VoiceTextCaps.none);
    final caps = VoiceTextCaps.fromNative({
      'engine': 'analyzer',
      'langs': {'ru': 'weird', 'en': 'setup'},
    });
    expect(caps.of(VoiceLang.ru), VoiceLangStatus.unsupported);
    expect(caps.of(VoiceLang.en), VoiceLangStatus.setup);
    expect(caps.of(VoiceLang.uz), VoiceLangStatus.unsupported);
    expect(caps.available, isTrue, reason: 'setup is still selectable (shows how to fix it)');
  });

  test('transcribe: progress and partial events in order, then the result', () async {
    messenger.setMockMethodCallHandler(_channel, (call) async {
      expect(call.method, 'transcribe');
      expect(call.arguments, {'id': 7, 'path': '/tmp/voice_text/x/voice.caf', 'lang': 'ru'});
      await nativeSends('progress', {'id': 7, 'phase': 'model', 'fraction': null});
      await nativeSends('progress', {'id': 7, 'phase': 'model', 'fraction': 0.5});
      await nativeSends('partial', {'id': 99, 'text': 'boshqa ish'}); // boshqa id — e'tiborsiz
      await nativeSends('progress', {'id': 7, 'phase': 'audio', 'fraction': 1.7});
      await nativeSends('partial', {'id': 7, 'text': 'Здравствуйте'});
      return {'text': '  Здравствуйте мне нужна помощь  ', 'confidence': 0.86, 'seconds': 10.6};
    });
    final events = await VoiceTextChannel(enabled: true)
        .transcribe(id: 7, path: '/tmp/voice_text/x/voice.caf', lang: VoiceLang.ru)
        .toList();
    expect(events, hasLength(5));
    expect((events[0] as VoiceTextProgress).phase, VoiceTextPhase.model);
    expect((events[0] as VoiceTextProgress).fraction, isNull);
    expect((events[1] as VoiceTextProgress).fraction, 0.5);
    expect((events[2] as VoiceTextProgress).phase, VoiceTextPhase.audio);
    expect((events[2] as VoiceTextProgress).fraction, 1.0, reason: 'clamped to 0..1');
    expect((events[3] as VoiceTextPartial).text, 'Здравствуйте');
    final done = events[4] as VoiceTextFinished;
    expect(done.text, 'Здравствуйте мне нужна помощь');
    expect(done.confidence, 0.86);
    expect(done.seconds, 10.6);
  });

  test('every error code → its failure; unknown → failed; no plugin → unavailable', () async {
    for (final failure in VoiceTextFailure.values) {
      if (failure == VoiceTextFailure.download || failure == VoiceTextFailure.unavailable) continue;
      messenger.setMockMethodCallHandler(_channel, (_) async => throw PlatformException(code: failure.code));
      final stream = VoiceTextChannel(enabled: true).transcribe(id: 1, path: '/p', lang: VoiceLang.en);
      await expectLater(
        stream,
        emitsError(isA<VoiceTextException>().having((e) => e.failure, 'failure', failure)),
        reason: failure.code,
      );
    }
    messenger.setMockMethodCallHandler(_channel, (_) async => throw PlatformException(code: 'something_new'));
    await expectLater(
      VoiceTextChannel(enabled: true).transcribe(id: 2, path: '/p', lang: VoiceLang.en),
      emitsError(isA<VoiceTextException>().having((e) => e.failure, 'failure', VoiceTextFailure.failed)),
    );
    messenger.setMockMethodCallHandler(_channel, null);
    await expectLater(
      VoiceTextChannel(enabled: true).transcribe(id: 3, path: '/p', lang: VoiceLang.en),
      emitsError(isA<VoiceTextException>().having((e) => e.failure, 'failure', VoiceTextFailure.unavailable)),
    );
  });

  test('an empty text reply → empty; numbers are sanitised', () async {
    messenger.setMockMethodCallHandler(_channel, (_) async => {'text': '   ', 'confidence': 0.9});
    await expectLater(
      VoiceTextChannel(enabled: true).transcribe(id: 1, path: '/p', lang: VoiceLang.ru),
      emitsError(isA<VoiceTextException>().having((e) => e.failure, 'failure', VoiceTextFailure.empty)),
    );
    final d = VoiceTextChannel.doneOf({'text': 'ok', 'confidence': 'x', 'seconds': -4});
    expect(d.confidence, -1);
    expect(d.seconds, 0);
    expect(VoiceTextChannel.doneOf({'text': 'ok', 'confidence': 3}).confidence, 1);
    expect(VoiceTextChannel.eventOf('partial', {'id': 1, 'text': 5}), isNull);
    expect(VoiceTextChannel.eventOf('unknown', {'id': 1}), isNull);
    expect(VoiceTextChannel.eventOf('progress', 'junk'), isNull);
  });

  test('cancel and openSettings reach the native side; disabled channel never calls it', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      return call.method == 'openSettings' ? true : null;
    });
    final on = VoiceTextChannel(enabled: true);
    await on.cancel(5);
    expect(await on.openSettings(), isTrue);
    expect(calls.map((c) => c.method), ['cancel', 'openSettings']);
    expect(calls.first.arguments, {'id': 5});

    calls.clear();
    final off = VoiceTextChannel(enabled: false);
    expect(off.supported, isFalse);
    expect(await off.capabilities(), VoiceTextCaps.none);
    expect(await off.openSettings(), isFalse);
    await off.cancel(1);
    await expectLater(
      off.transcribe(id: 1, path: '/p', lang: VoiceLang.ru),
      emitsError(isA<VoiceTextException>().having((e) => e.failure, 'failure', VoiceTextFailure.unavailable)),
    );
    expect(calls, isEmpty);
  });

  test('iOS version parsing (Platform.operatingSystemVersion)', () {
    expect(VoiceTextChannel.iosMajorVersion('Version 26.1 (Build 23B85)'), 26);
    expect(VoiceTextChannel.iosMajorVersion('Version 18.6.2 (Build 22G100)'), 18);
    expect(VoiceTextChannel.iosMajorVersion('27.0.1'), 27);
    expect(VoiceTextChannel.iosMajorVersion(''), isNull);
    expect(VoiceTextChannel.iosMajorVersion('Darwin'), isNull);
  });

  test('the default channel is off in widget tests (FLUTTER_TEST)', () {
    expect(VoiceTextChannel().supported, isFalse);
  });
}
