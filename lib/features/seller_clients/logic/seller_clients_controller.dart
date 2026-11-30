import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/workspace/client_folders.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/seller_client.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/seller_clients_repository.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/client_folder_targets.dart';

/// Mijozlar ro'yxati (`GET /lawyers/me/clients`). Sahifa yopilsa tashlanadi.
///
/// Ro'yxat har yuklanganda "Fayllarim"dagi mijoz papkalari tekshiriladi
/// ([clientFoldersProvider]: yangi mijozga «Mijozlar» ichida papka; fonda,
/// jim, sessiyada bir marta).
final sellerClientsProvider = AsyncNotifierProvider.autoDispose<SellerClientsController, List<SellerClient>>(
  SellerClientsController.new,
);

class SellerClientsController extends AsyncNotifier<List<SellerClient>> {
  @override
  Future<List<SellerClient>> build() async {
    final list = await ref.read(sellerClientsRepositoryProvider).list();
    _syncFolders(list);
    return list;
  }

  /// Qayta o'qish (tortib yangilash, mijoz qo'shilgach). Xato bo'lsa eski
  /// ro'yxat qoladi va xato tashlanadi (ekran qisqa xabar ko'rsatadi);
  /// ro'yxat hali yo'q bo'lsa — xato holati.
  Future<void> refresh() async {
    try {
      final list = await ref.read(sellerClientsRepositoryProvider).list();
      if (!ref.mounted) return;
      state = AsyncData(list);
      _syncFolders(list);
    } catch (e, st) {
      if (ref.mounted && !state.hasValue) state = AsyncError(e, st);
      rethrow;
    }
  }

  void _syncFolders(List<SellerClient> list) {
    if (list.isEmpty) return;
    unawaited(ref.read(clientFoldersProvider.notifier).sync(clients: ClientFolderTargets.ofList(list)));
  }
}
