import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Saqlangan AI qoralamasi ("Qoralamalar"): `GET /api/ai/artifacts`.
///
/// Web manbasi: `law/lib/services/copilotPanel.ts` (`normCopilotDraft`).
/// Zaxira kalitlari: `type ?? artifact_type ?? kind`, `content ?? body`,
/// `created_at ?? updated_at`.
class LawyerAiArtifact {
  const LawyerAiArtifact({
    required this.id,
    required this.type,
    required this.title,
    required this.content,
    required this.at,
    required this.status,
  });

  final String id;

  /// Qoralama turi (`draft_client_reply`, `save_work_plan` …).
  final String type;
  final String title;
  final String content;
  final DateTime? at;

  /// `draft`, `saved`, `completed`, `archived` … (kichik harflarda; '' — qoralama).
  final String status;

  factory LawyerAiArtifact.fromJson(Map<String, dynamic> a) => LawyerAiArtifact(
    id: str(a['id']).trim(),
    type: str(pickDefined(a, const ['type', 'artifact_type', 'kind'])).trim(),
    title: str(a['title']).trim(),
    content: str(pickDefined(a, const ['content', 'body'])),
    at: dateOf(pickDefined(a, const ['created_at', 'updated_at'])),
    status: str(a['status']).trim().toLowerCase(),
  );

  /// Ro'yxat javobi: `items ?? artifacts`; id yoki nomi yo'qlari tashlanadi.
  static List<LawyerAiArtifact> listOfJson(Object? raw) {
    final d = dict(raw);
    return [
      for (final x in listOf(pickDefined(d, const ['items', 'artifacts'])))
        if (LawyerAiArtifact.fromJson(dict(x)) case final a when a.id.isNotEmpty || a.title.isNotEmpty) a,
    ];
  }
}
