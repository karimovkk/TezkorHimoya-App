import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/lawyer_templates/data/lawyer_templates_repository.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/data/models/template_card.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/data/models/template_category.dart';

/// Katalog so'rovi: yo'nalish ('' — hammasi) va qidiruv matni (trim qilingan).
@immutable
class TemplateQuery {
  const TemplateQuery({this.category = '', this.query = ''});

  final String category;
  final String query;

  @override
  bool operator ==(Object other) => other is TemplateQuery && other.category == category && other.query == query;

  @override
  int get hashCode => Object.hash(category, query);
}

/// Yuklangan sahifalar.
@immutable
class TemplateCatalogState {
  const TemplateCatalogState({
    this.items = const [],
    this.total = 0,
    this.hasMore = false,
    this.loadingMore = false,
    this.moreError,
  });

  final List<TemplateCard> items;
  final int total;
  final bool hasMore;
  final bool loadingMore;

  /// "Yana N ta" xatosi (ro'yxat joyida qoladi).
  final Object? moreError;

  /// Hali yuklanmaganlar.
  int get left => total > items.length ? total - items.length : 0;

  TemplateCatalogState copyWith({
    List<TemplateCard>? items,
    int? total,
    bool? hasMore,
    bool? loadingMore,
    Object? moreError,
    bool clearError = false,
  }) => TemplateCatalogState(
    items: items ?? this.items,
    total: total ?? this.total,
    hasMore: hasMore ?? this.hasMore,
    loadingMore: loadingMore ?? this.loadingMore,
    moreError: clearError ? null : (moreError ?? this.moreError),
  );
}

/// Yo'nalishlar (sonlari bilan; eng ko'p shablonli birinchi). Xato — bo'sh
/// ro'yxat (kapsulalarda faqat "Hammasi").
final templateCategoriesProvider = FutureProvider.autoDispose<List<TemplateCategory>>((ref) async {
  try {
    final list = await ref.read(lawyerTemplatesRepositoryProvider).categories();
    return [...list]..sort((a, b) {
      final c = b.templatesCount.compareTo(a.templatesCount);
      return c != 0 ? c : a.key.compareTo(b.key);
    });
  } catch (_) {
    return const [];
  }
});

/// Katalog ([TemplateQuery] bo'yicha): birinchi 48 ta, "Yana N ta" — keyingi sahifa.
final templateCatalogProvider = AsyncNotifierProvider.autoDispose
    .family<TemplateCatalogController, TemplateCatalogState, TemplateQuery>(TemplateCatalogController.new);

class TemplateCatalogController extends AsyncNotifier<TemplateCatalogState> {
  TemplateCatalogController(this.q);

  final TemplateQuery q;

  @override
  Future<TemplateCatalogState> build() async {
    final page = await ref.read(lawyerTemplatesRepositoryProvider).catalog(category: q.category, query: q.query);
    return TemplateCatalogState(items: page.items, total: page.total, hasMore: page.hasMore);
  }

  /// Keyingi sahifa (`offset` — yuklanganlar soni). Takror kartalar tashlanadi.
  Future<void> loadMore() async {
    final s = state.value;
    if (s == null || s.loadingMore || !s.hasMore) return;
    state = AsyncData(s.copyWith(loadingMore: true, clearError: true));
    try {
      final page = await ref
          .read(lawyerTemplatesRepositoryProvider)
          .catalog(category: q.category, query: q.query, offset: s.items.length);
      if (!ref.mounted) return;
      final seen = {for (final c in s.items) c.id};
      final added = [
        for (final c in page.items)
          if (seen.add(c.id)) c,
      ];
      state = AsyncData(
        s.copyWith(
          items: [...s.items, ...added],
          total: page.total > 0 ? page.total : s.total,
          // Yangi karta kelmasa — to'xtaymiz (aylanib qolmasin).
          hasMore: page.hasMore && added.isNotEmpty,
          loadingMore: false,
          clearError: true,
        ),
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = AsyncData(s.copyWith(loadingMore: false, moreError: e));
    }
  }
}
