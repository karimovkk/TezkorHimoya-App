import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/evidence_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_position.dart';

/// Tajriba yozuvi (web `experienceItemOf`). Har o'zgarish — tekshiruvdagi
/// yangi versiya; tasdiqlangani amal qilib turadi.
class ExperienceItem {
  const ExperienceItem({
    required this.id,
    required this.rootId,
    required this.sourceId,
    required this.version,
    required this.status,
    required this.kind,
    required this.categoryId,
    required this.subcategoryId,
    required this.workplace,
    required this.positions,
    required this.startedAt,
    required this.endedAt,
    required this.isCurrent,
    required this.description,
    required this.evidence,
    required this.years,
    required this.rejectionReason,
    required this.submittedAt,
    this.reviewedAt = '',
  });

  static const categoryKind = 'category_experience';
  static const preAdvocateKind = 'pre_advocate_employment';
  static const statuses = ['pending_review', 'approved', 'rejected', 'changes_requested', 'cancelled', 'superseded'];

  final String id;
  final String rootId;
  final String sourceId;
  final num? version;

  /// [statuses] dan biri yoki `other`.
  final String status;

  /// [categoryKind] yoki [preAdvocateKind].
  final String kind;
  final String categoryId;
  final String subcategoryId;
  final String workplace;
  final List<ExperiencePosition> positions;

  /// Eng erta boshlanish va eng kech tugash (karta uchun).
  final String startedAt;
  final String endedAt;
  final bool isCurrent;
  final String description;
  final List<EvidenceFile> evidence;

  /// Backend hisoblagan yillar.
  final num? years;
  final String rejectionReason;
  final String submittedAt;

  /// Operator qarori vaqti (ISO matn; qaror bo'lmasa — '').
  final String reviewedAt;

  /// `id` bo'lmasa null.
  static ExperienceItem? fromJson(Object? raw) {
    final d = dict(raw);
    final id = str(d['id']).trim();
    if (id.isEmpty) return null;
    final positions = ExperiencePosition.listOfRecord(d);
    final starts = positions.map((p) => p.startedAt).where((s) => s.isNotEmpty).toList()..sort();
    final ends = positions.map((p) => p.endedAt).where((s) => s.isNotEmpty).toList()..sort();
    final current = positions.any((p) => p.isCurrent);
    final status = str(d['status']).trim();
    return ExperienceItem(
      id: id,
      rootId: strOrNull(d['root_id']) ?? id,
      sourceId: str(d['source_id']).trim(),
      version: numOrNull(d['version']),
      status: statuses.contains(status) ? status : 'other',
      kind: str(d['experience_kind']) == preAdvocateKind ? preAdvocateKind : categoryKind,
      categoryId: str(d['category_id']).trim(),
      subcategoryId: str(d['subcategory_id']).trim(),
      workplace: str(d['workplace']).trim(),
      positions: positions,
      startedAt: starts.isNotEmpty ? starts.first : str(d['started_at']),
      endedAt: current ? '' : (ends.isNotEmpty ? ends.last : str(d['ended_at'])),
      isCurrent: current,
      description: str(d['description']),
      evidence: EvidenceFile.listOfJson(d['evidence']),
      years: numOrNull(d['years']),
      rejectionReason: str(d['rejection_reason']).trim(),
      submittedAt: str(d['submitted_at']),
      reviewedAt: str(d['reviewed_at']).trim(),
    );
  }

  /// Yuborilgan vaqt (UTC).
  DateTime? get submittedOn => dateOf(submittedAt);

  /// Qaror vaqti (UTC).
  DateTime? get reviewedOn => dateOf(reviewedAt);

  /// Dalil faylini yuklab olish yo'li (server havolasi bo'lmasa).
  static String evidencePath(String id) => '/marketplace/experience/evidence/${Uri.encodeComponent(id)}';
}
