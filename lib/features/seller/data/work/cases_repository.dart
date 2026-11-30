import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/cases_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/case_client.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/order_status_entry.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_case.dart';

final casesRepositoryProvider = Provider<CasesRepository>(
  (ref) => CasesRepository(CasesApi(ref.read(apiClientProvider))),
);

/// Advokat ishlari: JSON → modellar.
class CasesRepository {
  CasesRepository(this._api);

  final CasesApi _api;

  Future<List<SellerCase>> list() async =>
      mapList(listFrom(await _api.list(), const ['cases', 'items', 'data']), SellerCase.fromJson);

  /// Holat, bosqich va keyingi qadamni saqlaydi. Javobda ish bo'lsa — u.
  Future<SellerCase?> update(String caseId, {required String status, String stage = '', String nextAction = ''}) async {
    final body = <String, dynamic>{
      'status': status,
      if (stage.trim().isNotEmpty) 'stage': stage.trim(),
      if (nextAction.trim().isNotEmpty) 'next_action': nextAction.trim(),
    };
    final d = dict(await _api.update(caseId, body));
    return str(d['id']).isEmpty ? null : SellerCase.fromJson(d);
  }

  Future<List<CaseClient>> clients() async =>
      mapList(listFrom(await _api.clients(), const ['items', 'data']), CaseClient.fromJson);

  Future<List<OrderStatusEntry>> orderHistory(String orderId) async => mapList(
    listFrom(await _api.orderHistory(orderId), const ['items', 'data', 'history']),
    OrderStatusEntry.fromJson,
  );

  Future<void> moveOrder(String orderId, String status, {String note = ''}) =>
      _api.moveOrder(orderId, {'status': status, if (note.trim().isNotEmpty) 'note': note.trim()});
}
