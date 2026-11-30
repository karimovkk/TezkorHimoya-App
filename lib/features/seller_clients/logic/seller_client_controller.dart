import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_detail.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/seller_clients_repository.dart';

/// Mijoz kartasi (`GET /lawyers/me/clients/{id}`). Qiymat null — 404: bu
/// mijoz bilan ish topilmadi (xato emas).
final sellerClientProvider = AsyncNotifierProvider.autoDispose.family<SellerClientController, ClientDetail?, String>(
  SellerClientController.new,
);

class SellerClientController extends AsyncNotifier<ClientDetail?> {
  SellerClientController(this.clientId);

  final String clientId;

  @override
  Future<ClientDetail?> build() => ref.read(sellerClientsRepositoryProvider).detail(clientId);

  /// Tortib yangilash: xato bo'lsa eski karta qoladi va xato tashlanadi.
  Future<void> refresh() async {
    try {
      final d = await ref.read(sellerClientsRepositoryProvider).detail(clientId);
      if (ref.mounted) state = AsyncData(d);
    } catch (e, st) {
      if (ref.mounted && !state.hasValue) state = AsyncError(e, st);
      rethrow;
    }
  }
}
