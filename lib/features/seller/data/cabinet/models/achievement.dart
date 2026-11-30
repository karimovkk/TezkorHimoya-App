import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_json.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/evidence_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/labelled.dart';

/// Advokatning kasbiy yutug'i (web `achievementOf`).
class Achievement {
  const Achievement({
    required this.id,
    required this.rootId,
    required this.sourceId,
    required this.version,
    required this.status,
    required this.stage,
    required this.result,
    required this.stageLabel,
    required this.resultLabel,
    required this.categoryId,
    required this.categoryTitle,
    required this.achievedAt,
    required this.description,
    required this.evidence,
    required this.ai,
    required this.reason,
    this.publicDescription = '',
    this.submittedAt = '',
    this.reviewedAt = '',
  });

  static const statuses = [
    'ai_analysis_pending',
    'pending_review',
    'approved',
    'changes_requested',
    'rejected',
    'superseded',
  ];

  final String id;
  final String rootId;
  final String sourceId;
  final num? version;

  /// [statuses] dan biri yoki `other`.
  final String status;
  final String stage;
  final String result;
  final Labelled? stageLabel;
  final Labelled? resultLabel;
  final String categoryId;
  final String categoryTitle;

  /// `YYYY-MM-DD`.
  final String achievedAt;
  final String description;
  final List<EvidenceFile> evidence;

  /// Dasturiy tahlil: `running` | `done` | `manual` | ''.
  final String ai;

  /// Operator izohi (rad etilgan / tuzatish so'ralgan).
  final String reason;

  /// Operator tasdiqlagan ommaviy matn: mijozlar profilda faqat shuni ko'radi
  /// (`public_description`; tasdiqlanmaguncha bo'sh).
  final String publicDescription;

  /// Yuborilgan va qaror chiqqan vaqt (ISO matn, server qanday bergan bo'lsa).
  final String submittedAt;
  final String reviewedAt;

  /// `id` bo'lmasa null.
  static Achievement? fromJson(Object? raw) {
    final j = dict(raw);
    final id = str(j['id']).trim();
    if (id.isEmpty) return null;
    final status = str(j['status']).trim();
    return Achievement(
      id: id,
      rootId: strOrNull(j['root_id']) ?? id,
      sourceId: str(j['source_id']).trim(),
      version: numOrNull(j['version']),
      status: statuses.contains(status) ? status : 'other',
      stage: str(j['process_stage']).trim(),
      result: str(j['result_scope']).trim(),
      stageLabel: _label(j, 'process_stage'),
      resultLabel: _label(j, 'result_scope'),
      categoryId: str(j['category_id']).trim(),
      categoryTitle: str(j['category_title']).trim(),
      achievedAt: dayOf(j['achieved_at']),
      description: str(j['description']),
      evidence: EvidenceFile.listOfJson(j['evidence']),
      ai: _aiOf(j['ai_analysis_status']),
      reason: str(j['rejection_reason']).trim(),
      publicDescription: str(j['public_description']).trim(),
      submittedAt: str(j['submitted_at']).trim(),
      reviewedAt: str(j['reviewed_at']).trim(),
    );
  }

  static Labelled? _label(Map<String, dynamic> j, String field) {
    final l = Labelled.of(j['${field}_label'], j['${field}_label_i18n']);
    return l.isEmpty ? null : l;
  }

  static String _aiOf(Object? v) {
    final s = str(v).trim();
    if (s.isEmpty) return '';
    if (s == 'pending') return 'running';
    if (s == 'completed') return 'done';
    return 'manual';
  }

  /// Yuborilgan va qaror chiqqan vaqt (UTC); yo'q — null.
  DateTime? get submittedOn => dateOf(submittedAt);
  DateTime? get reviewedOn => dateOf(reviewedAt);

  bool get isPending => status == 'ai_analysis_pending' || status == 'pending_review';
  bool get turnedBack => status == 'rejected' || status == 'changes_requested';

  /// Dalil faylini yuklab olish yo'li (server havolasi bo'lmasa).
  static String evidencePath(String id) => '/marketplace/achievements/evidence/${Uri.encodeComponent(id)}';
}
