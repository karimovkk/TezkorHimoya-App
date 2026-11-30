import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_api.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_repository.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_live_content.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_status_head.dart';

import '../profile/fake_api.dart';

// 2026-11-23 (BACKEND FIXES LIVE): mijozning o'z bekor qilish yo'li
// `POST /urgent-advokat/requests/{id}/cancel {reason?}` va express qo'ng'iroq
// ulanmay so'rov navbatga qaytganda (`urgent_advokat.express_call_unanswered`)
// so'rov sahifasidagi holat. Tarmoq yo'q — hamma so'rov FakeApi da.

final _now = DateTime.utc(2026, 11, 23, 12);
String _at(Duration d) => _now.add(d).toIso8601String();

/// Express so'rov: navbatchi advokatga biriktirilgan edi, keyin navbatga qaytdi.
UrgentRequest _backToPool({String by = '', bool express = true}) => UrgentRequest.fromJson({
  'id': 'r1',
  'status': 'open_pool',
  'client': {'id': 'u-client', 'name': 'Aziz'},
  'created_at': _at(const Duration(minutes: -9)),
  'payload': {
    'immediate_call': express,
    'assignment_mode': express ? 'direct_on_duty_call' : 'callcenter_pool',
    'status_history': [
      {'from': '', 'to': 'claimed', 'changed_at': _at(const Duration(minutes: -9))},
      {'from': 'claimed', 'to': 'open_pool', 'changed_by_user_id': by, 'changed_at': _at(const Duration(minutes: -2))},
    ],
  },
});

void main() {
  late AppLocalizations l;
  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));

  group('client cancel', () {
    test('posts to the client route with the reason; the answer record is used as is', () async {
      final api = FakeApi((method, path, body) => {'id': 'r1', 'status': 'cancelled'});
      final r = await UrgentRepository(UrgentApi(api)).cancel('r1', 'Kerak emas');
      expect([for (final c in api.calls) '${c.method} ${c.path}'], ['POST /urgent-advokat/requests/r1/cancel']);
      expect(api.calls.single.body, {'reason': 'Kerak emas'});
      expect(r.status, 'cancelled');
    });

    test('an empty reason is not sent; an answer without the record re-reads it', () async {
      final api = FakeApi((method, path, body) => method == 'GET' ? {'id': 'r1', 'status': 'cancelled'} : {'ok': true});
      final r = await UrgentRepository(UrgentApi(api)).cancel('r1', '  ');
      expect(api.calls.first.body, isEmpty);
      expect(
        [for (final c in api.calls) '${c.method} ${c.path}'],
        ['POST /urgent-advokat/requests/r1/cancel', 'GET /urgent-advokat/requests/r1'],
      );
      expect(r.status, 'cancelled');
    });

    test('an old backend without the route (404 Not Found) falls back to the call-center route', () async {
      final api = FakeApi((method, path, body) {
        if (path.startsWith('/urgent-advokat')) throw ApiError(404, message: 'Not Found');
        return {'id': 'r1', 'status': 'cancelled'};
      });
      await UrgentRepository(UrgentApi(api)).cancel('r1', 'Kerak emas');
      expect(
        [for (final c in api.calls) c.path],
        ['/urgent-advokat/requests/r1/cancel', '/call-center/urgent-advokat/requests/r1/cancel'],
      );
    });

    test('409 urgent_request_not_cancellable is not retried and is recognised', () async {
      final err = ApiError.fromResponse(409, {
        'detail': {'code': 'urgent_request_not_cancellable', 'status': 'in_progress'},
      });
      final api = FakeApi((method, path, body) => throw err);
      await expectLater(UrgentRepository(UrgentApi(api)).cancel('r1', 'x'), throwsA(isA<ApiError>()));
      expect(api.calls, hasLength(1));
      expect(UrgentRepository.isNotCancellable(err), isTrue);
      // 404 "topilmadi" (yozuv yo'q) — eski yo'lga o'tilmaydi.
      final missing = FakeApi((method, path, body) => throw ApiError(404, message: 'urgent_request_not_found'));
      await expectLater(UrgentRepository(UrgentApi(missing)).cancel('r1', 'x'), throwsA(isA<ApiError>()));
      expect(missing.calls, hasLength(1));
    });
  });

  group('express call unanswered → back to the pool', () {
    test('the model sees the return; the client hanging up is told apart', () {
      final missed = _backToPool();
      expect(missed.poolReturn?.from, 'claimed');
      expect(missed.expressUnanswered, isTrue);
      expect(missed.poolReturnByClient, isFalse);
      expect(_backToPool(by: 'u-client').poolReturnByClient, isTrue);
      // Navbatdagi oddiy so'rov (biriktirilmagan) — qaytish emas.
      final fresh = UrgentRequest.fromJson({
        'id': 'r2',
        'status': 'open_pool',
        'payload': {
          'immediate_call': true,
          'status_history': [
            {'to': 'open_pool', 'changed_at': _at(Duration.zero)},
          ],
        },
      });
      expect(fresh.poolReturn, isNull);
      expect(fresh.expressUnanswered, isFalse);
      // Navbat rejimidagi so'rov operator qaytargan bo'lsa — "javob bermadi" deyilmaydi.
      expect(_backToPool(express: false).expressUnanswered, isFalse);
    });

    test('the status line says "the advocate did not answer" and keeps searching', () {
      final v = UrgentStatusHead.viewOf(l, _backToPool())!;
      expect(v.title, l.urgentHeadUnanswered);
      expect(v.text, l.urgentHintBackToPool);
      expect(v.searching, isTrue);
      expect(v.icon, AppIcons.duoSearch);
      expect(v.since, DateTime.parse(_at(const Duration(minutes: -2))));
      expect(UrgentStatusHead.viewOf(l, _backToPool(), brief: true)!.text, isEmpty);
    });

    test('the Live Activity says the same and counts from the return', () {
      final c = urgentLiveContent(l, _backToPool(), now: _now);
      expect(c.title, l.urgentHeadUnanswered);
      expect(c.phase, UrgentLivePhase.queued);
      expect(c.startedAt, DateTime.parse(_at(const Duration(minutes: -2))));
      expect(urgentLiveContent(l, _backToPool(by: 'u-client'), now: _now).title, l.urgentHeadCallCancelled);
    });

    test('the client hung up: "call cancelled"; a plain queued request keeps "finding an advocate"', () {
      expect(UrgentStatusHead.viewOf(l, _backToPool(by: 'u-client'))!.title, l.urgentHeadCallCancelled);
      final queued = UrgentRequest.fromJson({
        'id': 'r3',
        'status': 'open_pool',
        'payload': {'immediate_call': false},
      });
      expect(UrgentStatusHead.viewOf(l, queued)!.title, l.urgentHeadOpenPool);
    });
  });
}
