import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_context.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_reply.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_failure.dart';

enum LawyerAiTurnStatus { sending, done, failed, stopped }

/// Taklifni qoralama sifatida saqlash holati (web `CopilotActionState`).
enum LawyerAiSaveState { saving, saved, confirmationRequired, notExecuted, error }

/// Bitta taklifning saqlash natijasi.
class LawyerAiSave {
  const LawyerAiSave(this.state, {this.message = '', this.failure});

  final LawyerAiSaveState state;

  /// Backend izohi ('' — yo'q; ilova o'z matnini ko'rsatadi).
  final String message;

  /// Xato bo'lsa — sababi.
  final LawyerAiFailure? failure;
}

/// Javobga baho (web `CopilotFeedback`).
class LawyerAiFeedback {
  const LawyerAiFeedback({required this.rating, this.useful, this.comment = ''});

  /// 1–5.
  final int rating;

  /// "Foydali" (null — tanlanmagan).
  final bool? useful;
  final String comment;
}

/// Bitta savol va unga javob (yoki xato).
class LawyerAiTurn {
  const LawyerAiTurn({
    required this.id,
    required this.ask,
    required this.status,
    required this.startedAt,
    this.reply,
    this.failure,
    this.surface = LawyerAiSurface.dashboard,
    this.entity,
    this.saves = const {},
    this.feedback,
  });

  /// Ilova ichidagi kalit (ro'yxat va qayta urinish uchun).
  final String id;

  /// Savol — foydalanuvchi yozgani (o'girilmaydi).
  final String ask;
  final LawyerAiTurnStatus status;

  /// Oxirgi urinish boshlangan vaqt (kutish soati).
  final DateTime startedAt;
  final LawyerAiReply? reply;
  final LawyerAiFailure? failure;

  /// Savol berilgan sahifa.
  final LawyerAiSurface surface;

  /// Savol bog'langan ish (kontekst uzilgan bo'lsa — null).
  final LawyerAiEntity? entity;

  /// Takliflarni saqlash: taklif id si → natija.
  final Map<String, LawyerAiSave> saves;

  /// Yuborilgan baho (null — hali baholanmagan).
  final LawyerAiFeedback? feedback;

  LawyerAiTurn copyWith({
    LawyerAiTurnStatus? status,
    DateTime? startedAt,
    LawyerAiReply? reply,
    LawyerAiFailure? failure,
    bool clearFailure = false,
    Map<String, LawyerAiSave>? saves,
    LawyerAiFeedback? feedback,
  }) => LawyerAiTurn(
    id: id,
    ask: ask,
    status: status ?? this.status,
    startedAt: startedAt ?? this.startedAt,
    reply: reply ?? this.reply,
    failure: clearFailure ? null : (failure ?? this.failure),
    surface: surface,
    entity: entity,
    saves: saves ?? this.saves,
    feedback: feedback ?? this.feedback,
  );
}

/// TH AI suhbati (faqat xotirada: sahifa yopilsa yo'qoladi).
class LawyerAiState {
  const LawyerAiState({required this.sessionId, this.turns = const [], this.attached = true});

  /// Backend `session_id` — "Yangi suhbat"gacha bir xil.
  final String sessionId;
  final List<LawyerAiTurn> turns;

  /// Savollar sahifadagi ishga bog'langanmi ("Kontekstni uzish" — false).
  final bool attached;

  /// Javob kutilmoqda (bir vaqtda bitta savol).
  bool get sending => turns.any((t) => t.status == LawyerAiTurnStatus.sending);

  LawyerAiState copyWith({List<LawyerAiTurn>? turns, bool? attached}) =>
      LawyerAiState(sessionId: sessionId, turns: turns ?? this.turns, attached: attached ?? this.attached);
}
