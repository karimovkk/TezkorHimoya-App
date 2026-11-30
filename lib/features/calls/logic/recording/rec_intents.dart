import 'package:tezkor_himoya_app/features/calls/logic/recording/call_recording.dart';

/// Yozib olish vidjetlari chaqiradigan amallar (CallController delegatlari —
/// H10: `recStart`, `recStop`, `recCancel`, `recAnswerApprover`,
/// `recAnswerConsent`, `recDismissDone`).
class RecIntents {
  const RecIntents({
    required this.start,
    required this.stop,
    required this.cancel,
    required this.answerApprover,
    required this.answerConsent,
    required this.dismissDone,
  });

  /// [CallRecording] ning o'zidan (controller'siz testlar va ko'rinishlar uchun).
  factory RecIntents.of(CallRecording r) => RecIntents(
    start: r.start,
    stop: r.stop,
    cancel: r.cancel,
    answerApprover: r.answerApprover,
    answerConsent: r.answerConsent,
    dismissDone: r.dismissDone,
  );

  /// Hech narsa qilmaydi (ko'rinishlar uchun).
  static final none = RecIntents(
    start: () async {},
    stop: () async {},
    cancel: () {},
    answerApprover: (_, _) async {},
    answerConsent: (_, _) async {},
    dismissDone: () {},
  );

  final Future<void> Function() start;
  final Future<void> Function() stop;
  final void Function() cancel;
  final Future<void> Function(String identity, bool allowed) answerApprover;
  final Future<void> Function(String id, bool allowed) answerConsent;
  final void Function() dismissDone;
}
