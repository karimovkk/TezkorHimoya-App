import 'dart:typed_data';

import 'package:tezkor_himoya_app/core/recording/recording_format.dart';

/// LiveKit kadri (xom baytlar) → mono 16 kHz PCM16.
///
/// - Baytlar `ByteData` bilan o'qiladi (little-endian): `Uint8List` ning
///   boshlanishi toq joyda bo'lishi mumkin — `asInt16List` yiqiladi.
/// - Float32 → ×32767 (chegarada qisiladi).
/// - Bir nechta kanal — faqat birinchisi.
/// - Boshqa chastota — chiziqli qayta namunalash (ehtiyot uchun; platformalar
///   so'ralgan formatni o'zi beradi).
/// - Bo'sh yoki noto'g'ri kadr → null (jim o'tkazib yuboriladi).
abstract final class PcmNormalizer {
  static Int16List? normalize({
    required int sampleRate,
    required int channels,
    required Uint8List data,
    bool float32 = false,
    int targetRate = RecordingFormat.sampleRate,
  }) {
    if (sampleRate <= 0 || channels <= 0 || data.isEmpty || targetRate <= 0) return null;
    final width = float32 ? 4 : 2;
    final stride = width * channels;
    final frames = data.lengthInBytes ~/ stride;
    if (frames == 0) return null;
    final bytes = ByteData.sublistView(data);
    final mono = Int16List(frames);
    for (var i = 0; i < frames; i++) {
      final at = i * stride;
      if (float32) {
        final v = bytes.getFloat32(at, Endian.little);
        mono[i] = v.isNaN
            ? 0
            : v >= 1
            ? 32767
            : v <= -1
            ? -32767
            : (v * 32767).round();
      } else {
        mono[i] = bytes.getInt16(at, Endian.little);
      }
    }
    if (sampleRate == targetRate) return mono;
    return _resample(mono, sampleRate, targetRate);
  }

  static Int16List? _resample(Int16List src, int from, int to) {
    final outLen = src.length * to ~/ from;
    if (outLen <= 0) return null;
    final out = Int16List(outLen);
    final last = src.length - 1;
    for (var j = 0; j < outLen; j++) {
      final pos = j * from / to;
      final i = pos.floor();
      if (i >= last) {
        out[j] = src[last];
        continue;
      }
      final f = pos - i;
      out[j] = (src[i] + (src[i + 1] - src[i]) * f).round();
    }
    return out;
  }
}
