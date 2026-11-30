import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/lawyers_repository.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/catalog_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_review.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/category_catalog_provider.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyers_controller.dart';

/// Xizmat sahifasi uchun sotuvchi va xizmat (faqat ma'lumot).
class ServiceInfo {
  const ServiceInfo({required this.seller, required this.service, this.reviews = const []});

  /// null — mutaxassis tanlanmagan xizmat (Xizmatlar tabidagi kategoriya xizmati).
  final MarketSeller? seller;

  bool get auto => seller == null;

  /// null — sotuvchi bu xizmatni endi ko'rsatmaydi.
  final MarketService? service;

  /// Mutaxassis sharhlari (profil javobidagi `reviews[]` — qo'shimcha
  /// so'rovsiz). Mutaxassis tanlanmagan xizmatda — bo'sh.
  final List<MarketReview> reviews;
}

/// Xizmat sahifasi argumenti: (sotuvchi user ID, xizmat ID). Bo'sh `lawyerId` —
/// mutaxassis tanlanmagan xizmat.
typedef ServiceKey = ({String lawyerId, String serviceId});

/// `GET /marketplace/lawyers/{id}` + `GET .../services` (parallel).
/// Xizmatlar so'rovi xato bo'lsa profil javobidagi `services[]` ishlatiladi.
final serviceInfoProvider = AsyncNotifierProvider.autoDispose.family<ServiceInfoController, ServiceInfo, ServiceKey>(
  ServiceInfoController.new,
);

class ServiceInfoController extends AsyncNotifier<ServiceInfo> {
  ServiceInfoController(this.key);

  final ServiceKey key;

  @override
  Future<ServiceInfo> build() async {
    if (key.lawyerId.isEmpty) return _auto();
    final repo = ref.read(lawyersRepositoryProvider);
    final servicesF = repo.sellerServices(key.lawyerId).then<List<MarketService>?>((v) => v, onError: (_) => null);
    final detail = await repo.seller(key.lawyerId);
    final services = await servicesF;
    return ServiceInfo(
      seller: detail.seller,
      service: _find(services ?? const [], key.serviceId) ?? _find(detail.seller.services, key.serviceId),
      reviews: detail.reviews,
    );
  }

  static MarketService? _find(List<MarketService> list, String id) {
    for (final s in list) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Mutaxassis tanlanmagan xizmat: yuklangan ro'yxatdagi birinchi taklifi.
  /// Yuklangan mutaxassislarda topilmasa — o'qilgan katalogdagi xizmat
  /// ([catalogServicesIndexProvider]).
  Future<ServiceInfo> _auto() async {
    final list = await ref.read(lawyersListProvider.future);
    for (final seller in list.items) {
      final x = _find(seller.services, key.serviceId);
      if (x != null) {
        return ServiceInfo(
          seller: null,
          service: MarketService(
            id: x.id,
            title: x.title,
            categoryId: x.categoryId,
            categoryTitle: x.categoryTitle,
            deliveryMinutes: x.deliveryMinutes,
            experienceNote: '',
            advokatRequired: x.advokatRequired,
          ),
        );
      }
    }
    final c = ref.read(catalogServicesIndexProvider)[key.serviceId];
    return ServiceInfo(seller: null, service: c == null ? null : _fromCatalog(c));
  }

  static MarketService _fromCatalog(CatalogService c) => MarketService(
    id: c.id,
    title: c.title,
    categoryId: c.categoryId,
    categoryTitle: c.categoryTitle,
    deliveryMinutes: c.deliveryMinutes,
    experienceNote: '',
    advokatRequired: c.advokatRequired,
  );
}
