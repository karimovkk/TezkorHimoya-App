// Qo'ng'iroq ohanglari (WAV) — deterministik generator:
//
//   dart run tool/call_tones.dart
//
// Natija git'da saqlanadi, qo'lda tahrirlanmaydi:
// - `ios/Runner/Sounds/<nom>.wav` — hammasi. iPhone'dagi kiruvchi qo'ng'iroq
//   jiringlashi ham shu yerdan (`call_ring`): tizim ohangiga o'xshash yumshoq
//   "marimba" arpedjiosi — egasi qarori (2026-11-21): iPhone'da tizimga o'xshash
//   ohang, alohida fayl berilmaydi. Native: `ios/Runner/CallTonesBridge.swift`.
// - `android/app/src/main/res/raw/<nom>.wav` — jiringlashdan boshqasi: Android'da
//   jiringlash telefonning o'z qo'ng'iroq ohangi (`RingtoneManager`). Native:
//   `calls/CallTonesPlugin.kt`.
//
// Ohanglar (kanal `tezkor/call_tones`):
// - `call_ring` — jiringlash: ikki marta besh notali E-major arpedjio, 3 s davr
//   (oxirgi 0,7 s — to'liq jimlik: iOS tizim ovozi har 3 s da qayta chalinadi);
// - `call_ringback` — chaqiruvchiga gudok: 425 Hz, 1,1 s ovoz / 2,4 s jimlik
//   (O'zbekiston va MDH tarmoqlaridagi odatiy gudok; web ham shunday);
// - `call_join` / `call_leave` — kimdir qo'shildi (ko'tariluvchi) / chiqdi (tushuvchi);
// - `call_end` — qo'ng'iroq tugadi (uch nota pastga);
// - `call_new_order` — yangi buyurtma (yorqin, e'tibor tortuvchi);
// - `call_warning` — ogohlantirish (masalan, "2 daqiqa qoldi"): ikki qisqa signal.
//
// Format: WAV (RIFF), PCM 16 bit, mono, 22 050 Hz. Sinus va eksponenta
// o'zimizniki (faqat + − × ÷ va butun songa yaxlitlash): natija har qanday
// mashinada bayt-baybayt bir xil. `test/tool/call_tones_test.dart` diskdagi
// fayllarni generator natijasi bilan solishtiradi — ohangni o'zgartirsangiz,
// skriptni qayta ishga tushiring.
import 'dart:io';
import 'dart:typed_data';

/// Namuna chastotasi (Hz). 22 050 — eng baland ohang (C7 va uning 3,93 marta
/// yuqori qismi, ~8,2 kHz) uchun yetarli, fayllar kichik.
const callToneSampleRate = 22050;

/// iOS ohanglari papkasi (Xcode'da papka havolasi — `Runner.app/Sounds/`).
const callTonesIosDir = 'ios/Runner/Sounds';

/// Android ohanglari papkasi (`R.raw.<nom>`).
const callTonesAndroidDir = 'android/app/src/main/res/raw';

/// Bitta ohang: nomi, davomiyligi, eng baland namunasi va ovozlari.
class CallTone {
  const CallTone(this.name, this.seconds, this.peak, this.voices, {this.android = true});

  /// Fayl nomi (kengaytmasiz): `R.raw.<nom>` va `Sounds/<nom>.wav`.
  final String name;

  /// Fayl davomiyligi (s).
  final double seconds;

  /// Eng baland namuna — to'liq shkalaning ulushi (normallashtirish).
  final double peak;

  final List<ToneVoice> voices;

  /// Android'ga ham yoziladimi (jiringlash — faqat iOS).
  final bool android;

  /// Namunalar soni.
  int get length => (seconds * callToneSampleRate).round();
}

/// Ohangning bir ovozi (nota yoki signal).
sealed class ToneVoice {
  const ToneVoice(this.at);

  /// Boshlanish vaqti (s).
  final double at;

  /// [buffer] ga qo'shadi.
  void addTo(Float64List buffer);
}

/// Yumshoq "marimba" notasi: asosiy ton va ikki yuqori qism (marimba
/// plastinkasidagidek 1 : 3,93 : 9,54), har biri o'z tezligida so'nadi.
/// Boshida 4 ms yumshoq kirish (chertish eshitilmasin), oxirida 0,25 s
/// "damper" — nota [length] da aniq nolga tushadi.
class Mallet extends ToneVoice {
  const Mallet(super.at, this.hz, this.gain, {this.decay = 0.3, this.length = 0.9});

  final double hz;
  final double gain;

  /// Asosiy tonning so'nish vaqti doimiysi (s).
  final double decay;

  /// Nota uzunligi (s) — shundan keyin jimlik.
  final double length;

  static const _attack = 0.004;
  static const _damper = 0.25;

  /// (chastota nisbati, nisbiy balandlik, so'nish ulushi).
  static const _partials = [(1.0, 1.0, 1.0), (3.932, 0.18, 0.22), (9.538, 0.05, 0.08)];

  @override
  void addTo(Float64List buffer) {
    final start = (at * callToneSampleRate).round();
    final count = (length * callToneSampleRate).round();
    for (var i = 0; i < count; i++) {
      final n = start + i;
      if (n >= buffer.length) break;
      final t = i / callToneSampleRate;
      var env = 1.0;
      if (t < _attack) env *= raisedCosine(t / _attack);
      final left = length - t;
      if (left < _damper) env *= raisedCosine(left / _damper);
      var sum = 0.0;
      for (final (ratio, level, decayShare) in _partials) {
        final f = hz * ratio;
        // Nyquist'ga yaqin qismlar tashlanadi (aliasing bo'lmasin).
        if (f > 0.45 * callToneSampleRate) continue;
        sum += level * detExp(-t / (decay * decayShare)) * detSin(_phase(f, i));
      }
      buffer[n] += gain * env * sum;
    }
  }
}

/// Toza signal (sinus, ixtiyoriy ikkinchi garmonika), ikki chetida
/// [ramp] uzunlikdagi yumshoq kirish va chiqish.
class Beep extends ToneVoice {
  const Beep(super.at, this.hz, this.length, this.gain, {this.ramp = 0.012, this.harmonic = 0.0});

  final double hz;
  final double length;
  final double gain;
  final double ramp;

  /// Ikkinchi garmonika balandligi (0 — toza sinus).
  final double harmonic;

  @override
  void addTo(Float64List buffer) {
    final start = (at * callToneSampleRate).round();
    final count = (length * callToneSampleRate).round();
    for (var i = 0; i <= count; i++) {
      final n = start + i;
      if (n >= buffer.length) break;
      final t = i / callToneSampleRate;
      var env = 1.0;
      if (t < ramp) env *= raisedCosine(t / ramp);
      final left = length - t;
      if (left < ramp) env *= raisedCosine(left / ramp);
      var v = detSin(_phase(hz, i));
      if (harmonic > 0) v += harmonic * detSin(_phase(2 * hz, i));
      buffer[n] += gain * env * v;
    }
  }
}

// Notalar (Hz, teng temperatsiya, A4 = 440).
const _c5 = 523.2511306011972;
const _e5 = 659.2551138257398;
const _g5 = 783.9908719634985;
const _gs5 = 830.6093951598903;
const _a5 = 880.0;
const _b5 = 987.7666025122483;
const _c6 = 1046.5022612023945;
const _e6 = 1318.5102276514797;
const _g6 = 1567.981743926997;
const _c7 = 2093.004522404789;

/// Jiringlash: besh notali E-major arpedjio (E5 B5 G#5 E6 B5), 0 va 1 s da.
List<ToneVoice> _ringBursts() {
  const notes = [(0.0, _e5, 1.0), (0.1, _b5, 0.75), (0.2, _gs5, 0.8), (0.3, _e6, 0.85), (0.4, _b5, 0.7)];
  return [
    for (final burst in const [0.0, 1.0])
      for (final (dt, hz, gain) in notes) Mallet(burst + dt, hz, gain, decay: 0.3, length: 0.9),
  ];
}

/// Yangi buyurtma: C6 E6 G6 C7, ikki marta.
List<ToneVoice> _newOrderFigure() {
  const notes = [(0.0, _c6, 0.8), (0.08, _e6, 0.8), (0.16, _g6, 0.85), (0.24, _c7, 1.0)];
  return [
    for (final start in const [0.0, 0.7])
      for (final (dt, hz, gain) in notes) Mallet(start + dt, hz, gain, decay: 0.28, length: 0.6),
  ];
}

/// Barcha ohanglar (tartibi — fayllar ro'yxati).
final List<CallTone> callTones = [
  CallTone('call_ring', 3.0, 0.85, _ringBursts(), android: false),
  CallTone('call_ringback', 3.5, 0.35, const [Beep(0, 425, 1.1, 1.0, ramp: 0.02)]),
  CallTone('call_join', 0.6, 0.45, const [
    Mallet(0, _g5, 0.85, decay: 0.16, length: 0.45),
    Mallet(0.09, _c6, 1.0, decay: 0.18, length: 0.5),
  ]),
  CallTone('call_leave', 0.6, 0.45, const [
    Mallet(0, _c6, 1.0, decay: 0.16, length: 0.45),
    Mallet(0.09, _g5, 0.85, decay: 0.18, length: 0.5),
  ]),
  CallTone('call_end', 1.0, 0.5, const [
    Mallet(0, _g5, 1.0, decay: 0.2, length: 0.5),
    Mallet(0.15, _e5, 0.9, decay: 0.2, length: 0.5),
    Mallet(0.3, _c5, 0.95, decay: 0.25, length: 0.65),
  ]),
  CallTone('call_new_order', 1.6, 0.85, _newOrderFigure()),
  CallTone('call_warning', 0.5, 0.6, const [
    Beep(0, _a5, 0.14, 1.0, harmonic: 0.12),
    Beep(0.26, _a5, 0.14, 1.0, harmonic: 0.12),
  ]),
];

/// Ohang namunalari (PCM 16 bit). Eng baland namuna — `tone.peak` ulushi.
Int16List renderCallTone(CallTone tone) {
  final mix = Float64List(tone.length);
  for (final v in tone.voices) {
    v.addTo(mix);
  }
  var peak = 0.0;
  for (final s in mix) {
    final a = s < 0 ? -s : s;
    if (a > peak) peak = a;
  }
  final out = Int16List(mix.length);
  if (peak == 0) return out;
  final scale = tone.peak * 32767 / peak;
  for (var i = 0; i < mix.length; i++) {
    final v = (mix[i] * scale).round();
    out[i] = v > 32767 ? 32767 : (v < -32768 ? -32768 : v);
  }
  return out;
}

/// WAV fayli (RIFF, PCM 16 bit, mono).
Uint8List callToneWav(CallTone tone) => wavBytes(renderCallTone(tone));

/// PCM 16 bit mono namunalardan WAV (44 baytli sarlavha + ma'lumot).
Uint8List wavBytes(Int16List pcm, {int sampleRate = callToneSampleRate}) {
  final dataSize = pcm.length * 2;
  final b = ByteData(44 + dataSize);
  void ascii(int at, String s) {
    for (var i = 0; i < s.length; i++) {
      b.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  b.setUint32(4, 36 + dataSize, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  b.setUint32(16, 16, Endian.little); // fmt bo'lagi uzunligi
  b.setUint16(20, 1, Endian.little); // PCM
  b.setUint16(22, 1, Endian.little); // mono
  b.setUint32(24, sampleRate, Endian.little);
  b.setUint32(28, sampleRate * 2, Endian.little); // bayt/s
  b.setUint16(32, 2, Endian.little); // blok
  b.setUint16(34, 16, Endian.little); // bit
  ascii(36, 'data');
  b.setUint32(40, dataSize, Endian.little);
  for (var i = 0; i < pcm.length; i++) {
    b.setInt16(44 + i * 2, pcm[i], Endian.little);
  }
  return b.buffer.asUint8List();
}

// ── Deterministik matematika ─────────────────────────────────────────────

const _pi = 3.141592653589793;
const _twoPi = 6.283185307179586;
const _halfPi = 1.5707963267948966;

/// `2π · frac(hz · i / sr)` — fazani har namunada butun sondan hisoblaydi
/// (uzun ohangda xato yig'ilmaydi).
double _phase(double hz, int i) {
  final cycles = hz * i / callToneSampleRate;
  return _twoPi * (cycles - cycles.floorToDouble());
}

/// Sinus: [−π/2, π/2] ga keltirib, Teylor qatori (x²¹ gacha, xato < 1e-15).
/// Faqat + − × ÷ — libm'ga bog'liq emas.
double detSin(double x) {
  var r = x - _twoPi * (x / _twoPi).roundToDouble();
  if (r > _halfPi) {
    r = _pi - r;
  } else if (r < -_halfPi) {
    r = -_pi - r;
  }
  final r2 = r * r;
  // Horner: 1/(2k+1)! ishoralari almashib.
  var sum = 1 / 51090942171709440000.0; // 1/21!
  sum = -1 / 121645100408832000.0 + r2 * sum; // 1/19!
  sum = 1 / 355687428096000.0 + r2 * sum; // 1/17!
  sum = -1 / 1307674368000.0 + r2 * sum; // 1/15!
  sum = 1 / 6227020800.0 + r2 * sum; // 1/13!
  sum = -1 / 39916800.0 + r2 * sum; // 1/11!
  sum = 1 / 362880.0 + r2 * sum; // 1/9!
  sum = -1 / 5040.0 + r2 * sum; // 1/7!
  sum = 1 / 120.0 + r2 * sum; // 1/5!
  sum = -1 / 6.0 + r2 * sum; // 1/3!
  sum = 1.0 + r2 * sum;
  return r * sum;
}

/// Eksponenta (x ≤ 0): x/2ᵏ ni |·| ≤ 1/32 gacha kichraytirib, Teylor
/// (10 had), keyin k marta kvadrat. Faqat + − × ÷.
double detExp(double x) {
  if (x > 0) throw ArgumentError.value(x, 'x', 'faqat x ≤ 0');
  if (x < -60) return 0;
  var y = x;
  var k = 0;
  while (y < -0.03125) {
    y /= 2;
    k++;
  }
  var term = 1.0;
  var sum = 1.0;
  for (var i = 1; i <= 10; i++) {
    term = term * y / i;
    sum += term;
  }
  for (var i = 0; i < k; i++) {
    sum *= sum;
  }
  return sum;
}

/// 0 → 0, 1 → 1, orasi silliq (yarim kosinus): ½ − ½·cos(πx).
double raisedCosine(double x) {
  if (x <= 0) return 0;
  if (x >= 1) return 1;
  return 0.5 - 0.5 * detSin(_pi * x + _halfPi);
}

/// Fayllar yo'li: iOS — hammasi, Android — `tone.android` bo'lsa.
Map<String, CallTone> callToneFiles() => {
  for (final t in callTones) ...{
    '$callTonesIosDir/${t.name}.wav': t,
    if (t.android) '$callTonesAndroidDir/${t.name}.wav': t,
  },
};

void main() {
  for (final MapEntry(key: path, value: tone) in callToneFiles().entries) {
    final file = File(path);
    file.parent.createSync(recursive: true);
    final bytes = callToneWav(tone);
    file.writeAsBytesSync(bytes);
    stdout.writeln('${path.padRight(52)} ${(bytes.length / 1024).toStringAsFixed(1)} KB');
  }
}
