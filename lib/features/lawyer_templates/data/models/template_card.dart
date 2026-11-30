import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/lawyer_templates/data/models/template_title.dart';

/// Kutubxonadagi shablon kartasi: `GET /document-templates-catalog` elementi
/// (faqat karta ma'lumoti; matn va fayl — ochilganda).
///
/// Web: `normTemplateCard` (`law/lib/services/docTemplates.ts`).
@immutable
class TemplateCard {
  const TemplateCard({
    required this.id,
    required this.title,
    this.description = '',
    this.category = '',
    this.language = '',
    this.hasSourceFile = false,
    this.sourceFileName = '',
    this.mimeType = '',
    this.updatedAt,
    this.isActive = true,
  });

  final String id;

  /// Hech qachon UUID emas: nom, bo'lmasa fayl nomi (kengaytmasiz).
  final String title;

  /// Nom bilan bir xil bo'lsa — bo'sh.
  final String description;

  /// Yo'nalish kaliti (`legal-doc-civil` …).
  final String category;

  /// Til kodi (`uz-cyrl`, `uz-latn`, `ru`, `en`).
  final String language;
  final bool hasSourceFile;
  final String sourceFileName;
  final String mimeType;
  final DateTime? updatedAt;
  final bool isActive;

  factory TemplateCard.fromJson(Map<String, dynamic> j) {
    final own = TemplateTitle.clean(str(j['title']));
    final title = own.isNotEmpty
        ? own
        : TemplateTitle.clean(str(j['source_file_name']).replaceFirst(RegExp(r'\.[A-Za-z0-9]{1,8}$'), ''));
    final description = TemplateTitle.text(str(j['description']));
    return TemplateCard(
      id: str(j['id']).trim(),
      title: title,
      description: description.isNotEmpty && description != title ? description : '',
      category: str(j['category']).trim(),
      language: str(j['language']).trim().toLowerCase(),
      hasSourceFile: j['has_source_file'] == true,
      sourceFileName: str(j['source_file_name']).trim(),
      mimeType: str(j['source_file_mime_type']).trim(),
      updatedAt: dateOf(pick(j, const ['updated_at', 'published_at', 'created_at'])),
      isActive: j['is_active'] != false,
    );
  }
}
