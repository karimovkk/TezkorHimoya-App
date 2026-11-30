import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/position_input.dart';

/// `POST /marketplace/me/experience` tanasi (web `experienceBody`).
/// Advokatlikdan oldingi faoliyat turini oladi va kategoriyasiz yuboriladi.
class ExperienceInput {
  const ExperienceInput({
    required this.sourceId,
    required this.kind,
    required this.categoryId,
    required this.subcategoryId,
    required this.workplace,
    required this.positions,
    required this.description,
    required this.evidenceIds,
  });

  final String? sourceId;
  final String kind;
  final String categoryId;
  final String subcategoryId;
  final String workplace;
  final List<PositionInput> positions;
  final String description;
  final List<String> evidenceIds;

  static const descMin = 30;
  static const maxPositions = 10;

  Map<String, dynamic> toJson() {
    final source = (sourceId == null || sourceId!.isEmpty) ? null : sourceId;
    final positionsJson = [for (final p in positions) p.toJson()];
    if (kind == ExperienceItem.preAdvocateKind) {
      return {
        'source_id': source,
        'experience_kind': kind,
        'workplace': workplace.trim(),
        'positions': positionsJson,
        'description': description.trim(),
        'evidence_ids': evidenceIds,
      };
    }
    return {
      'source_id': source,
      'category_id': categoryId,
      'workplace': workplace.trim(),
      'positions': positionsJson,
      'description': description.trim(),
      'evidence_ids': evidenceIds,
      if (subcategoryId.isNotEmpty) 'subcategory_id': subcategoryId,
    };
  }
}
