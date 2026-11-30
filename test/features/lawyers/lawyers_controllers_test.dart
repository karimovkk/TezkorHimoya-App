import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/lawyers_repository.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_ai_result.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_list_page.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/service_passport.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/ai_search_controller.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyers_controller.dart';

import '../profile/fake_api.dart';

/// Hech qayerga ulanmaydigan mijoz: repozitoriyda override qilinmagan metod
/// chaqirilsa test yiqiladi (production'ga so'rov ketmaydi).
ApiClient _noNetwork() => FakeApi((method, path, _) => throw StateError('no network in tests: $method $path'));

/// Tarmoqsiz repozitoriy: har metod javobini test boshqaradi.
class _Repo extends LawyersRepository {
  _Repo() : super(_noNetwork());

  // Ro'yxat: offset → javob (null — darhol 100 ta qator).
  final sellerOffsets = <int>[];
  final sellerSorts = <String>[];
  final gates = <int, Completer<MarketListPage>>{};

  // AI qidiruv.
  final aiTokens = <CancelToken?>[];
  final aiCalls = <Completer<MarketAiResult>>[];

  static MarketListPage page(int from, {int total = 300}) => MarketListPage(
    items: [
      for (var i = from; i < from + 100; i++) MarketSeller.fromJson({'user_id': 'u$i', 'lexgo_verified': true}),
    ],
    rawCount: 100,
    total: total,
    meta: null,
  );

  @override
  Future<MarketListPage> sellers({required int offset, required String sort, required bool includeMeta}) {
    sellerOffsets.add(offset);
    sellerSorts.add(sort);
    final gate = gates.remove(offset);
    return gate?.future ?? Future.value(page(offset));
  }

  @override
  Future<MarketAiResult> aiSearch(
    String query, {
    String region = '',
    String sellerType = '',
    CancelToken? cancelToken,
  }) {
    aiTokens.add(cancelToken);
    final c = Completer<MarketAiResult>();
    aiCalls.add(c);
    return c.future;
  }

  /// Xizmat pasporti (xizmat sahifasi) — bu testlarda yo'q (404).
  @override
  Future<ServicePassport?> servicePassport(String serviceId) async => null;
}

class _Socket implements UserSocket {
  final frames = StreamController<Map<String, dynamic>>.broadcast();
  final reconnects = StreamController<void>.broadcast();

  @override
  Stream<Map<String, dynamic>> get events => frames.stream;

  @override
  Stream<void> get reconnected => reconnects.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

MarketAiResult _ai(String q) => MarketAiResult.fromJson({'matches': []}, query: q);

void main() {
  late _Repo repo;
  late _Socket socket;

  /// [api] — `apiClientProvider` uchun (berilmasa tarmoqsiz mijoz).
  ProviderContainer make({ApiClient? api}) {
    repo = _Repo();
    socket = _Socket();
    final c = ProviderContainer(
      overrides: [
        lawyersRepositoryProvider.overrideWithValue(repo),
        userSocketProvider.overrideWithValue(socket),
        apiClientProvider.overrideWithValue(api ?? _noNetwork()),
      ],
      retry: (_, _) => null,
    );
    addTearDown(c.dispose);
    return c;
  }

  group('LawyersController', () {
    test('always asks for sort=recommended', () async {
      final c = make();
      c.listen(lawyersListProvider, (_, _) {});
      await c.read(lawyersListProvider.future);
      await c.read(lawyersListProvider.notifier).loadMore();
      expect(repo.sellerSorts, ['recommended', 'recommended']);
    });

    test('a page that arrives after pull-to-refresh replaced the list is dropped', () async {
      final c = make();
      c.listen(lawyersListProvider, (_, _) {});
      final ctrl = c.read(lawyersListProvider.notifier);
      await c.read(lawyersListProvider.future);
      await ctrl.loadMore();
      expect(c.read(lawyersListProvider).value!.rawCount, 200);

      final gate = Completer<MarketListPage>();
      repo.gates[200] = gate;
      final more = ctrl.loadMore();
      await ctrl.refresh();
      expect(c.read(lawyersListProvider).value!.rawCount, 100);

      gate.complete(_Repo.page(200));
      await more;
      final s = c.read(lawyersListProvider).value!;
      expect(s.rawCount, 100, reason: 'rows 200-299 do not continue a list of 100');
      expect(s.items.length, 100);
      expect(s.loadingMore, isFalse);

      await ctrl.loadMore();
      final next = c.read(lawyersListProvider).value!;
      expect(next.items.map((x) => x.userId), [for (var i = 0; i < 200; i++) 'u$i']);
      expect(repo.sellerOffsets, [0, 100, 200, 0, 100]);
    });
  });

  group('AiSearchController', () {
    test('a new run, clear() and disposal cancel the request in flight', () async {
      final c = make();
      final sub = c.listen(aiSearchProvider, (_, _) {});
      final ctrl = c.read(aiSearchProvider.notifier);

      final first = ctrl.run('ishdan bo\'shatish');
      final second = ctrl.run('ijara shartnomasi');
      expect(repo.aiTokens[0]!.isCancelled, isTrue);
      expect(repo.aiTokens[1]!.isCancelled, isFalse);

      repo.aiCalls[1].complete(_ai('ijara shartnomasi'));
      await second;
      repo.aiCalls[0].completeError(ApiError.aborted());
      await first;
      expect(c.read(aiSearchProvider).result?.query, 'ijara shartnomasi');
      expect(c.read(aiSearchProvider).pending, '');
      expect(c.read(marketAiAvailableProvider), isTrue, reason: 'an abort is not a missing route');

      unawaited(ctrl.run('aliment'));
      ctrl.clear();
      expect(repo.aiTokens[2]!.isCancelled, isTrue);
      expect(c.read(aiSearchProvider).pending, '');

      unawaited(ctrl.run('meros'));
      sub.close();
      await Future<void>.delayed(Duration.zero);
      expect(repo.aiTokens[3]!.isCancelled, isTrue, reason: 'provider disposed');
    });
  });
}
