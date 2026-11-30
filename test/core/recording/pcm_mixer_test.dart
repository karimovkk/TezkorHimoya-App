import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/recording/pcm_mixer.dart';
import 'package:tezkor_himoya_app/core/recording/recording_format.dart';

Int16List _const(int value, int n) => Int16List(n)..fillRange(0, n, value);

Duration _ms(int ms) => Duration(milliseconds: ms);

void main() {
  const rate = RecordingFormat.sampleRate;
  final latency = RecordingFormat.samplesFor(RecordingFormat.latency);

  test('due() lags the wall clock by the latency and never goes negative', () {
    final m = PcmMixer();
    expect(m.due(Duration.zero), 0);
    expect(m.due(_ms(300)), 0);
    expect(m.due(_ms(500)), RecordingFormat.samplesFor(_ms(100)));
    m.pull(m.due(_ms(500)));
    expect(m.written, 1600);
    expect(m.due(_ms(500)), 0);
    expect(m.due(_ms(600)), 1600);
  });

  test('two aligned sources are summed sample by sample', () {
    final m = PcmMixer()
      ..push('a', _const(100, latency))
      ..push('b', _const(-30, latency));
    final out = m.pull(800);
    expect(out.every((v) => v == 70), isTrue);
    expect(m.written, 800);
  });

  test('an unprimed source contributes silence and keeps its samples until it holds the latency', () {
    final m = PcmMixer()..push('a', _const(500, latency - 1));
    final out = m.pull(400);
    expect(out.every((v) => v == 0), isTrue);
    expect(m.bufferedOf('a'), latency - 1);
    expect(m.primedOf('a'), isFalse);
    m.push('a', _const(500, 1));
    final next = m.pull(400);
    expect(next.every((v) => v == 500), isTrue);
    expect(m.primedOf('a'), isTrue);
  });

  test('an underrun pads zeros and re-primes (waits for the latency again)', () {
    final m = PcmMixer()..push('a', _const(9, latency));
    final out = m.pull(latency + 100);
    expect(out.sublist(0, latency).every((v) => v == 9), isTrue);
    expect(out.sublist(latency).every((v) => v == 0), isTrue);
    expect(m.primedOf('a'), isFalse);
    // A little more audio is not enough to rejoin.
    m.push('a', _const(9, 100));
    expect(m.pull(50).every((v) => v == 0), isTrue);
    expect(m.bufferedOf('a'), 100);
  });

  test('overflow drops the oldest samples down to the latency', () {
    final m = PcmMixer();
    final max = RecordingFormat.samplesFor(RecordingFormat.maxBuffer);
    m.push('a', _const(1, max));
    expect(m.bufferedOf('a'), max);
    m.push('a', _const(2, 10));
    expect(m.bufferedOf('a'), latency);
    // The newest samples survive.
    final out = m.pull(latency);
    expect(out.last, 2);
  });

  test('the sum is clamped to int16', () {
    final m = PcmMixer()
      ..push('a', _const(-30000, latency))
      ..push('b', _const(-30000, latency))
      ..push('c', _const(-30000, latency));
    expect(m.pull(10).every((v) => v == -32768), isTrue);
    final up = PcmMixer()
      ..push('a', _const(30000, latency))
      ..push('b', _const(30000, latency));
    expect(up.pull(10).every((v) => v == 32767), isTrue);
  });

  test('end() flushes the rest even before priming, then removes the source', () {
    final m = PcmMixer()..push('a', _const(7, 100));
    m.end('a');
    final out = m.pull(150);
    expect(out.sublist(0, 100).every((v) => v == 7), isTrue);
    expect(out.sublist(100).every((v) => v == 0), isTrue);
    expect(m.keys, isEmpty);
    // An empty source ends at once.
    m
      ..push('b', _const(1, 1))
      ..remove('b');
    expect(m.keys, isEmpty);
  });

  test('drain() writes exactly up to the wall clock and flushes every source', () {
    final m = PcmMixer()..push('a', _const(3, 200));
    m.pull(m.due(_ms(1000)));
    final out = m.drain(_ms(1500));
    expect(m.written, RecordingFormat.samplesFor(_ms(1500)));
    // The unprimed source is flushed by drain.
    expect(out.where((v) => v == 3).length, 200);
    expect(m.keys, isEmpty);
    expect(m.drain(_ms(1500)), isEmpty);
  });

  for (final ppm in [50, -50]) {
    test('one hour with $ppm ppm clock drift: no runaway buffer, exact total', () {
      final m = PcmMixer();
      // The source clock runs (1 + ppm·1e-6) times the wall clock, 10 ms frames.
      final srcRate = rate * (1 + ppm / 1e6);
      var produced = 0.0;
      var emitted = 0;
      var maxBuffered = 0;
      var underruns = 0;
      var wasPrimed = false;
      const hour = 3600 * 1000;
      for (var t = 100; t <= hour; t += 100) {
        produced += srcRate * 0.1;
        final whole = produced.floor() - emitted;
        for (var left = whole; left > 0; left -= 160) {
          final n = math.min(160, left);
          m.push('a', _const(1, n));
          emitted += n;
        }
        m.pull(m.due(_ms(t)));
        maxBuffered = math.max(maxBuffered, m.bufferedOf('a'));
        final primed = m.primedOf('a');
        if (wasPrimed && !primed) underruns++;
        wasPrimed = primed;
      }
      expect(m.written, RecordingFormat.samplesFor(_ms(hour)) - latency);
      expect(maxBuffered, lessThanOrEqualTo(RecordingFormat.samplesFor(RecordingFormat.maxBuffer)));
      expect(underruns, lessThanOrEqualTo(1));
    });
  }
}
