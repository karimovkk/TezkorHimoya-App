import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Qoralamani saqlash natijasi (`POST /api/ai/actions/execute`).
enum LawyerAiSaveStatus {
  /// Saqlandi — "Qoralamalar"da.
  saved,

  /// Backend yana tasdiq so'radi.
  confirmationRequired,

  /// AI bu amalni bajara olmaydi — tegishli bo'limda o'zingiz bajarasiz.
  notExecuted,
}

/// Web manbasi: `law/lib/services/copilotPanel.ts` (`executeCopilotDraft`):
/// `status` — `confirmation_required`, `not_executed`; `saved`, `executed`,
/// `completed`, `created`, `stored`, `success`, `ok`, `done` (yoki holatsiz,
/// lekin qoralama id si bilan) — saqlandi; qolgani — bajarilmadi.
class LawyerAiSaveResult {
  const LawyerAiSaveResult({required this.status, this.message = '', this.artifactId = ''});

  final LawyerAiSaveStatus status;

  /// Backend izohi ('' — yo'q).
  final String message;
  final String artifactId;

  static final _saved = RegExp(r'saved|executed|completed|created|stored|success|^ok$|^done$');

  factory LawyerAiSaveResult.fromJson(Object? raw) {
    final d = dict(raw);
    final status = str(d['status']).trim().toLowerCase();
    final artifactId = str(d['artifact_id'] ?? dict(d['artifact'])['id']).trim();
    final kind = switch (status) {
      'confirmation_required' => LawyerAiSaveStatus.confirmationRequired,
      'not_executed' => LawyerAiSaveStatus.notExecuted,
      _ when _saved.hasMatch(status) || (status.isEmpty && artifactId.isNotEmpty) => LawyerAiSaveStatus.saved,
      _ => LawyerAiSaveStatus.notExecuted,
    };
    final message = d['message'] ?? d['detail'];
    return LawyerAiSaveResult(status: kind, message: message is String ? message.trim() : '', artifactId: artifactId);
  }
}
