import 'package:flutter/foundation.dart';

import 'package:tezkor_himoya_app/core/platform/voice_text_channel.dart';

import 'voice_lang.dart';

/// Telefonning nutqni tanish dvigateli (ovozli xabar → matn).
///
/// Asosiysi — [VoiceTextChannel] (iOS 26+: Apple `SpeechAnalyzer` +
/// `DictationTranscriber`, hammasi telefonning o'zida, internetsiz). Testlar
/// [instance] ni soxtasiga almashtiradi (soxta dvigatel faqat `test/` va
/// `integration_test/` da).
abstract class VoiceTextEngine {
  static VoiceTextEngine instance = VoiceTextChannel();

  /// Shu telefonda ishlay oladimi (sinxron, birinchi taxmin): faqat iOS 26+
  /// ilovasi; Android, iOS 15–18 va widget testlarida — false. Aniq javob —
  /// [capabilities] (`engine`).
  bool get supported;

  /// Tillar holati (Apple ro'yxatlaridan, qattiq yozilmagan: o'zbekcha
  /// qo'shilsa — o'zi ishlay boshlaydi).
  Future<VoiceTextCaps> capabilities();

  /// [path] dagi ovoz faylini (ilovaning vaqtinchalik papkasida) [lang]
  /// tilida matnga o'giradi. Hodisalar: [VoiceTextProgress], [VoiceTextPartial],
  /// oxirida bitta [VoiceTextFinished]. Xato — oqimda `VoiceTextException`.
  Stream<VoiceTextEvent> transcribe({required int id, required String path, required VoiceLang lang});

  /// [transcribe] ni to'xtatadi (oqim `cancelled` xatosi bilan tugaydi).
  Future<void> cancel(int id);

  /// Telefon sozlamalarini (ilova sahifasini) ochadi.
  Future<bool> openSettings();
}

/// Dvigatel turi.
enum VoiceTextEngineKind {
  /// iOS 26+ `SpeechAnalyzer`.
  analyzer,

  /// iOS 15–18 `SFSpeechRecognizer` (faqat qurilmada; 1.1-bosqich).
  legacy,

  /// Yo'q.
  none,
}

/// Til holati shu telefonda.
enum VoiceLangStatus {
  /// Tayyor (model o'rnatilgan).
  ready,

  /// Til modeli bir marta yuklab olinadi (Apple'dan; ovoz yuborilmaydi).
  download,

  /// Telefon sozlamasida diktovka tilini o'rnatish kerak.
  setup,

  /// Bu telefonda yo'q.
  unsupported;

  static VoiceLangStatus fromCode(Object? raw) => switch (raw) {
    'ready' => ready,
    'download' => download,
    'setup' => setup,
    _ => unsupported,
  };

  /// Tanlash mumkin (sozlama kerak bo'lsa ham — xabari va "Sozlamalarni ochish" chiqadi).
  bool get selectable => this != unsupported;
}

/// `capabilities` javobi: `{engine, langs: {uz, ru, en}}`.
@immutable
class VoiceTextCaps {
  const VoiceTextCaps({required this.engine, required this.langs});

  /// Dvigatel yo'q (Android, eski iOS, native qism topilmadi).
  static const none = VoiceTextCaps(engine: VoiceTextEngineKind.none, langs: {});

  factory VoiceTextCaps.fromNative(Object? raw) {
    if (raw is! Map) return none;
    final engine = switch (raw['engine']) {
      'analyzer' => VoiceTextEngineKind.analyzer,
      'legacy' => VoiceTextEngineKind.legacy,
      _ => VoiceTextEngineKind.none,
    };
    final langs = raw['langs'];
    return VoiceTextCaps(
      engine: engine,
      langs: {
        for (final l in VoiceLang.values)
          l: langs is Map ? VoiceLangStatus.fromCode(langs[l.code]) : VoiceLangStatus.unsupported,
      },
    );
  }

  final VoiceTextEngineKind engine;
  final Map<VoiceLang, VoiceLangStatus> langs;

  VoiceLangStatus of(VoiceLang lang) =>
      engine == VoiceTextEngineKind.none ? VoiceLangStatus.unsupported : langs[lang] ?? VoiceLangStatus.unsupported;

  /// "Matnga o'girish" ko'rsatiladimi: dvigatel bor va kamida bitta til tanlanadi.
  bool get available => engine != VoiceTextEngineKind.none && VoiceLang.values.any((l) => of(l).selectable);

  @override
  bool operator ==(Object other) => other is VoiceTextCaps && other.engine == engine && mapEquals(other.langs, langs);

  @override
  int get hashCode =>
      Object.hash(engine, Object.hashAllUnordered(langs.entries.map((e) => Object.hash(e.key, e.value))));
}

/// Jarayon bosqichi.
enum VoiceTextPhase {
  /// Til modeli yuklanmoqda.
  model,

  /// Ovoz o'qilmoqda.
  audio,
}

/// [VoiceTextEngine.transcribe] hodisalari.
sealed class VoiceTextEvent {
  const VoiceTextEvent();
}

/// Bosqich va ulush (0..1; null — noma'lum).
final class VoiceTextProgress extends VoiceTextEvent {
  const VoiceTextProgress(this.phase, this.fraction);

  final VoiceTextPhase phase;
  final double? fraction;
}

/// Shu paytgacha tayyor bo'lgan matn (yakuniy bo'laklar yig'indisi).
final class VoiceTextPartial extends VoiceTextEvent {
  const VoiceTextPartial(this.text);

  final String text;
}

/// Tayyor: matn, ishonch (0..1; -1 — noma'lum) va ovoz davomiyligi (s).
final class VoiceTextFinished extends VoiceTextEvent {
  const VoiceTextFinished({required this.text, required this.confidence, required this.seconds});

  final String text;
  final double confidence;
  final double seconds;
}
