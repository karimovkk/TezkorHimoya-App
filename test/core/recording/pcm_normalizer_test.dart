import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/recording/pcm_normalizer.dart';

Uint8List _int16(List<int> samples, {int pad = 0}) {
  final b = ByteData(pad + samples.length * 2);
  for (var i = 0; i < samples.length; i++) {
    b.setInt16(pad + i * 2, samples[i], Endian.little);
  }
  return b.buffer.asUint8List(pad);
}

void main() {
  test('Int16 mono at 16 kHz is read as is', () {
    final out = PcmNormalizer.normalize(sampleRate: 16000, channels: 1, data: _int16([1, -2, 32767, -32768]));
    expect(out, [1, -2, 32767, -32768]);
  });

  test('a view that starts at an odd byte offset is read correctly', () {
    final data = _int16([1000, -1000, 7], pad: 1);
    expect(data.offsetInBytes, 1);
    final out = PcmNormalizer.normalize(sampleRate: 16000, channels: 1, data: data);
    expect(out, [1000, -1000, 7]);
  });

  test('Float32 is scaled by 32767 and clamped; NaN is silence', () {
    final b = ByteData(5 * 4)
      ..setFloat32(0, 0.5, Endian.little)
      ..setFloat32(4, -1, Endian.little)
      ..setFloat32(8, 2, Endian.little)
      ..setFloat32(12, double.nan, Endian.little)
      ..setFloat32(16, -3, Endian.little);
    final out = PcmNormalizer.normalize(sampleRate: 16000, channels: 1, data: b.buffer.asUint8List(), float32: true);
    expect(out, [16384, -32767, 32767, 0, -32767]);
  });

  test('stereo keeps only the first channel', () {
    final out = PcmNormalizer.normalize(sampleRate: 16000, channels: 2, data: _int16([10, 99, 20, 99, 30, 99]));
    expect(out, [10, 20, 30]);
  });

  test('another sample rate is resampled linearly', () {
    final src = List.generate(48, (i) => i * 100);
    final out = PcmNormalizer.normalize(sampleRate: 48000, channels: 1, data: _int16(src))!;
    expect(out.length, 16);
    expect(out.first, 0);
    expect(out[1], 300);
    final up = PcmNormalizer.normalize(sampleRate: 8000, channels: 1, data: _int16([0, 100, 200]))!;
    expect(up.length, 6);
    expect(up.sublist(0, 4), [0, 50, 100, 150]);
  });

  test('invalid frames are skipped (null)', () {
    expect(PcmNormalizer.normalize(sampleRate: 16000, channels: 1, data: Uint8List(0)), isNull);
    expect(PcmNormalizer.normalize(sampleRate: 0, channels: 1, data: _int16([1])), isNull);
    expect(PcmNormalizer.normalize(sampleRate: 16000, channels: 0, data: _int16([1])), isNull);
    expect(PcmNormalizer.normalize(sampleRate: 16000, channels: 1, data: Uint8List(1)), isNull);
    expect(PcmNormalizer.normalize(sampleRate: 16000, channels: 2, data: _int16([1])), isNull);
  });
}
