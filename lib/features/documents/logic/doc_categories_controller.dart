import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/documents/data/documents_repository.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_template_category.dart';

/// Katalog yo'nalishlari (chiplar, sonlar, tillar).
final docCategoriesProvider =
    AsyncNotifierProvider.autoDispose<DocCategoriesController, List<DocTemplateCategory>>(DocCategoriesController.new);

class DocCategoriesController extends AsyncNotifier<List<DocTemplateCategory>> {
  @override
  Future<List<DocTemplateCategory>> build() => ref.watch(documentsRepositoryProvider).categories();
}
