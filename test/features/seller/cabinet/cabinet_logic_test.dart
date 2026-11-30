import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/achievements_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_controller.dart';

import 'cabinet_fake_api.dart';

class _QuietSocket implements UserSocket {
  @override
  Stream<Map<String, dynamic>> on(String prefix) => const Stream.empty();

  @override
  Stream<void> get reconnected => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Session extends SessionController {
  _Session(this._state);
  final SessionState _state;
  @override
  SessionState build() => _state;
}

SessionState _seller({SellerAccess? cached}) => SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson(const {'id': 'u1', 'role': 'advokat', 'name': 'Dilshod Rahimov', 'account_status': 'active'}),
  seller: cached,
);

const _cabinet = {
  'account_status': 'active',
  'limited_access': false,
  'verification': {'status': 'approved', 'is_verified': true},
  'profile': {'lawyer_name': 'Dilshod Rahimov'},
};

/// Har so'rov o'z [Completer] i bilan kutadi — javob tartibini test boshqaradi.
(ProviderContainer, CabinetFakeApi, List<Completer<Object?>>) _controlled() {
  final pending = <Completer<Object?>>[];
  final api = CabinetFakeApi((c) {
    final done = Completer<Object?>();
    pending.add(done);
    return done.future;
  });
  final container = ProviderContainer.test(
    overrides: [apiClientProvider.overrideWithValue(api), userSocketProvider.overrideWithValue(_QuietSocket())],
    retry: (_, _) => null,
  );
  return (container, api, pending);
}

Map<String, dynamic> _achievements(List<String> roots, {bool hasMore = false}) => {
  'groups': [
    for (final r in roots)
      {
        'root_id': r,
        'current': {'id': '$r-v1', 'root_id': r, 'status': 'approved'},
      },
  ],
  'total': 10,
  'has_more': hasMore,
};

void main() {
  group('CabinetController', () {
    test('a cabinet error reaches the screen as it is (not as "no internet")', () async {
      final api = CabinetFakeApi((c) => throw ApiError(500, data: const {'request_id': 'req-7'}));
      final container = ProviderContainer.test(
        overrides: [apiClientProvider.overrideWithValue(api), sessionProvider.overrideWith(() => _Session(_seller()))],
        retry: (_, _) => null,
      );
      container.listen(cabinetProvider, (_, _) {});

      await expectLater(
        container.read(cabinetProvider.future),
        throwsA(
          isA<ApiError>().having((e) => e.status, 'status', 500).having((e) => e.requestId, 'requestId', 'req-7'),
        ),
      );
      expect(api.to('/lawyers/me/cabinet'), hasLength(1));
    });

    test('refresh throws, so a failed reload is not silent; the cache stays', () async {
      final api = CabinetFakeApi((c) => throw ApiError.network());
      final container = ProviderContainer.test(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          sessionProvider.overrideWith(() => _Session(_seller(cached: SellerAccess.fromJson(_cabinet)))),
        ],
        retry: (_, _) => null,
      );
      container.listen(cabinetProvider, (_, _) {});

      final cached = await container.read(cabinetProvider.future);
      expect(cached.verified, isTrue);
      await expectLater(container.read(cabinetProvider.notifier).refresh(), throwsA(isA<ApiError>()));
      expect(container.read(cabinetProvider).value?.verified, isTrue);
    });

    test('without a cache the cabinet is loaded and stored in the session', () async {
      final api = CabinetFakeApi((c) => _cabinet);
      final container = ProviderContainer.test(
        overrides: [apiClientProvider.overrideWithValue(api), sessionProvider.overrideWith(() => _Session(_seller()))],
        retry: (_, _) => null,
      );
      container.listen(cabinetProvider, (_, _) {});

      final data = await container.read(cabinetProvider.future);
      expect(data.statusKey, 'approved');
      expect(container.read(sessionProvider).seller, isNotNull);
      expect(container.read(sessionCabinetProvider)?.approved, isTrue);
    });
  });

  group('stale "load more"', () {
    test('achievements: a late page does not overwrite a newer status filter', () async {
      final (container, api, pending) = _controlled();
      container.listen(achievementsProvider, (_, _) {});
      await pumpEventQueue();
      pending[0].complete(_achievements(['r1'], hasMore: true));
      await container.read(achievementsProvider.future);

      // Keyingi sahifa yo'lda turganda filtr o'zgaradi.
      final ctrl = container.read(achievementsProvider.notifier);
      final more = ctrl.loadMore();
      await pumpEventQueue();
      expect(api.calls, hasLength(2));
      ctrl.setStatus('approved');
      await container.pump();
      await pumpEventQueue();
      expect(api.calls, hasLength(3));
      expect(api.calls[2].query?['status'], 'approved');
      pending[2].complete(_achievements(['a1']));
      await container.read(achievementsProvider.future);

      // Eski filtrning javobi endi keladi — tashlanadi.
      pending[1].complete(_achievements(['r2']));
      await more;
      final s = container.read(achievementsProvider).value!;
      expect(s.status, 'approved');
      expect(s.groups.map((g) => g.rootId), ['a1']);
      expect(s.loadingMore, isFalse);
    });

    test('achievements: a stale failure is not reported', () async {
      final (container, _, pending) = _controlled();
      container.listen(achievementsProvider, (_, _) {});
      await pumpEventQueue();
      pending[0].complete(_achievements(['r1'], hasMore: true));
      await container.read(achievementsProvider.future);

      final ctrl = container.read(achievementsProvider.notifier);
      final more = ctrl.loadMore();
      await pumpEventQueue();
      ctrl.setStatus('rejected');
      await container.pump();
      await pumpEventQueue();
      pending[2].complete(_achievements(const []));
      await container.read(achievementsProvider.future);

      pending[1].completeError(ApiError(500));
      await expectLater(more, completes);
      expect(container.read(achievementsProvider).value!.status, 'rejected');
    });

    test('achievements: no page is requested from the old list while it reloads', () async {
      final (container, api, pending) = _controlled();
      container.listen(achievementsProvider, (_, _) {});
      await pumpEventQueue();
      pending[0].complete(_achievements(['r1'], hasMore: true));
      await container.read(achievementsProvider.future);

      final ctrl = container.read(achievementsProvider.notifier);
      ctrl.setStatus('approved');
      await container.pump();
      await pumpEventQueue();
      expect(api.calls, hasLength(2), reason: 'the reload for the new filter');

      await ctrl.loadMore();
      expect(api.calls, hasLength(2));
      pending[1].complete(_achievements(['a1']));
      final s = await container.read(achievementsProvider.future);
      expect(s.status, 'approved');
      expect(s.groups.map((g) => g.rootId), ['a1']);
    });
  });
}
