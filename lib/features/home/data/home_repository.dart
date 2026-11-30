import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'package:tezkor_himoya_app/features/home/data/home_api.dart';
import 'package:tezkor_himoya_app/features/home/data/models/home_order.dart';

final homeRepositoryProvider = Provider<HomeRepository>((ref) => HomeRepository(HomeApi(ref.watch(apiClientProvider))));

/// JSON → model.
class HomeRepository {
  const HomeRepository(this._api);

  final HomeApi _api;

  /// Jarayondagi buyurtmalar: yakunlanmagan va ko'rsatiladiganlar
  /// ([HomeOrder.shown]), eng yangisi birinchi.
  Future<List<HomeOrder>> activeOrders() async {
    final all = HomeOrder.listFromJson(await _api.clientOrders());
    final active = all.where((o) => o.isActive && o.shown).toList();
    active.sort((a, b) {
      final x = a.createdAt;
      final y = b.createdAt;
      if (x == null && y == null) return 0;
      if (x == null) return 1;
      if (y == null) return -1;
      return y.compareTo(x);
    });
    return active;
  }
}
