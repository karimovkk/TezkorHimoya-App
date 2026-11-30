// REC-S — yozib olishning qurilmadagi sinovi, production'siz va odamsiz
// (spec §4.9): mahalliy LiveKit dev server, bot ishtirokchi va haqiqiy
// `MeetingRecorderService` + `LiveKitRecRoom` manbalari.
//
//   livekit-server --dev --bind 0.0.0.0            # devkey / secret, ws://<mac-ip>:7880
//   lk room join --url ws://localhost:7880 --api-key devkey --api-secret secret \
//     --identity bot-ru --publish test/fixtures/voice/ru.ogg spike
//   lk token create --api-key devkey --api-secret secret --join --room spike \
//     --identity app-a --valid-for 2h
//   flutter test integration_test/rec_spike_test.dart -d <qurilma> \
//     --dart-define=REC_SPIKE_URL=ws://<mac-ip>:7880 --dart-define=REC_SPIKE_TOKEN=<token>
//
// Tekshiradi: 15 s yozuv (±1 s), mikrofon 5- va 8-soniyada o'chirib-yoqiladi
// (o'sha trek obyektida yangi media trek), ikkala manbadan ham qayta yoqilgandan
// keyin kadr keladi, WAV sarlavhasi to'g'ri. Yozuv id'si chiqariladi (yo'l emas) —
// faylni ilova konteyneridan olib, `tool/voice_text/tx.swift` bilan ruscha gap
// borligini tekshirish mumkin. Define'larsiz — o'tkazib yuboriladi.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:tezkor_himoya_app/core/recording/meeting_recorder_service.dart';
import 'package:tezkor_himoya_app/core/recording/pcm_tap.dart';
import 'package:tezkor_himoya_app/core/recording/wav_writer.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/livekit_rec_room.dart';

const _url = String.fromEnvironment('REC_SPIKE_URL');
const _token = String.fromEnvironment('REC_SPIKE_TOKEN');

// ignore: avoid_print
void _say(String s) => print(s);

/// Kadrlarni sanaydigan o'ram (qaysi manbadan qachon kelgani).
class _Counting implements PcmTap {
  _Counting(this.inner, this.onFrame);

  final PcmTap inner;
  final void Function() onFrame;

  @override
  void attach(void Function(Int16List pcm) onPcm) => inner.attach((pcm) {
    onFrame();
    onPcm(pcm);
  });

  @override
  Future<void> detach() => inner.detach();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('REC-S: 15 s, mute/unmute, both sources, valid WAV', (tester) async {
    if (_url.isEmpty || _token.isEmpty) {
      markTestSkipped('REC_SPIKE_URL / REC_SPIKE_TOKEN berilmagan');
      return;
    }
    await tester.runAsync(() async {
      final room = lk.Room();
      await room.connect(_url, _token);
      final lp = room.localParticipant!;
      await lp.setMicrophoneEnabled(true);
      final container = ProviderContainer();
      final recorder = container.read(meetingRecorderProvider.notifier);
      final recRoom = LiveKitRecRoom(room);
      final frames = <String, List<Duration>>{};
      final clock = Stopwatch()..start();
      Map<String, PcmSource> sources() => {
        for (final e in recRoom.audioSources().entries)
          e.key: PcmSource(
            key: e.key,
            local: e.value.local,
            trackRef: e.value.trackRef,
            mediaId: e.value.mediaId,
            createTap: () => _Counting(e.value.createTap(), () => (frames[e.key] ??= []).add(clock.elapsed)),
          ),
      };
      final draft = await recorder.start(userId: 'rec-spike', title: 'REC-S');
      final sync = Timer.periodic(const Duration(milliseconds: 500), (_) => recorder.setSources(sources()));
      recorder.setSources(sources());
      await Future<void>.delayed(const Duration(seconds: 5));
      await lp.setMicrophoneEnabled(false);
      recorder.setSources(sources());
      await Future<void>.delayed(const Duration(seconds: 3));
      final unmutedAt = clock.elapsed;
      await lp.setMicrophoneEnabled(true);
      recorder.setSources(sources());
      await Future<void>.delayed(const Duration(seconds: 7));
      sync.cancel();
      final saved = await recorder.stop();
      await room.disconnect();
      container.dispose();
      expect(saved, isNotNull);
      expect(saved!.durationMs, inInclusiveRange(14000, 16000));
      final local = frames['local'] ?? const [];
      final remote = frames.entries.where((e) => e.key.startsWith('r:')).expand((e) => e.value).toList();
      expect(local.any((t) => t > unmutedAt), isTrue, reason: 'my voice returns after unmute');
      expect(remote.any((t) => t > unmutedAt), isTrue, reason: 'the bot voice is recorded');
      expect(WavWriter.isValidHeader(draft.audio.readAsBytesSync().sublist(0, 44)), isTrue);
      _say('REC_SPIKE_OK id=${saved.id} ms=${saved.durationMs} local=${local.length} remote=${remote.length}');
    });
  });
}
