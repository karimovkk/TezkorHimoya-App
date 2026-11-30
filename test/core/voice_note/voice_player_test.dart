// Ovozli xabar pleeri (soxta ko'prik bilan): bir vaqtda bitta ovoz, pauza va
// davom, tezlik 1× / 1,5× / 2×, surish, oxirigacha eshitilgani, yuklanmagani,
// qo'ng'iroq paytida sessiyaga tegilmasligi, xona yopilishi va hisob almashishi.
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_player.dart';

import 'fake_voice_platform.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeVoicePlatform platform;

  setUp(() => platform = FakeVoicePlatform());

  ProviderContainer make({FakeActiveCall Function()? call}) {
    final c = ProviderContainer(overrides: voiceOverrides(platform, call: call));
    addTearDown(c.dispose);
    return c;
  }

  Future<VoiceClip> clip() async => VoiceClip(bytes: Uint8List.fromList([1, 2, 3]), hint: 'm4a');

  void run(FakeAsync async, Future<void> f) {
    f.then((_) {});
    async.flushMicrotasks();
  }

  test('first press loads the bytes into the one native player and plays at the current speed', () {
    fakeAsync((async) {
      final c = make();
      final p = c.read(voicePlayerProvider.notifier);
      run(async, p.toggle('chat:r1:m1', clip));
      final s = c.read(voicePlayerProvider);
      expect(s.id, 'chat:r1:m1');
      expect(s.playing, isTrue);
      expect(s.duration, const Duration(seconds: 42));
      expect(platform.loaded.single, [1, 2, 3]);
      expect(platform.loadHints.single, 'm4a');
      expect(platform.played.single, (rate: 1.0, keepSession: false));
      async.elapse(const Duration(milliseconds: 600));
      expect(c.read(voicePlayerProvider).position, greaterThan(Duration.zero));
      expect(c.read(voicePlayerProvider).progressOf('chat:r1:m1'), greaterThan(0));
      expect(c.read(voicePlayerProvider).progressOf('other'), 0);
    });
  });

  test('pause stops the clock (no timer); the same note resumes where it was', () {
    fakeAsync((async) {
      final c = make();
      final p = c.read(voicePlayerProvider.notifier);
      run(async, p.toggle('a', clip));
      async.elapse(const Duration(milliseconds: 480));
      run(async, p.toggle('a', clip));
      expect(c.read(voicePlayerProvider).playing, isFalse);
      expect(async.periodicTimerCount, 0);
      final at = c.read(voicePlayerProvider).position;
      run(async, p.toggle('a', clip));
      expect(c.read(voicePlayerProvider).playing, isTrue);
      expect(platform.count('load'), 1, reason: 'resume does not reload');
      expect(c.read(voicePlayerProvider).position, at);
    });
  });

  test('one at a time: another note releases the first', () {
    fakeAsync((async) {
      final c = make();
      final p = c.read(voicePlayerProvider.notifier);
      run(async, p.toggle('a', clip));
      run(async, p.toggle('b', clip));
      expect(c.read(voicePlayerProvider).id, 'b');
      expect(platform.count('load'), 2, reason: 'load replaces the native player');
      expect(c.read(voicePlayerProvider).progressOf('a'), 0);
    });
  });

  test('speed cycles 1× → 1,5× → 2× → 1× and applies to the playing note at once', () {
    fakeAsync((async) {
      final c = make();
      final p = c.read(voicePlayerProvider.notifier);
      run(async, p.cycleRate());
      expect(c.read(voicePlayerProvider).rate, 1.5);
      expect(platform.rates, isEmpty, reason: 'nothing is playing');
      run(async, p.toggle('a', clip));
      expect(platform.played.last.rate, 1.5);
      run(async, p.cycleRate());
      expect(platform.rates, [2.0]);
      run(async, p.cycleRate());
      expect(c.read(voicePlayerProvider).rate, 1.0);
    });
  });

  test('seek: the active note jumps; an idle note starts from the tapped point', () {
    fakeAsync((async) {
      final c = make();
      final p = c.read(voicePlayerProvider.notifier);
      run(async, p.seekTo('a', 0.5, clip));
      expect(platform.seeks.single, const Duration(seconds: 21));
      expect(c.read(voicePlayerProvider).playing, isTrue);
      run(async, p.seekTo('a', 0.25, clip));
      expect(platform.seeks.last, const Duration(milliseconds: 10500));
      expect(c.read(voicePlayerProvider).position, const Duration(milliseconds: 10500));
    });
  });

  test('played to the end: stops, back to the start, no timer left', () {
    fakeAsync((async) {
      platform.playerDuration = const Duration(milliseconds: 500);
      final c = make();
      final p = c.read(voicePlayerProvider.notifier);
      run(async, p.toggle('a', clip));
      async.elapse(const Duration(seconds: 1));
      final s = c.read(voicePlayerProvider);
      expect(s.playing, isFalse);
      expect(s.position, Duration.zero);
      expect(async.periodicTimerCount, 0);
    });
  });

  test('a note that cannot be opened is marked (retry), nothing plays', () {
    fakeAsync((async) {
      platform.loadError = 'failed';
      final c = make();
      run(async, c.read(voicePlayerProvider.notifier).toggle('a', clip));
      final s = c.read(voicePlayerProvider);
      expect(s.failedId, 'a');
      expect(s.playing, isFalse);
      expect(s.id, '');
    });
  });

  test('during a call the audio session is not touched (keepSession)', () {
    fakeAsync((async) {
      final c = make(call: () => FakeActiveCall(fakeCall()));
      run(async, c.read(voicePlayerProvider.notifier).toggle('a', clip));
      expect(platform.played.single.keepSession, isTrue);
    });
  });

  test('a call starting pauses the note', () {
    fakeAsync((async) {
      final c = make();
      run(async, c.read(voicePlayerProvider.notifier).toggle('a', clip));
      expect(c.read(voicePlayerProvider).playing, isTrue);
      (c.read(activeCallProvider.notifier) as FakeActiveCall).set(fakeCall());
      async.flushMicrotasks();
      expect(c.read(voicePlayerProvider).playing, isFalse);
      expect(platform.count('pause'), 1);
    });
  });

  test("closing a room stops only that room's note; another account stops everything", () {
    fakeAsync((async) {
      final c = make();
      final p = c.read(voicePlayerProvider.notifier);
      run(async, p.toggle('chat:r1:m1', clip));
      p.stopOwner('chat:r2:');
      async.flushMicrotasks();
      expect(c.read(voicePlayerProvider).playing, isTrue);
      p.stopOwner('chat:r1:');
      async.flushMicrotasks();
      expect(c.read(voicePlayerProvider).id, '');
      expect(platform.count('release'), 1);

      run(async, p.toggle('chat:r1:m2', clip));
      (c.read(sessionProvider.notifier) as VoiceTestSession).switchTo('other');
      async.flushMicrotasks();
      expect(c.read(voicePlayerProvider).id, '');
      expect(platform.count('release'), 2);
    });
  });

  test('clip cache: LRU by count and size', () {
    final cache = VoiceClipCache();
    for (var i = 0; i < VoiceClipCache.maxItems + 3; i++) {
      cache.put('k$i', VoiceClip(bytes: Uint8List(10)));
    }
    expect(cache.length, VoiceClipCache.maxItems);
    expect(cache['k0'], isNull);
    expect(cache['k${VoiceClipCache.maxItems + 2}'], isNotNull);
    cache.put('big', VoiceClip(bytes: Uint8List(VoiceClipCache.maxBytes)));
    expect(cache.length, 1, reason: 'one huge clip pushes the rest out');
    expect(voiceHintOf('voice-1.M4A'), 'm4a');
    expect(voiceHintOf('noext'), '');
  });
}
