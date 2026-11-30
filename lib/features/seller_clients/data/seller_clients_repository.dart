import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_detail.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_input.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/conflict_result.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/seller_client.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/seller_clients_api.dart';

/// Mijozlar bazasi: JSON → modellar.
class SellerClientsRepository {
  SellerClientsRepository(this._api);

  final SellerClientsApi _api;

  Future<List<SellerClient>> list() async => SellerClient.listFromBody(await _api.clients());

  /// Mijoz kartasi; 404 — null (bu mijoz bilan ish topilmadi — xato emas).
  Future<ClientDetail?> detail(String id) async {
    try {
      return ClientDetail.fromJson(dict(await _api.client(id)));
    } on ApiError catch (e) {
      if (e.isNotFound) return null;
      rethrow;
    }
  }

  Future<ConflictResult> check(ConflictQuery query) async =>
      ConflictResult.fromJson(dict(await _api.checkConflict(query.toJson())));

  /// Bir nechta tekshiruv parallel; muvaffaqiyatlilari birlashtiriladi.
  /// Hammasi xato bo'lsa — birinchi xato tashlanadi. Bo'sh ro'yxat — null.
  Future<ConflictResult?> checkAll(List<ConflictQuery> queries) async {
    if (queries.isEmpty) return null;
    // Natijalar so'rovlar tartibida (birinchi so'rov mosliklari — birinchi).
    final out = List<ConflictResult?>.filled(queries.length, null);
    Object? firstError;
    StackTrace? firstStack;
    await Future.wait([
      for (var i = 0; i < queries.length; i++)
        check(queries[i]).then<void>(
          (r) => out[i] = r,
          onError: (Object e, StackTrace st) {
            firstError ??= e;
            firstStack ??= st;
          },
        ),
    ]);
    final results = out.whereType<ConflictResult>().toList();
    if (results.isEmpty) Error.throwWithStackTrace(firstError!, firstStack!);
    return ConflictResult.merge(results);
  }

  /// Yangi mijoz; qaytadi — yozuv id'si (javobda bo'lmasa — '').
  Future<String> create(ClientInput input) async => createdIdOf(await _api.create(input.toJson()));

  /// `POST /lawyers/me/clients` javobidan id: tekis, `client` yoki `data` ichida.
  static String createdIdOf(Object? body) {
    final d = dict(body);
    for (final m in [d, dict(d['client']), dict(d['data']), dict(d['item'])]) {
      final id = str(pick(m, const ['id', 'client_id', 'client_record_id'])).trim();
      if (id.isNotEmpty) return id;
    }
    return '';
  }
}

final sellerClientsRepositoryProvider = Provider<SellerClientsRepository>(
  (ref) => SellerClientsRepository(ref.watch(sellerClientsApiProvider)),
);
