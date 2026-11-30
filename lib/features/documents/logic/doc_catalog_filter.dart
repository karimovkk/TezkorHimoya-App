import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Katalog filtri: yo'nalish, til va qidiruv matni ('' — tanlanmagan).
typedef DocCatalogFilter = ({String category, String language, String query});

final docCatalogFilterProvider =
    NotifierProvider.autoDispose<DocCatalogFilterController, DocCatalogFilter>(DocCatalogFilterController.new);

class DocCatalogFilterController extends Notifier<DocCatalogFilter> {
  @override
  DocCatalogFilter build() => (category: '', language: '', query: '');

  void setCategory(String category) =>
      state = (category: category, language: state.language, query: state.query);

  void setLanguage(String language) =>
      state = (category: state.category, language: language, query: state.query);

  /// Qidiruv (ekran 300 ms kutib chaqiradi).
  void setQuery(String query) {
    final q = query.trim();
    if (q == state.query) return;
    state = (category: state.category, language: state.language, query: q);
  }
}
