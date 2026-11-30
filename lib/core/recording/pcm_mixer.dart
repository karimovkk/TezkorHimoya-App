import 'dart:math' as math;
import 'dart:typed_data';

import 'package:tezkor_himoya_app/core/recording/pcm_fifo.dart';
import 'package:tezkor_himoya_app/core/recording/recording_format.dart';

/// Bir nechta ovoz manbaini (mening mikrofonim va har suhbatdosh) devor
/// soati bo'yicha bitta mono oqimga aralashtiradi.
///
/// Har manbaning navbati ([PcmFifo]) va ikki belgisi bor:
/// - `primed` — manba [latency] miqdorida ovoz yig'gan va oqimga qo'shilgan.
///   Yig'maguncha (yangi yoki uzilib qolgan manba) jimlik beradi va hech
///   narsa olinmaydi — shunda manbalar o'z vaqtiga mos joyga tushadi;
/// - `ending` — manba yopildi ([end]): qolgani oxirigacha yoziladi, keyin
///   manba o'chadi.
///
/// [due] — shu paytgacha yozilishi kerak bo'lgan, hali yozilmagan namunalar
/// ([latency] orqada). [pull] shuncha namunani yig'ib (Int32), int16 ga
/// qisadi. [drain] — to'xtatishda: hamma manba oxirigacha, jami davomiylik
/// devor soatiga teng.
class PcmMixer {
  PcmMixer({
    this.sampleRate = RecordingFormat.sampleRate,
    Duration latency = RecordingFormat.latency,
    Duration maxBuffer = RecordingFormat.maxBuffer,
  }) : latencySamples = _samples(latency, sampleRate),
       maxBufferSamples = _samples(maxBuffer, sampleRate);

  final int sampleRate;
  final int latencySamples;
  final int maxBufferSamples;

  final _sources = <String, _MixSource>{};
  int _written = 0;

  /// Shu paytgacha chiqarilgan namunalar.
  int get written => _written;

  /// Hozirgi manbalar kalitlari.
  Iterable<String> get keys => _sources.keys;

  /// Manba navbatidagi namunalar soni (testlar uchun).
  int bufferedOf(String key) => _sources[key]?.fifo.length ?? 0;

  /// Manba oqimga qo'shilganmi (testlar uchun).
  bool primedOf(String key) => _sources[key]?.primed ?? false;

  static int _samples(Duration d, int rate) => d.inMicroseconds * rate ~/ Duration.microsecondsPerSecond;

  /// Manbadan kelgan namunalar. Navbat [maxBufferSamples] dan oshsa, eskisi
  /// [latencySamples] qolguncha tashlanadi.
  void push(String key, Int16List pcm) {
    if (pcm.isEmpty) return;
    final s = _sources.putIfAbsent(key, _MixSource.new);
    s.ending = false;
    s.fifo.add(pcm);
    if (s.fifo.length > maxBufferSamples) s.fifo.dropOldest(s.fifo.length - latencySamples);
  }

  /// Manba yopildi: qolgani yoziladi, bo'shagach o'chadi.
  void end(String key) {
    final s = _sources[key];
    if (s == null) return;
    if (s.fifo.isEmpty) {
      _sources.remove(key);
    } else {
      s.ending = true;
    }
  }

  /// Manba darhol o'chadi (qolgani tashlanadi).
  void remove(String key) => _sources.remove(key);

  /// [elapsed] (yozuv boshidan devor soati) bo'yicha hali yozilmagan namunalar.
  int due(Duration elapsed) => math.max(0, _samples(elapsed - _latency, sampleRate) - _written);

  Duration get _latency => Duration(microseconds: latencySamples * Duration.microsecondsPerSecond ~/ sampleRate);

  /// [n] namuna aralashmasi.
  Int16List pull(int n) {
    if (n <= 0) return Int16List(0);
    final acc = Int32List(n);
    List<String>? gone;
    for (final e in _sources.entries) {
      final s = e.value;
      if (!s.primed && !s.ending && s.fifo.length < latencySamples) continue;
      final got = s.fifo.takeInto(acc, n);
      // Yetmadi — qolgani jimlik; manba qaytadan yig'adi.
      s.primed = got >= n;
      if (s.ending && s.fifo.isEmpty) (gone ??= []).add(e.key);
    }
    gone?.forEach(_sources.remove);
    _written += n;
    return _clamp(acc);
  }

  /// To'xtatish: [elapsed] gacha qolgan hamma namuna (oqimga qo'shilmagan
  /// manbalar ham). Keyin aralashtirgich bo'sh.
  Int16List drain(Duration elapsed) {
    final n = math.max(0, _samples(elapsed, sampleRate) - _written);
    final acc = Int32List(n);
    for (final s in _sources.values) {
      s.fifo.takeInto(acc, n);
    }
    _sources.clear();
    _written += n;
    return _clamp(acc);
  }

  static Int16List _clamp(Int32List acc) {
    final out = Int16List(acc.length);
    for (var i = 0; i < acc.length; i++) {
      final v = acc[i];
      out[i] = v > 32767
          ? 32767
          : v < -32768
          ? -32768
          : v;
    }
    return out;
  }
}

class _MixSource {
  final fifo = PcmFifo();
  bool primed = false;
  bool ending = false;
}
