// C2 (hujjat filtrlari) uchun soxta ombor: katalog yo'nalishlari va
// shablonlari production namunalaridan (`docs/backend_samples`), "Yuridik
// hujjatlarim" — bir nechta so'rov, "Advokat bilan"da bo'sh (27240 dagidek).
// Tarmoqqa hech narsa ketmaydi. Ko'rinish (`doc_filters_preview_test.dart`) va
// widget testlari (`test/features/documents/doc_filters_*_test.dart`) uchun.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/features/documents/data/documents_repository.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_flow_item.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_template_card.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_template_category.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_catalog_filter.dart';

Object? _sample(String name) => jsonDecode(File('docs/backend_samples/$name.json').readAsStringSync());

/// Katalog yo'nalishlari (production namunasi: ma'muriy, fuqarolik, jinoyat,
/// iqtisodiy — bitta til, til tanlagichi yo'q).
List<Map<String, dynamic>> docFiltersCategoriesJson() =>
    (_sample('document-template-categories')! as List).cast<Map<String, dynamic>>();

/// "Yuridik hujjatlarim": har usuldan bittadan so'rov (advokat bilan — yo'q).
final _flow = <Map<String, dynamic>>[
  {
    'id': 'c2-manual',
    'mode': 'self',
    'title': 'Турар жой ижара шартномаси',
    'status': 'questionnaire',
    'work_id': 'LGD-20261121-1A2B3C',
  },
  {
    'id': 'c2-ready',
    'mode': 'ai',
    'title': "Noqonuniy ishdan bo'shatilgan xodimni ishga tiklash to'g'risida da'vo ariza",
    'status': 'file_ready',
    'work_id': 'LGD-20261120-A41C09',
    'file': {'ready': true, 'format': 'pdf'},
    'created_at': '2026-11-20T10:15:00Z',
  },
];

/// Soxta ombor: faqat katalog, yo'nalishlar va "Yuridik hujjatlarim"
/// (sahifalar shulardan boshqasini chaqirmaydi). [calls] — so'rovlar
/// (`catalog:<yo'nalish>`, `flow:<usul>`), testlar tekshiradi.
class DocFiltersFakeRepository implements DocumentsRepository {
  DocFiltersFakeRepository({List<Map<String, dynamic>>? categories, this.lawyerEmpty = true})
    : _categories = categories ?? docFiltersCategoriesJson();

  final List<Map<String, dynamic>> _categories;

  /// "Advokat bilan" usulida so'rov yo'q (27240 dagi bo'sh holat).
  final bool lawyerEmpty;

  final calls = <String>[];

  @override
  Future<List<DocTemplateCategory>> categories() async => DocTemplateCategory.listFromJson(_categories);

  @override
  Future<DocPage<DocTemplateCard>> catalog({
    required int offset,
    String? category,
    String? language,
    String? query,
  }) async {
    calls.add('catalog:${category ?? ''}');
    final body = _sample('document-templates-catalog')! as Map<String, dynamic>;
    final q = (query ?? '').toLowerCase();
    final items = [
      for (final j in (body['items'] as List).cast<Map<String, dynamic>>())
        if ((category ?? '').isEmpty || j['category'] == category)
          if (q.isEmpty || '${j['title']}'.toLowerCase().contains(q)) DocTemplateCard.fromJson(j),
    ];
    final total = (category ?? '').isEmpty
        ? body['total'] as int
        : _categories.firstWhere((c) => c['key'] == category, orElse: () => const {})['templates_count'] as int? ??
              items.length;
    return (items: offset > 0 ? <DocTemplateCard>[] : items, total: q.isEmpty ? total : items.length, hasMore: false);
  }

  @override
  Future<DocPage<DocFlowItem>> serviceFlow({String? mode, String? status, required int offset}) async {
    calls.add('flow:${mode ?? ''}');
    final m = mode ?? '';
    final items = [
      for (final j in _flow)
        if (m.isEmpty || (j['mode'] == 'self' ? 'manual' : j['mode']) == m) DocFlowItem.fromJson(j),
      if (!lawyerEmpty && m == 'lawyer')
        DocFlowItem.fromJson({
          'id': 'c2-lawyer',
          'mode': 'lawyer',
          'title': "Mehnat shartnomasini bekor qilish to'g'risida kelishuv",
          'status': 'claimed',
          'assigned_lawyer': {'id': 'u-l1', 'name': 'Dilnoza Rahimova'},
          'lawyer_request_active': true,
          'work_id': 'LGD-20261110-B07F12',
        }),
    ];
    return (items: offset > 0 ? <DocFlowItem>[] : items, total: items.length, hasMore: false);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Katalog filtri tayyor yo'nalish bilan (27239: "Iqtisodiy" tanlangan).
class DocFiltersPresetFilter extends DocCatalogFilterController {
  DocFiltersPresetFilter(this.category);

  final String category;

  @override
  DocCatalogFilter build() => (category: category, language: '', query: '');
}

/// Hujjatlar ombori soxtasi; [category] berilsa — katalog shu yo'nalish bilan ochiladi.
List<Override> docFiltersOverrides(DocFiltersFakeRepository repo, {String? category}) => [
  documentsRepositoryProvider.overrideWithValue(repo),
  if (category != null) docCatalogFilterProvider.overrideWith(() => DocFiltersPresetFilter(category)),
];
