import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recorder_service.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recording.dart';
import 'package:tezkor_himoya_app/core/recording/recordings_store.dart';
import 'package:tezkor_himoya_app/core/recording/wav_writer.dart';

import 'recorder_fakes.dart';

// Haqiqiy fayllar va haqiqiy vaqt (soxta treklar): yozuvchi → WAV → ro'yxat.
void main() {
  late Directory root;

  setUp(() => root = Directory.systemTemp.createTempSync('rec_io_test'));
  tearDown(() => root.deleteSync(recursive: true));

  test('a 1.5 s recording is a valid WAV with both voices mixed in, and the list shows it', () async {
    final store = RecordingsStore(root: () async => root);
    final container = ProviderContainer(overrides: [recordingsStoreProvider.overrideWithValue(store)]);
    addTearDown(container.dispose);
    final recorder = container.read(meetingRecorderProvider.notifier);
    final sources = FakeSources(TapLog());
    final draft = await recorder.start(
      userId: 'u1',
      title: 'IO',
      roomId: 'r1',
      callId: 'c1',
      consentBy: const ['Aziz'],
    );
    recorder.setSources({
      'local': sources.source('local', FakeTrack('mic'), 'm1', local: true),
      'r:a:1': sources.source('r:a:1', FakeTrack('a'), 'x'),
    });
    await Future<void>.delayed(Duration.zero);
    final mic = sources.last('local');
    final peer = sources.last('r:a:1');
    final feed = Timer.periodic(const Duration(milliseconds: 10), (_) {
      mic.emit(pcmOf(1000, 160));
      peer.emit(pcmOf(300, 160));
    });
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    feed.cancel();
    final saved = await recorder.stop();
    expect(saved, isNotNull);
    expect(saved!.status, RecordingStatus.ready);
    expect(saved.durationMs, inInclusiveRange(1400, 1800));
    expect(saved.consentBy, ['Aziz']);
    final bytes = draft.audio.readAsBytesSync();
    expect(WavWriter.isValidHeader(bytes), isTrue);
    final data = ByteData.sublistView(bytes).getUint32(40, Endian.little);
    expect(data, bytes.length - 44);
    expect(saved.sizeBytes, bytes.length);
    final pcm = ByteData.sublistView(bytes, 44);
    var mixed = 0;
    for (var i = 0; i + 1 < pcm.lengthInBytes; i += 2) {
      if (pcm.getInt16(i, Endian.little) == 1300) mixed++;
    }
    expect(mixed, greaterThan(8000), reason: 'mic + peer summed (1000 + 300)');
    final list = await store.list('u1');
    expect(list.single.id, draft.id);
    expect(list.single.title, 'IO');
    expect(container.read(meetingRecorderProvider), isA<RecorderIdle>());
  });

  test('a too short recording leaves no files behind', () async {
    final store = RecordingsStore(root: () async => root);
    final container = ProviderContainer(overrides: [recordingsStoreProvider.overrideWithValue(store)]);
    addTearDown(container.dispose);
    final recorder = container.read(meetingRecorderProvider.notifier);
    final draft = await recorder.start(userId: 'u1');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(await recorder.stop(), isNull);
    expect(draft.audio.existsSync(), isFalse);
    expect(draft.sidecar.existsSync(), isFalse);
    expect(await store.list('u1'), isEmpty);
  });
}
