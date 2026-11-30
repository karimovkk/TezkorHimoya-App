import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/recording/meeting_recording.dart';

/// Mening yozuvim holati.
sealed class RecMine {
  const RecMine();
}

final class RecIdle extends RecMine {
  const RecIdle();
}

/// Mijoz: advokat ruxsati kutilmoqda ([left] soniya qoldi).
final class RecRequesting extends RecMine {
  const RecRequesting({required this.left});

  final int left;
}

/// Advokat: mijoz(lar) roziligi kutilmoqda.
final class RecConsenting extends RecMine {
  const RecConsenting({
    required this.id,
    required this.waitingFor,
    required this.left,
    this.seen = const {},
    this.consented = const {},
    this.notified = const {},
  });

  /// So'rov id'si (8 hex).
  final String id;

  /// Javobi kutilayotgan ilovadagi mijozlar (identity → ism).
  final Map<String, String> waitingFor;

  /// So'rovni olganini bildirgan (ilovadagi) mijozlar.
  final Set<String> seen;

  /// Rozi bo'lganlar.
  final Map<String, String> consented;

  /// Veb-saytdagi mijozlar — rozilik so'ralmaydi, faqat belgi ko'radi
  /// (2026-11-21, egasi qarori: "Web kabi yozilsin").
  final Map<String, String> notified;

  final int left;
}

/// Boshlanmoqda (xabar yuborilmoqda, fayl ochilmoqda).
final class RecStarting extends RecMine {
  const RecStarting();
}

final class RecRecording extends RecMine {
  const RecRecording({required this.startedAt});

  final DateTime startedAt;
}

/// To'xtatilmoqda (fayl saqlanmoqda).
final class RecStopping extends RecMine {
  const RecStopping();
}

/// Menga kelgan so'rov kartasi (qo'ng'iroq ekranida, oyna emas).
sealed class RecPrompt {
  const RecPrompt({required this.identity, required this.name, required this.expiresAt, required this.left});

  /// So'ragan ishtirokchi.
  final String identity;
  final String name;
  final DateTime expiresAt;

  /// Qolgan soniya (bitta umumiy soat bilan yangilanadi).
  final int left;

  RecPrompt withLeft(int left);
}

/// Men advokatman: mijoz ruxsat so'rayapti (35 s).
final class ApproverAsk extends RecPrompt {
  const ApproverAsk({
    required super.identity,
    required super.name,
    required super.expiresAt,
    required super.left,
    this.mode = 'audio',
  });

  final String mode;

  @override
  ApproverAsk withLeft(int left) =>
      ApproverAsk(identity: identity, name: name, expiresAt: expiresAt, left: left, mode: mode);
}

/// Men mijozman: advokat rozilik so'rayapti (30 s).
final class ConsentRequest extends RecPrompt {
  const ConsentRequest({
    required this.id,
    required super.identity,
    required super.name,
    required super.expiresAt,
    required super.left,
  });

  final String id;

  @override
  ConsentRequest withLeft(int left) =>
      ConsentRequest(id: id, identity: identity, name: name, expiresAt: expiresAt, left: left);
}

/// Saqlangan yozuv (qo'ng'iroq ekranidagi karta va tugagandan keyingi xabar).
@immutable
class RecDone {
  const RecDone({required this.recording, this.path});

  final MeetingRecording recording;

  /// Ovoz fayli (ulashish uchun; null — noma'lum).
  final String? path;

  String get id => recording.id;
  int get durationMs => recording.durationMs;
  int get sizeBytes => recording.sizeBytes;
}

/// Bir martalik xabar turi (qisqa xabar — SnackBar).
enum RecNoticeKind {
  needApprover,
  noAnswer,
  webClient,
  deniedBy,
  allowedBy,
  consentGiven,
  consentRefused,
  refusedStopped,

  /// Yozuv saqlangach ilovadagi mijoz rad etdi — fayl o'chirildi.
  refusedDeleted,

  /// ...lekin faylni o'chirib bo'lmadi (foydalanuvchi o'zi o'chirsin).
  refusedDeleteFailed,
  notifyFailed,
  failed,
  noAudio,
  tooShort,
  diskFull,
  limit,
  startedBy,
  stoppedBy,
  newcomer,
}

/// Bir martalik xabar: [seq] har yangisida oshadi.
@immutable
class RecNotice {
  const RecNotice(this.kind, {this.name = '', required this.seq});

  final RecNoticeKind kind;

  /// Ism(lar) ('' — "Kimdir").
  final String name;
  final int seq;

  @override
  bool operator ==(Object other) => other is RecNotice && other.seq == seq && other.kind == kind;

  @override
  int get hashCode => Object.hash(kind, seq);
}

/// Boshlash oynasining turi (kim bilan ekanimga qarab).
enum RecAudience {
  /// Advokat, xonada mijoz bor — rozilik so'raladi.
  sellerWithClients,

  /// Advokat, mijoz yo'q — darhol.
  sellerAlone,

  /// Mijoz, advokat bor — ruxsat so'raladi.
  client,

  /// Mijoz, advokat yo'q — yozib bo'lmaydi.
  clientNoApprover,
}

/// Qo'ng'iroqdagi yozib olish holati (`CallViewState.rec`).
@immutable
class CallRecState {
  const CallRecState({
    this.mine = const RecIdle(),
    this.prompts = const [],
    this.recBy = const {},
    this.done,
    this.notice,
    this.audience = RecAudience.sellerAlone,
    this.canStart = false,
  });

  static const initial = CallRecState();

  final RecMine mine;

  /// Menga kelgan so'rovlar (eng eskisi birinchi).
  final List<RecPrompt> prompts;

  /// Boshqalar yozmoqda (identity → ism) — web'dan boshlangani ham.
  final Map<String, String> recBy;

  /// Oxirgi saqlangan yozuvim.
  final RecDone? done;

  /// Oxirgi bir martalik xabar.
  final RecNotice? notice;

  final RecAudience audience;

  /// Boshlash mumkin: ulangan, pauza yo'q, yozuvchi bo'sh.
  final bool canStart;

  bool get isRecording => mine is RecRecording;
  bool get isIdle => mine is RecIdle;

  /// Kutish kartasi (mening so'rovim) ko'rinadimi.
  bool get waiting => mine is RecRequesting || mine is RecConsenting;
  bool get othersRecording => recBy.isNotEmpty;

  CallRecState copyWith({
    RecMine? mine,
    List<RecPrompt>? prompts,
    Map<String, String>? recBy,
    RecDone? done,
    bool clearDone = false,
    RecNotice? notice,
    RecAudience? audience,
    bool? canStart,
  }) => CallRecState(
    mine: mine ?? this.mine,
    prompts: prompts ?? this.prompts,
    recBy: recBy ?? this.recBy,
    done: clearDone ? null : (done ?? this.done),
    notice: notice ?? this.notice,
    audience: audience ?? this.audience,
    canStart: canStart ?? this.canStart,
  );
}
