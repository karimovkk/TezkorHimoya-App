import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_checklist.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_detail.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_work_order.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/seller_clients_api.dart';

/// Mijoz kartasidagi ish: shu mijozning shu advokat bilan buyurtmalari va
/// ularning nazorat ro'yxati.
class ClientWorkRepository {
  ClientWorkRepository(this._api);

  final SellerClientsApi _api;

  /// Ro'yxatning birinchi sahifasi (eng yangi buyurtmalar).
  static const pageSize = 50;

  /// Ro'yxatda topilmagan faol buyurtmalar tafsiloti — ko'pi bilan shuncha.
  static const maxDetails = 6;

  /// Mijozning buyurtmalari: kartadagi yozuvlar (`orders[]`) va sotuvchi
  /// ro'yxatining birinchi sahifasidagi shu mijoz buyurtmalari
  /// (`client_user_id` bo'yicha) birlashtiriladi. Ro'yxatda yo'q faol
  /// buyurtma tafsiloti alohida o'qiladi (nazorat ro'yxati havolasi va chat
  /// uchun); o'qilmasa — qisqa yozuvi qoladi. Tartib — kartadagidek, keyin
  /// yangilari birinchi.
  Future<List<ClientWorkOrder>> orders(ClientDetail d) async {
    final briefIds = {for (final o in d.orders) o.id};
    final full = <String, ClientWorkOrder>{};
    if (d.userId.isNotEmpty || briefIds.isNotEmpty) {
      try {
        final body = await _api.orders(limit: pageSize, offset: 0);
        for (final row in listFrom(body, const ['items', 'data', 'orders']).whereType<Map>()) {
          final o = ClientWorkOrder.fromJson(dict(row));
          if (o.id.isEmpty) continue;
          final mine = briefIds.contains(o.id) || (d.userId.isNotEmpty && o.clientUserId == d.userId);
          if (mine) full[o.id] = o;
        }
      } on ApiError {
        // Ro'yxat o'qilmadi — kartadagi yozuvlar va tafsilotlar bilan davom etiladi.
      }
    }
    final briefs = [for (final o in d.orders) ClientWorkOrder.fromBrief(o)];
    final wanted = [
      for (final b in briefs)
        if (!full.containsKey(b.id) && b.active) b.id,
    ].take(maxDetails).toList();
    final details = await Future.wait(wanted.map(_detailOrNull));
    for (final o in details.whereType<ClientWorkOrder>()) {
      full[o.id] = o;
    }
    final out = <ClientWorkOrder>[for (final b in briefs) full.remove(b.id) ?? b];
    final rest = full.values.toList()..sort(_newestFirst);
    return [...out, ...rest];
  }

  Future<ClientWorkOrder?> _detailOrNull(String id) async {
    try {
      final raw = ClientWorkOrder.inBody(await _api.order(id), id);
      return raw == null ? null : ClientWorkOrder.fromJson(raw);
    } on ApiError {
      return null;
    }
  }

  /// Nazorat ro'yxati; 404/405 yoki bandsiz — null.
  Future<ClientChecklist?> checklist(String orderId, String url) async {
    try {
      final c = ClientChecklist.fromJson(await _api.checklist(clientChecklistPath(orderId, url)), orderId: orderId);
      return c.items.isEmpty ? null : c;
    } on ApiError catch (e) {
      if (e.status == 404 || e.status == 405) return null;
      rethrow;
    }
  }

  /// Band holatini saqlaydi (sotuvchi buyurtma sahifasidagi tana): izoh va
  /// biriktirilgan dalillar o'zgarishsiz qaytariladi. Javobda to'liq ro'yxat
  /// bo'lsa — u, aks holda null (chaqiruvchi qayta o'qiydi).
  Future<ClientChecklist?> setStatus(
    String orderId,
    ClientCheckItem item,
    ClientCheckStatus status, {
    String? comment,
  }) async {
    List<Map<String, String>> refs(List<ClientCheckFile> list) => [
      for (final f in list) {'id': f.id, 'name': f.name},
    ];
    final body = <String, dynamic>{
      'status': status.wire,
      'comment': (comment ?? item.comment).trim(),
      'files': refs(item.files),
      if (item.images.isNotEmpty || item.imageRequired) 'images': refs(item.images),
    };
    final res = await _api.updateChecklistItem(orderId, item.ref, body);
    return ClientChecklist.hasList(res) ? ClientChecklist.fromJson(res, orderId: orderId) : null;
  }

  static int _newestFirst(ClientWorkOrder a, ClientWorkOrder b) {
    final x = a.createdAt, y = b.createdAt;
    if (x == null && y == null) return 0;
    if (x == null) return 1;
    if (y == null) return -1;
    return y.compareTo(x);
  }
}

final clientWorkRepositoryProvider = Provider<ClientWorkRepository>(
  (ref) => ClientWorkRepository(ref.watch(sellerClientsApiProvider)),
);
