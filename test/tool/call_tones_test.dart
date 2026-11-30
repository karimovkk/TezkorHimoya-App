import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/call_tones.dart';

/// `tool/call_tones.dart` ohanglari: WAV sarlavhasi, davomiylik, chastota,
/// jimlik va diskdagi fayllar generator bilan bir xilligi.
void main() {
  CallTone tone(String name) => callTones.firstWhere((t) => t.name == name);

  /// WAV'dan namunalar (sarlavha tekshirilgan holda).
  Int16List pcmOf(Uint8List bytes) {
    final b = ByteData.sublistView(bytes);
    return Int16List.fromList([for (var i = 44; i < bytes.length; i += 2) b.getInt16(i, Endian.little)]);
  }

  /// [from, to) oralig'idagi namunalar (s).
  List<int> slice(Int16List pcm, double from, double to) =>
      pcm.sublist((from * callToneSampleRate).round(), math.min(pcm.length, (to * callToneSampleRate).round()));

  /// Gyortsel: [hz] chastotadagi energiya (nisbiy).
  double goertzel(List<int> samples, double hz) {
    final k = 2 * math.cos(2 * math.pi * hz / callToneSampleRate);
    var s1 = 0.0;
    var s2 = 0.0;
    for (final x in samples) {
      final s0 = x + k * s1 - s2;
      s2 = s1;
      s1 = s0;
    }
    return s1 * s1 + s2 * s2 - k * s1 * s2;
  }

  /// Musbat ↔ manfiy almashishlar (nollar o'tkazib yuboriladi).
  int signChanges(List<int> samples) {
    var last = 0;
    var count = 0;
    for (final s in samples) {
      if (s == 0) continue;
      final sign = s > 0 ? 1 : -1;
      if (last != 0 && sign != last) count++;
      last = sign;
    }
    return count;
  }

  int peakOf(Iterable<int> samples) => samples.fold(0, (m, s) => math.max(m, s.abs()));

  test('every file is a 16-bit mono PCM WAV with a consistent header', () {
    for (final t in callTones) {
      final bytes = callToneWav(t);
      final b = ByteData.sublistView(bytes);
      String ascii(int at) => String.fromCharCodes(bytes.sublist(at, at + 4));
      expect(ascii(0), 'RIFF', reason: t.name);
      expect(b.getUint32(4, Endian.little), bytes.length - 8, reason: t.name);
      expect(ascii(8), 'WAVE', reason: t.name);
      expect(ascii(12), 'fmt ', reason: t.name);
      expect(b.getUint32(16, Endian.little), 16, reason: t.name);
      expect(b.getUint16(20, Endian.little), 1, reason: '${t.name}: PCM');
      expect(b.getUint16(22, Endian.little), 1, reason: '${t.name}: mono');
      expect(b.getUint32(24, Endian.little), callToneSampleRate, reason: t.name);
      expect(b.getUint32(28, Endian.little), callToneSampleRate * 2, reason: t.name);
      expect(b.getUint16(32, Endian.little), 2, reason: t.name);
      expect(b.getUint16(34, Endian.little), 16, reason: t.name);
      expect(ascii(36), 'data', reason: t.name);
      expect(b.getUint32(40, Endian.little), t.length * 2, reason: t.name);
      expect(bytes.length, 44 + t.length * 2, reason: t.name);
    }
  });

  test('durations: ring period 3 s, ringback 3.5 s, short tones under 2 s', () {
    expect(tone('call_ring').length, 3 * callToneSampleRate);
    expect(tone('call_ringback').length, (3.5 * callToneSampleRate).round());
    for (final t in callTones.where((t) => t.name != 'call_ring' && t.name != 'call_ringback')) {
      expect(t.seconds, inInclusiveRange(0.3, 2.0), reason: t.name);
    }
  });

  test('ringback: 425 Hz for 1.1 s, then 2.4 s of exact silence', () {
    final pcm = pcmOf(callToneWav(tone('call_ringback')));
    final on = slice(pcm, 0, 1.1);
    // 425 Hz × 1,1 s × 2 o'tish.
    expect(signChanges(on), inInclusiveRange(933, 937));
    final at425 = goertzel(on, 425);
    expect(at425, greaterThan(goertzel(on, 400) * 50));
    expect(at425, greaterThan(goertzel(on, 450) * 50));
    // Ovoz chegarasi: oxirgi nol bo'lmagan namuna 1,1 s atrofida.
    final lastSound = pcm.lastIndexWhere((s) => s != 0) / callToneSampleRate;
    expect(lastSound, closeTo(1.1, 0.005));
    expect(slice(pcm, 1.101, 3.5).every((s) => s == 0), isTrue);
    expect(peakOf(pcm), closeTo(0.35 * 32767, 2));
  });

  test('ring: soft E-major arpeggio, two bursts and a silent tail for looping', () {
    final pcm = pcmOf(callToneWav(tone('call_ring')));
    expect(peakOf(pcm), closeTo(0.85 * 32767, 2));
    // Oxirgi 0,65 s — to'liq jimlik (iOS tizim ovozi har 3 s da qayta chalinadi,
    // ustma-ust tushsa faqat jimlik kesiladi).
    expect(slice(pcm, 2.35, 3.0).every((s) => s == 0), isTrue);
    // Ikki "zarba": 0 va 1 s da boshlanadi, ikkalasi bir xil kuchli.
    final first = slice(pcm, 0, 1.0);
    final second = slice(pcm, 1.0, 2.0);
    expect(peakOf(first), greaterThan(20000));
    expect(peakOf(second), greaterThan(20000));
    // Asosiy notalar (E5, B5) eshitiladi, ular orasidagi begona chastota — yo'q.
    final head = slice(pcm, 0, 0.1);
    expect(goertzel(head, 659.26), greaterThan(goertzel(head, 600) * 20));
    final b5 = slice(pcm, 0.1, 0.2);
    expect(goertzel(b5, 987.77), greaterThan(goertzel(b5, 900) * 10));
  });

  test('warning: two 880 Hz beeps', () {
    final pcm = pcmOf(callToneWav(tone('call_warning')));
    final beep = slice(pcm, 0, 0.14);
    expect(goertzel(beep, 880), greaterThan(goertzel(beep, 800) * 50));
    expect(slice(pcm, 0.145, 0.255).every((s) => s == 0), isTrue);
    expect(peakOf(slice(pcm, 0.26, 0.40)), greaterThan(15000));
  });

  test('join rises, leave falls, end descends', () {
    double pitchAt(String name, double from, double to, List<double> candidates) {
      final seg = slice(pcmOf(callToneWav(tone(name))), from, to);
      return candidates.reduce((a, b) => goertzel(seg, a) >= goertzel(seg, b) ? a : b);
    }

    const g5 = 783.99;
    const c6 = 1046.5;
    expect(pitchAt('call_join', 0, 0.08, const [g5, c6]), g5);
    expect(pitchAt('call_join', 0.2, 0.4, const [g5, c6]), c6);
    expect(pitchAt('call_leave', 0, 0.08, const [g5, c6]), c6);
    expect(pitchAt('call_leave', 0.2, 0.4, const [g5, c6]), g5);
    expect(pitchAt('call_end', 0, 0.14, const [783.99, 659.26, 523.25]), 783.99);
    expect(pitchAt('call_end', 0.4, 0.8, const [783.99, 659.26, 523.25]), 523.25);
  });

  test('every tone starts and ends at zero (no click) and stays below full scale', () {
    for (final t in callTones) {
      final pcm = renderCallTone(t);
      expect(pcm.first, 0, reason: t.name);
      expect(pcm.last, 0, reason: t.name);
      expect(peakOf(pcm), lessThanOrEqualTo(0.85 * 32767 + 1), reason: t.name);
    }
  });

  test('generation is deterministic', () {
    for (final t in callTones) {
      expect(callToneWav(t), callToneWav(t), reason: t.name);
    }
  });

  test('own sine and exponent match dart:math', () {
    for (var i = 0; i <= 4000; i++) {
      final x = -40 + 80 * i / 4000;
      expect(detSin(x), closeTo(math.sin(x), 1e-12));
      final y = -50 * i / 4000;
      expect(detExp(y), closeTo(math.exp(y), 1e-12 * math.max(1, math.exp(y))));
    }
  });

  test('files on disk are up to date (run `dart run tool/call_tones.dart`)', () {
    final files = callToneFiles();
    // iOS — hammasi, Android — jiringlashsiz (u yerda telefonning o'z ohangi).
    expect(files.keys.where((p) => p.startsWith(callTonesIosDir)), hasLength(callTones.length));
    expect(files.keys.where((p) => p.contains('res/raw/call_ring.wav')), isEmpty);
    for (final MapEntry(key: path, value: t) in files.entries) {
      final file = File(path);
      expect(file.existsSync(), isTrue, reason: '$path yo\'q — dart run tool/call_tones.dart');
      expect(file.readAsBytesSync(), callToneWav(t), reason: '$path eskirgan — dart run tool/call_tones.dart');
    }
  });
}
