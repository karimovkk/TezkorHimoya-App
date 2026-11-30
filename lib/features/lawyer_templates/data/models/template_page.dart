import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/lawyer_templates/data/models/template_card.dart';

/// Katalogning bir sahifasi: `GET /document-templates-catalog?limit&offset`
/// → `{items, total, has_more}`. Nofaol (`is_active: false`), id'siz va
/// nomsiz kartalar tashlanadi (web `listTemplateCatalog`).
@immutable
class TemplatePage {
  const TemplatePage({this.items = const [], this.total = 0, this.hasMore = false});

  final List<TemplateCard> items;

  /// Shu qidiruv/yo'nalish bo'yicha hammasi (sahifalar bilan).
  final int total;
  final bool hasMore;

  factory TemplatePage.fromJson(Object? body) {
    final d = dict(body);
    final items = <TemplateCard>[
      for (final m in listFrom(body, const ['items', 'data', 'templates']).whereType<Map>())
        if (m['is_active'] != false) TemplateCard.fromJson(dict(m)),
    ]..removeWhere((c) => c.id.isEmpty || c.title.isEmpty);
    return TemplatePage(items: items, total: intOf(d['total'], items.length), hasMore: d['has_more'] == true);
  }
}
