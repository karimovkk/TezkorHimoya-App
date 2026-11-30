import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/lawyers_repository.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/category_row.dart';

/// Kategoriya daraxtining faol qatorlari (filtr va qidiruv so'zlari uchun).
/// Xato bo'lsa bo'sh ro'yxat — filtr meta yoki sotuvchilar kategoriyalariga
/// qaytadi (web ham xatoni e'tiborsiz qoldiradi).
final categoryRowsProvider = FutureProvider.autoDispose<List<CategoryRow>>((ref) async {
  try {
    final nodes = await ref.read(lawyersRepositoryProvider).categoryTree();
    return CategoryRow.activeOnly(CategoryRow.flatten(nodes));
  } catch (_) {
    return const [];
  }
});
