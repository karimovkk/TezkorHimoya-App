import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/paged.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'models/sos_request.dart';
import 'sos_api.dart';

final sosRepositoryProvider = Provider<SosRepository>((ref) => SosRepository(SosApi(ref.watch(apiClientProvider))));

/// Shoshilinch yordam: so'rov → model.
class SosRepository {
  SosRepository(this._api);

  final SosApi _api;

  /// Murojaatlarim (`GET /sos/me`, yangisi birinchi). Eski backendda yo'l
  /// yo'q (404/405) — bo'sh ro'yxat.
  Future<Page<SosRequest>> mine({int limit = 20, int offset = 0}) async {
    try {
      return Page.from(
        await _api.mine(limit: limit, offset: offset),
        SosRequest.fromJson,
        offset: offset,
        limit: limit,
      );
    } on ApiError catch (e) {
      if (e.isRouteMissing) return const Page.empty();
      rethrow;
    }
  }
}
