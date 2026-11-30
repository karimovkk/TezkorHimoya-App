import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_catalog.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_repository.dart';

/// Tezkor advokat katalogi (`GET /urgent-advokat/catalog`). Xizmatlar ekrani
/// va buyurtma formasi birgalikda ishlatadi.
final urgentCatalogProvider =
    AsyncNotifierProvider.autoDispose<UrgentCatalogController, UrgentCatalog>(UrgentCatalogController.new);

class UrgentCatalogController extends AsyncNotifier<UrgentCatalog> {
  @override
  Future<UrgentCatalog> build() => ref.read(urgentRepositoryProvider).catalog();
}
