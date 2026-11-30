import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'package:tezkor_himoya_app/features/documents/data/documents_api.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_chat_info.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_flow_item.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_request.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_template.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_template_card.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_template_category.dart';

/// Sahifa: elementlar, umumiy son (ko'rsatish uchun) va "yana bormi".
typedef DocPage<T> = ({List<T> items, int total, bool hasMore});

final documentsRepositoryProvider = Provider<DocumentsRepository>(
  (ref) => DocumentsRepository(DocumentsApi(ref.watch(apiClientProvider))),
);

/// JSON → model. UI va controllerlar faqat shu klass bilan ishlaydi.
class DocumentsRepository {
  const DocumentsRepository(this._api);

  final DocumentsApi _api;

  /// Katalog sahifasi (web: `CATALOG_PAGE`).
  static const catalogPageSize = 48;

  /// "Yuridik hujjatlarim" sahifasi (web: `DOC_FLOW_PAGE`, server 1..100).
  static const flowPageSize = 20;

  Future<List<DocTemplateCategory>> categories() async => DocTemplateCategory.listFromJson(await _api.categories());

  /// Shablonlar sahifasi: `is_active == false` va id/nomsiz kartalar tashlanadi.
  Future<DocPage<DocTemplateCard>> catalog({
    required int offset,
    String? category,
    String? language,
    String? query,
  }) async {
    final body = dict(
      await _api.catalog(limit: catalogPageSize, offset: offset, category: category, language: language, query: query),
    );
    final items = listOf(body['items'])
        .whereType<Map>()
        .map(dict)
        .where((j) => j['is_active'] != false)
        .map(DocTemplateCard.fromJson)
        .where((c) => c.id.isNotEmpty && c.title.isNotEmpty)
        .toList();
    return (items: items, total: intOf(body['total'], items.length), hasMore: body['has_more'] == true);
  }

  Future<DocTemplate> template(String id) async => DocTemplate.fromJson(dict(await _api.template(id)));

  /// Backend chizgan matn: `rendered_text | preview_text | text | content |
  /// preview.rendered_text | preview.text | template_text` dan birinchi
  /// bo'sh bo'lmagani ('' — hech biri yo'q).
  Future<String> renderTemplate(String id) async {
    final d = dict(await _api.renderTemplate(id));
    final p = dict(d['preview']);
    for (final v in [
      d['rendered_text'],
      d['preview_text'],
      d['text'],
      d['content'],
      p['rendered_text'],
      p['text'],
      d['template_text'],
    ]) {
      final s = str(v);
      if (s.trim().isNotEmpty) return s;
    }
    return '';
  }

  Future<DownloadedFile> cleanTemplateFile(String id) => _api.cleanSourceFile(id);

  Future<DocRequest> request(String id) async => DocRequest.fromJson(dict(await _api.request(id)));

  Future<DownloadedFile> file(String id) => _api.file(id);

  Future<DocChatInfo> chat(String id) async => DocChatInfo.fromJson(dict(await _api.chat(id)));

  /// "Yuridik hujjatlarim" sahifasi. `total` faqat sahifali javobda bor;
  /// oddiy massiv — "hammasi shu".
  Future<DocPage<DocFlowItem>> serviceFlow({String? mode, String? status, required int offset}) async {
    final raw = await _api.serviceFlow(mode: mode, status: status, limit: flowPageSize, offset: offset);
    final d = dict(raw);
    final items = mapList(listFrom(raw, const ['items', 'data']), DocFlowItem.fromJson);
    final total = d['total'] == null ? offset + items.length : intOf(d['total']);
    return (items: items, total: total, hasMore: offset + items.length < total && items.length >= flowPageSize);
  }
}
