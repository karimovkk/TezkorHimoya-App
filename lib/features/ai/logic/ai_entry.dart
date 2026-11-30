import 'package:tezkor_himoya_app/features/ai/data/models/ai_contract.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_message.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_source.dart';

/// Suhbatdagi element turi.
enum AiEntryKind {
  /// Foydalanuvchi savoli.
  question,

  /// AI javobi.
  answer,

  /// Mehmon limiti tugadi (javob o'rniga xabarnoma).
  guestLimit,

  /// Imkoniyat hisobda hozircha yoqilmagan (402) — neytral izoh, amalsiz.
  unavailable,

  /// So'rov bajarilmadi (tarmoq, server) — "Qayta urinish".
  failure,
}

/// Mehmon limiti sababi (matn kod bo'yicha ilovada tanlanadi — server matni
/// faqat o'zbekcha).
enum AiGuestLimitReason { daily, total, generic }

/// Suhbat ekranidagi bitta element.
class AiEntry {
  const AiEntry._(
    this.kind, {
    this.text = '',
    this.sources = const [],
    this.contracts = const [],
    this.guestReason,
    this.error,
  });

  factory AiEntry.question(String text) => AiEntry._(AiEntryKind.question, text: text);

  factory AiEntry.answer(AiMessage m) =>
      AiEntry._(AiEntryKind.answer, text: m.content, sources: m.sources, contracts: m.contracts);

  factory AiEntry.fromMessage(AiMessage m) => m.isUser ? AiEntry.question(m.content) : AiEntry.answer(m);

  factory AiEntry.guestLimit(AiGuestLimitReason reason) => AiEntry._(AiEntryKind.guestLimit, guestReason: reason);

  factory AiEntry.unavailable() => const AiEntry._(AiEntryKind.unavailable);

  /// [question] — qayta yuboriladigan savol.
  factory AiEntry.failure(Object error, String question) =>
      AiEntry._(AiEntryKind.failure, text: question, error: error);

  final AiEntryKind kind;

  /// Savol yoki javob matni; `failure` uchun — javobsiz qolgan savol.
  final String text;
  final List<AiSource> sources;
  final List<AiContract> contracts;
  final AiGuestLimitReason? guestReason;
  final Object? error;
}
