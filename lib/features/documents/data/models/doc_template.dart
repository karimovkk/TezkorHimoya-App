import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/documents/data/doc_text.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_question.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_template_card.dart';

/// Shablon tafsiloti: `GET /document-templates/{id}`. Ochilgandan keyin
/// haqiqat manbai shu yozuv.
///
/// Web: `normTemplate` (`law/lib/services/backend.ts`) + `normTemplateCard`.
class DocTemplate {
  const DocTemplate({
    required this.card,
    required this.name,
    required this.slug,
    required this.visibility,
    required this.templateText,
    required this.questionnaire,
  });

  /// Karta qismi (nom, tavsif, yo'nalish, til, DOCX bor-yo'qligi).
  final DocTemplateCard card;

  /// `title ?? name` (tozalangan; tozalashdan keyin bo'sh bo'lsa — asl matn).
  final String name;
  final String slug;
  final String visibility;

  /// `template_text ?? body ?? content`.
  final String templateText;

  /// `fields ?? questionnaire`, tartiblangan.
  final List<DocQuestion> questionnaire;

  String get id => card.id;

  factory DocTemplate.fromJson(Map<String, dynamic> j) {
    final rawName = str(j['title'] ?? j['name']);
    final cleaned = cleanDocTitle(rawName);
    return DocTemplate(
      card: DocTemplateCard.fromJson(j),
      name: cleaned.isNotEmpty ? cleaned : rawName,
      slug: str(j['slug']),
      visibility: strOrNull(j['visibility']) ?? 'client',
      templateText: str(j['template_text'] ?? j['body'] ?? j['content']),
      questionnaire: DocQuestion.listFromJson(j['fields'] ?? j['questionnaire']),
    );
  }
}
