import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/documents/data/doc_text.dart';

/// Katalogdagi shablon kartasi: `GET /document-templates-catalog` elementi
/// (shablon tafsilotining ham "karta" qismi).
///
/// Web: `normTemplateCard` (`law/lib/services/docTemplates.ts`).
class DocTemplateCard {
  const DocTemplateCard({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.language,
    required this.hasSourceFile,
    required this.sourceFileName,
    required this.mimeType,
    required this.updatedAt,
    required this.isActive,
  });

  final String id;

  /// Hech qachon UUID emas: nom, bo'lmasa fayl nomi (kengaytmasiz).
  final String title;

  /// Nom bilan bir xil bo'lsa — bo'sh.
  final String description;
  final String category;
  final String language;

  final bool hasSourceFile;
  final String sourceFileName;
  final String mimeType;
  final DateTime? updatedAt;
  final bool isActive;

  factory DocTemplateCard.fromJson(Map<String, dynamic> j) {
    final title = cleanDocTitle(str(j['title'])).isNotEmpty
        ? cleanDocTitle(str(j['title']))
        : cleanDocTitle(str(j['source_file_name']).replaceFirst(RegExp(r'\.[A-Za-z0-9]{1,8}$'), ''));
    final description = cleanDocText(str(j['description']));
    return DocTemplateCard(
      id: str(j['id']),
      title: title,
      description: description.isNotEmpty && description != title ? description : '',
      category: str(j['category']),
      language: str(j['language']),
      hasSourceFile: j['has_source_file'] == true,
      sourceFileName: str(j['source_file_name']),
      mimeType: str(j['source_file_mime_type']),
      updatedAt: dateOf(pick(j, const ['updated_at', 'published_at', 'created_at'])),
      isActive: j['is_active'] != false,
    );
  }
}
