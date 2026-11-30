import 'package:tezkor_himoya_app/core/workspace/client_folder_names.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_detail.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/seller_client.dart';

/// Mijozlar bazasi → "Fayllarim"dagi mijoz papkalari ([ClientFolderTarget]).
abstract final class ClientFolderTargets {
  /// Ro'yxatdagi mijoz: platforma mijozi — foydalanuvchi id'si bilan,
  /// qo'lda qo'shilgani — yozuv id'si bilan.
  static ClientFolderTarget ofClient(SellerClient c) =>
      ClientFolderTarget(id: c.id, name: c.name, userId: c.manual ? '' : c.id, code: c.publicId);

  /// Mijoz kartasi.
  static ClientFolderTarget ofDetail(ClientDetail d) =>
      ClientFolderTarget(id: d.id, name: d.name, userId: d.userId, code: d.publicId);

  /// Ro'yxatdagi hamma mijoz (id siz qatorlar ro'yxatga kirmaydi).
  static List<ClientFolderTarget> ofList(List<SellerClient> list) => [for (final c in list) ofClient(c)];
}
