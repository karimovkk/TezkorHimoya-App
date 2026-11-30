/// `POST /marketplace/me/achievements` tanasi (web `achievementBody`).
/// Yangi versiya oxirgi yozuvni `source_id` da nomlaydi.
class AchievementInput {
  const AchievementInput({
    required this.sourceId,
    required this.stage,
    required this.result,
    required this.categoryId,
    required this.achievedOn,
    required this.description,
    required this.evidenceIds,
  });

  final String? sourceId;
  final String stage;
  final String result;
  final String categoryId;

  /// `YYYY-MM-DD` (yarim tun vaqt belgisi emas).
  final String achievedOn;
  final String description;
  final List<String> evidenceIds;

  Map<String, dynamic> toJson() => {
        'source_id': (sourceId == null || sourceId!.isEmpty) ? null : sourceId,
        'process_stage': stage,
        'result_scope': result,
        'category_id': categoryId,
        'achieved_at': achievedOn.length > 10 ? achievedOn.substring(0, 10) : achievedOn,
        'description': description.trim(),
        'evidence_ids': evidenceIds,
      };
}
