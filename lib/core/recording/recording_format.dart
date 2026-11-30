import 'package:livekit_client/livekit_client.dart' as lk;

/// Uchrashuv yozuvining formati va vaqt qoidalari (2026-11-21, 8-band).
///
/// Fayl — WAV, PCM 16 bit, mono, 16 kHz (1 daqiqa ≈ 1,9 MB). Ovoz LiveKit'ning
/// o'z PCM oqimidan olinadi ([rendererOptions]) va telefonda aralashtiriladi —
/// internetga hech narsa yuborilmaydi.
abstract final class RecordingFormat {
  static const sampleRate = 16000;
  static const channels = 1;
  static const bitsPerSample = 16;

  /// Bir soniya ovoz necha bayt (32 000).
  static const bytesPerSecond = sampleRate * channels * bitsPerSample ~/ 8;

  /// Bir millisekund ovoz necha bayt (32).
  static const bytesPerMs = bytesPerSecond ~/ 1000;

  /// WAV sarlavhasi (kanonik, 44 bayt).
  static const headerBytes = 44;

  /// Aralashtirgich shu oraliqda faylga yozadi.
  static const tick = Duration(milliseconds: 100);

  /// Manbalar orasidagi kechikishni tekislash uchun bufer (ovoz shuncha
  /// orqada yoziladi; to'xtatishda hammasi oxirigacha yoziladi).
  static const latency = Duration(milliseconds: 400);

  /// Bitta manba buferi bundan oshsa, eski qismi tashlanadi ([latency] gacha).
  static const maxBuffer = Duration(milliseconds: 1500);

  /// Sarlavhadagi o'lchamlar shuncha ovozda bir marta yangilanadi — ilova
  /// to'satdan yopilsa, ko'pi bilan shuncha yo'qoladi.
  static const headerSyncEvery = Duration(seconds: 2);

  /// Eng uzun yozuv — keyin o'zi to'xtaydi va saqlanadi.
  static const maxLength = Duration(hours: 4);

  /// Bundan qisqa yozuv saqlanmaydi.
  static const minLength = Duration(seconds: 1);

  /// Boshlangandan keyin shuncha vaqt ichida HECH bir manbadan kadr kelmasa —
  /// yozuv to'xtatiladi va o'chiriladi (keyingi jimliklar — jimlik bo'lib yoziladi).
  static const noAudioAbortAfter = Duration(seconds: 6);

  static const mime = 'audio/wav';
  static const extension = 'wav';

  /// LiveKit'dan aynan shu formatda so'raladi (standart 24 kHz — o'zimiz
  /// so'ramasak boshqa format keladi).
  static const rendererOptions = lk.AudioRendererOptions(
    sampleRate: sampleRate,
    channels: channels,
    format: lk.AudioFormat.Int16,
  );

  /// [d] davomiylikdagi namunalar soni (pastga yaxlitlanadi).
  static int samplesFor(Duration d) => d.inMicroseconds * sampleRate ~/ Duration.microsecondsPerSecond;

  /// Namunalar sonidan millisekundlar.
  static int msForSamples(int samples) => samples * 1000 ~/ sampleRate;

  /// Ovoz baytlaridan millisekundlar.
  static int msForBytes(int bytes) => bytes ~/ bytesPerMs;
}
