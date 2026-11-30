import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_config.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/category_node.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_category.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_providers.dart';

/// Xizmat kategoriyalari (`GET /service-categories`) — yutuq va tajriba formalari.
final serviceCategoriesProvider = FutureProvider.autoDispose<List<ServiceCategory>>(
  (ref) => ref.read(categoriesRepositoryProvider).categories(),
);

/// Kategoriya daraxti (`GET /service-categories/tree`) — tajriba subkategoriyalari.
final categoryTreeProvider = FutureProvider.autoDispose<List<CategoryNode>>(
  (ref) => ref.read(categoriesRepositoryProvider).tree(),
);

/// Yutuq formasi sozlamalari (`GET /marketplace/me/achievements/config`).
final achievementConfigProvider = FutureProvider.autoDispose<AchievementConfig>(
  (ref) => ref.read(achievementsRepositoryProvider).config(),
);
