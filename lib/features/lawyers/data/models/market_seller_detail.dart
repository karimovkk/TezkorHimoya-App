import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_review.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';

/// `GET /marketplace/lawyers/{userId}`: sotuvchi (yuqori darajada) + `reviews[]`.
///
/// Web: `marketplace.ts` → `getMarketplaceSeller`.
class MarketSellerDetail {
  const MarketSellerDetail({required this.seller, required this.reviews});

  final MarketSeller seller;
  final List<MarketReview> reviews;

  factory MarketSellerDetail.fromJson(Map<String, dynamic> j) => MarketSellerDetail(
        seller: MarketSeller.fromJson(j),
        reviews: mapList(j['reviews'], MarketReview.fromJson).where((r) => r.isShown).toList(),
      );
}
