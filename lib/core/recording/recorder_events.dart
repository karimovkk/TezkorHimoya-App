import 'package:tezkor_himoya_app/core/recording/meeting_recording.dart';

/// Yozuvchining holati (bir vaqtda bitta yozuv).
sealed class RecorderStatus {
  const RecorderStatus();
}

final class RecorderIdle extends RecorderStatus {
  const RecorderIdle();
}

/// Yozilmoqda.
final class RecorderActive extends RecorderStatus {
  const RecorderActive({required this.id, required this.startedAt, this.callId});

  final String id;
  final String? callId;
  final DateTime startedAt;
}

/// To'xtatilmoqda (oxirgi qism yozilib, fayl yopilmoqda).
final class RecorderFinishing extends RecorderStatus {
  const RecorderFinishing({required this.id, this.callId});

  final String id;
  final String? callId;
}

/// Yozuvchi hodisalari — har biri yozuv [id] si bilan.
sealed class RecorderEvent {
  const RecorderEvent(this.id);

  final String id;
}

/// Saqlandi (to'xtatish tugmasi yoki qo'ng'iroq tugashi).
final class RecorderSaved extends RecorderEvent {
  const RecorderSaved(super.id, this.recording);

  final MeetingRecording recording;
}

/// 1 soniyadan qisqa — saqlanmadi.
final class RecorderTooShort extends RecorderEvent {
  const RecorderTooShort(super.id);
}

/// Atayin o'chirildi (masalan, ilovadagi mijoz kech rad etdi).
final class RecorderDiscarded extends RecorderEvent {
  const RecorderDiscarded(super.id);
}

/// Xotira to'ldi — to'xtatildi, shu paytgacha yozilgani saqlandi.
final class RecorderDiskFull extends RecorderEvent {
  const RecorderDiskFull(super.id, this.recording);

  /// null — yon faylni ham yozib bo'lmadi (ovoz keyin "Tiklangan" bo'lib chiqadi).
  final MeetingRecording? recording;
}

/// 4 soatga yetdi — to'xtatildi va saqlandi.
final class RecorderLimit extends RecorderEvent {
  const RecorderLimit(super.id, this.recording);

  final MeetingRecording? recording;
}

/// Boshida 6 soniya hech qaysi manbadan ovoz kelmadi — to'xtatildi, o'chirildi.
final class RecorderNoAudio extends RecorderEvent {
  const RecorderNoAudio(super.id);
}

/// Faylga yozib bo'lmadi — to'xtatildi (yozilgani saqlangan bo'lishi mumkin).
final class RecorderFailed extends RecorderEvent {
  const RecorderFailed(super.id, this.recording);

  final MeetingRecording? recording;
}

enum RecorderStartFailure {
  /// Boshqa yozuv hali ketmoqda yoki saqlanmoqda.
  busy,

  /// Xotira to'la.
  diskFull,

  /// Faylni ochib bo'lmadi.
  io,
}

class RecorderStartException implements Exception {
  const RecorderStartException(this.kind);

  final RecorderStartFailure kind;

  @override
  String toString() => 'RecorderStartException(${kind.name})';
}
