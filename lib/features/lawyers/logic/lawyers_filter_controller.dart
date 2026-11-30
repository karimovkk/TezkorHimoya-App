import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/lawyers/logic/lawyers_filter.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/legal_areas.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/regions.dart';

/// Ro'yxat filtrlari holati.
final lawyersFilterProvider = NotifierProvider.autoDispose<LawyersFilterController, LawyersFilter>(
  LawyersFilterController.new,
);

class LawyersFilterController extends Notifier<LawyersFilter> {
  @override
  LawyersFilter build() => const LawyersFilter();

  void set(LawyersFilter next) => state = next;

  void setQuery(String q) => state = state.copyWith(query: q);

  /// Kategoriya o'zgarsa, tanlangan xizmat tozalanadi (web kabi).
  void setCategory(String id) => state = state.copyWith(category: id, service: '');

  void setService(String id) => state = state.copyWith(service: id);

  void setArea(String key) => state = state.copyWith(area: key);

  void setSellerType(String type) => state = state.copyWith(sellerType: type);

  void clearFilters() => state = state.clearedFilters();

  void clearAll() => state = const LawyersFilter();

  /// Bosh sahifa yoki boshqa ekrandan kelgan parametrlar:
  /// `q` (≤200 belgi), `area` (yo'nalish kaliti), `region` (hudud kaliti yoki
  /// nomi), `type` (`advokat`|`yurist`). Noma'lum qiymatlar e'tiborsiz
  /// qoldiriladi. (`category` — kategoriya kaliti — ekranning o'zida, kategoriyalar
  /// yuklangach qo'llanadi.)
  /// Web: `app/[locale]/portal/client/lawyers/page.tsx`, `ClientSpecialists.tsx`.
  void applyLink(Map<String, String> params) {
    final q = (params['q'] ?? '').trim();
    final area = params['area'] ?? '';
    final type = params['type'] ?? '';
    state = LawyersFilter(
      query: q.length > 200 ? q.substring(0, 200) : q,
      area: LegalArea.byKey(area) != null ? area : '',
      region: regionKeyOf(params['region']),
      sellerType: type == 'advokat' || type == 'yurist' ? type : '',
    );
  }
}
