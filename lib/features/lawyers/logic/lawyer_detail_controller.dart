import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/lawyers_repository.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller_detail.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/private_chat_room.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/seller_rating.dart';

/// Profil: `GET /marketplace/lawyers/{userId}` (sharhlar bilan). 404 — topilmadi.
final lawyerDetailProvider = AsyncNotifierProvider.autoDispose
    .family<LawyerDetailController, MarketSellerDetail, String>(LawyerDetailController.new);

class LawyerDetailController extends AsyncNotifier<MarketSellerDetail> {
  LawyerDetailController(this.userId);

  final String userId;

  @override
  Future<MarketSellerDetail> build() => ref.read(lawyersRepositoryProvider).seller(userId);
}

/// Sotuvchi xizmatlari (`/services`); profil javobidagi `services[]` ni almashtiradi.
final lawyerServicesProvider = FutureProvider.autoDispose.family<List<MarketService>, String>(
  (ref, userId) => ref.read(lawyersRepositoryProvider).sellerServices(userId),
);

/// Reyting tarkibi. Xato bo'lsa bo'lim ko'rsatilmaydi.
final lawyerRatingProvider = FutureProvider.autoDispose.family<SellerRating, String>(
  (ref, userId) => ref.read(lawyersRepositoryProvider).rating(userId),
);

/// Mijoz bilan sotuvchi o'rtasidagi mavjud xususiy chat (`GET
/// /lawyers/{id}/private-chat`). Xona bo'lsa — profilda "Chatni ochish";
/// bo'lmasa (yoki xato) — tugma yo'q. Yangi xona ilovada ochilmaydi.
final privateChatRoomProvider = FutureProvider.autoDispose.family<PrivateChatRoom?, String>(
  (ref, sellerUserId) => ref.read(lawyersRepositoryProvider).privateChat(sellerUserId),
);
