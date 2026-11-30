import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/documents/data/documents_repository.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_template_card.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_catalog_filter.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_paged_state.dart';

/// Shablonlar katalogi (filtr bo'yicha, 48 tadan sahifalab).
final docCatalogProvider = AsyncNotifierProvider.autoDispose
    .family<DocCatalogController, DocPagedState<DocTemplateCard>, DocCatalogFilter>(DocCatalogController.new);

class DocCatalogController extends AsyncNotifier<DocPagedState<DocTemplateCard>> {
  DocCatalogController(this.filter);

  final DocCatalogFilter filter;

  DocumentsRepository get _repo => ref.read(documentsRepositoryProvider);

  @override
  Future<DocPagedState<DocTemplateCard>> build() => _load();

  Future<DocPagedState<DocTemplateCard>> _load() async {
    final page = await _repo.catalog(
      offset: 0,
      category: filter.category,
      language: filter.language,
      query: filter.query,
    );
    return DocPagedState(items: page.items, total: page.total, hasMore: page.hasMore);
  }

  /// Pastga tortib yangilash. Ro'yxat bor bo'lsa, xato tashlanadi (ro'yxat qoladi).
  Future<void> refresh() async {
    try {
      final next = await _load();
      if (ref.mounted) state = AsyncData(next);
    } catch (e, st) {
      if (!ref.mounted) return;
      if (state.hasValue) rethrow;
      state = AsyncError(e, st);
    }
  }

  Future<void> loadMore() async {
    final s = state.value;
    if (s == null || !s.hasMore || s.loadingMore) return;
    state = AsyncData(s.copyWith(loadingMore: true, clearMoreError: true));
    try {
      final page = await _repo.catalog(
        offset: s.items.length,
        category: filter.category,
        language: filter.language,
        query: filter.query,
      );
      if (!ref.mounted) return;
      final cur = state.value ?? s;
      final seen = {for (final c in cur.items) c.id};
      final fresh = page.items.where((c) => seen.add(c.id)).toList();
      state = AsyncData(cur.copyWith(
        items: [...cur.items, ...fresh],
        total: page.total,
        hasMore: page.hasMore && fresh.isNotEmpty,
        loadingMore: false,
      ));
    } catch (e) {
      if (!ref.mounted) return;
      state = AsyncData((state.value ?? s).copyWith(loadingMore: false, moreError: e));
    }
  }
}
