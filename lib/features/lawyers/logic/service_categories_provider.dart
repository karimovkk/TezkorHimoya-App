import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/lawyers_repository.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/service_category.dart';

/// "Xizmatlar" sahifasidagi kategoriya kartalari
/// (`GET /marketplace/service-categories`, 2026-11-21 dan 33 ta): faollari,
/// xizmati borlari, `sort_order` bo'yicha ([ServiceCategory.visible]).
///
/// Ommaviy katalog kamdan-kam o'zgaradi: ilova ishlab turguncha keshda
/// (tabdan chiqib kirganda qayta so'ralmaydi). Tortib yangilash va "Qayta
/// urinish" — `ref.invalidate`.
final serviceCategoriesProvider = FutureProvider<List<ServiceCategory>>(
  (ref) async => ServiceCategory.visible(await ref.read(lawyersRepositoryProvider).serviceCategories()),
);
