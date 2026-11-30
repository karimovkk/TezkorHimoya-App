import 'package:tezkor_himoya_app/features/lawyers/data/models/category_row.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyers_filter.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/seller_filter.dart';

/// Mutaxassisning xizmat taklifi: kim va qaysi xizmati.
typedef ServiceOffer = ({MarketSeller seller, MarketService offer});

/// [serviceId] xizmatini taklif qilayotgan mutaxassislar — yuklangan ro'yxat
/// tartibida (backend tavsiyasi), har biri bir marta.
List<ServiceOffer> serviceOffers(List<MarketSeller> sellers, String serviceId) {
  final seen = <String>{};
  final out = <ServiceOffer>[];
  for (final s in sellers) {
    for (final x in s.services) {
      if (x.id != serviceId) continue;
      if (seen.add(s.userId)) out.add((seller: s, offer: x));
      break;
    }
  }
  return out;
}

/// Xizmatlar ro'yxatidagi faol filtrlarga (qidiruv va tanlangan xizmatdan
/// tashqari: hudud, tur, yo'nalish yoki kategoriya, baho, tajriba, til)
/// mos mutaxassislar — kategoriya/yo'nalish xizmatlari kartasidagi son shu
/// ro'yxatdan sanaladi.
List<MarketSeller> serviceSellers({
  required List<MarketSeller> items,
  required LawyersFilter filter,
  required SellerLabels labels,
  required List<CategoryRow> treeRows,
}) => filterSellers(
  items: items,
  filter: filter.copyWith(query: '', service: ''),
  aiHit: null,
  labels: labels,
  treeRows: treeRows,
);

/// Xizmat sahifasidagi takliflar: [serviceSellers] dan shu xizmatni taklif
/// qilayotganlar — kategoriya kartasidagi "N ta mutaxassis" va "Hammasi"
/// ochadigan ro'yxat bilan bir xil.
List<ServiceOffer> filteredServiceOffers({
  required List<MarketSeller> items,
  required LawyersFilter filter,
  required SellerLabels labels,
  required List<CategoryRow> treeRows,
  required String serviceId,
}) => serviceOffers(serviceSellers(items: items, filter: filter, labels: labels, treeRows: treeRows), serviceId);
