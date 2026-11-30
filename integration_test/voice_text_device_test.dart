// Ovozli xabar → matn: HAQIQIY iPhone'da (iOS 26+), haqiqiy kanal va Apple
// nutqni tanish tizimi bilan (simulyatorda Apple modellari yo'q — o'tkaziladi).
//
//   flutter test integration_test/voice_text_device_test.dart -d 00008120-0006456E1A5BC01E
//
// Oldin: `VoiceTextBridge` AppDelegate'da ro'yxatdan o'tgan va Runner
// target'iga qo'shilgan bo'lishi kerak (B bosqichi). Ruscha va inglizcha
// diktovka modeli telefonda bo'lmasa — birinchi marta yuklanadi (internet).
// Tarmoqqa faqat Apple'ning til modeli; ovoz telefondan chiqmaydi.
// Chiqadi: `VT_*` qatorlari (vaqtlar va holatlar), boshqa hech narsa.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tezkor_himoya_app/core/platform/voice_text_channel.dart';
import 'package:tezkor_himoya_app/core/voice_text/opus_caf_remux.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_lang.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_engine.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_failure.dart';

import '../test/core/voice_text/voice_media.dart' show parseCaf;
import 'fixtures/voice_fixtures.dart';

// ignore: avoid_print
void _say(String s) => print(s);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final channel = VoiceTextChannel(enabled: Platform.isIOS);
  late Directory dir;
  var seq = 1000;

  setUpAll(() async {
    dir = await (await getTemporaryDirectory()).createTemp('voice_text_device_');
  });
  tearDownAll(() async {
    if (dir.existsSync()) await dir.delete(recursive: true);
  });

  Future<String> write(String name, List<int> bytes) async {
    final f = File('${dir.path}/$name');
    await f.writeAsBytes(bytes, flush: true);
    return f.path;
  }

  Future<(VoiceTextFinished, Duration)> run(String path, VoiceLang lang) async {
    final watch = Stopwatch()..start();
    final events = await channel.transcribe(id: seq++, path: path, lang: lang).toList();
    return (events.whereType<VoiceTextFinished>().single, watch.elapsed);
  }

  String secs(Duration d) => (d.inMilliseconds / 1000).toStringAsFixed(2);

  testWidgets('capabilities: ru and en on the phone, uz not yet', (tester) async {
    final caps = await channel.capabilities();
    _say(
      'VT_CAPS engine=${caps.engine.name} uz=${caps.of(VoiceLang.uz).name} '
      'ru=${caps.of(VoiceLang.ru).name} en=${caps.of(VoiceLang.en).name}',
    );
    expect(caps.engine, VoiceTextEngineKind.analyzer, reason: 'iOS 26+ and the bridge registered');
    expect(caps.of(VoiceLang.ru), isNot(VoiceLangStatus.unsupported));
    expect(caps.of(VoiceLang.en), isNot(VoiceLangStatus.unsupported));
    expect(caps.of(VoiceLang.uz), VoiceLangStatus.unsupported, reason: 'no Apple model for Uzbek (2026-11-21)');
  });

  testWidgets('Chrome WebM (ru) → CAF → text', (tester) async {
    final watch = Stopwatch()..start();
    final caf = remuxOpusToCaf(VoiceFixtures.ruWebm);
    _say('VT_REMUX ru_webm ${watch.elapsedMilliseconds}ms');
    final (done, took) = await run(await write('ru.caf', caf), VoiceLang.ru);
    _say(
      'VT_RU_WEBM ${secs(took)}s confidence=${done.confidence.toStringAsFixed(2)} seconds=${done.seconds.toStringAsFixed(1)}',
    );
    expect(done.text.toLowerCase(), contains('договором аренды'));
  });

  testWidgets('Safari M4A (en) and Firefox Ogg (en) → text', (tester) async {
    final (m4a, t1) = await run(await write('en.m4a', VoiceFixtures.enM4a), VoiceLang.en);
    _say('VT_EN_M4A ${secs(t1)}s confidence=${m4a.confidence.toStringAsFixed(2)}');
    expect(m4a.text.toLowerCase(), contains('rental agreement'));
    final (ogg, t2) = await run(await write('en_ogg.caf', remuxOpusToCaf(VoiceFixtures.enOgg)), VoiceLang.en);
    _say('VT_EN_OGG ${secs(t2)}s confidence=${ogg.confidence.toStringAsFixed(2)}');
    expect(ogg.text.toLowerCase(), contains('rental agreement'));
  });

  testWidgets('Uzbek speech through the Russian model → low confidence (the "wrong language?" hint)', (tester) async {
    final (done, took) = await run(await write('kk.m4a', VoiceFixtures.kkReadingUzM4a), VoiceLang.ru);
    _say('VT_UZ_AS_RU ${secs(took)}s confidence=${done.confidence.toStringAsFixed(2)}');
    expect(done.confidence, lessThan(0.5));
  });

  testWidgets('Uzbek is refused honestly', (tester) async {
    await expectLater(
      channel.transcribe(id: seq++, path: await write('uz.m4a', VoiceFixtures.kkReadingUzM4a), lang: VoiceLang.uz),
      emitsError(isA<VoiceTextException>().having((e) => e.failure, 'failure', VoiceTextFailure.unsupportedLanguage)),
    );
  });

  testWidgets('cancel ends a long job as "cancelled" within 1 s', (tester) async {
    // ~2 daqiqalik CAF: o'sha ruscha paketlar 12 marta (qayta kodlanmaydi).
    final packets = parseCaf(remuxOpusToCaf(VoiceFixtures.ruWebm)).packets;
    final long = writeOpusCaf(OpusTrack(channels: 1, preSkip: 312, packets: [for (var i = 0; i < 12; i++) ...packets]));
    final id = seq++;
    final done = Completer<Object?>();
    channel
        .transcribe(id: id, path: await write('long.caf', long), lang: VoiceLang.ru)
        .listen(
          (_) {},
          onError: (Object e) => done.isCompleted ? null : done.complete(e),
          onDone: () => done.isCompleted ? null : done.complete(null),
        );
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final watch = Stopwatch()..start();
    await channel.cancel(id);
    final result = await done.future.timeout(const Duration(seconds: 5));
    _say('VT_CANCEL ${watch.elapsedMilliseconds}ms result=$result');
    expect(result, isA<VoiceTextException>().having((e) => e.failure, 'failure', VoiceTextFailure.cancelled));
    expect(watch.elapsed, lessThan(const Duration(seconds: 1)));
  });
}
