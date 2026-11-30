import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/offers_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/offers_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';

import 'work_fakes.dart';

/// Bitta javob amali (2026-11-20): bosh sahifa, Buyurtmalar va buyurtma sahifasi
/// bir xil natija oladi — avvalgi `offersProvider` / `sellerOrderProvider`
/// qoidalari aynan saqlangan.
const _cabinet = 'GET /lawyers/me/cabinet';

void main() {
  group('answerOutcomeOf — the same order of rules as the web OrderActions', () {
    test('deadline expired, taken (409), forbidden (403); dialog codes and others are thrown', () {
      expect(
        answerOutcomeOf(ApiError(409, code: 'assignment_response_deadline_expired')),
        AnswerOutcome.expired,
        reason: 'the deadline code wins over the status',
      );
      expect(answerOutcomeOf(ApiError(409, message: 'olingan')), AnswerOutcome.taken);
      expect(answerOutcomeOf(ApiError.fromResponse(403, {'detail': "Ruxsat yo'q"})), AnswerOutcome.forbidden);
      for (final code in answerErrorCodes) {
        expect(answerOutcomeOf(ApiError(409, code: code)), isNull, reason: code);
      }
      expect(answerOutcomeOf(ApiError(500)), isNull);
      expect(answerOutcomeOf(ApiError(422)), isNull);
      expect(offerErrorCodes, same(answerErrorCodes));
    });
  });

  group('AnswerController', () {
    test('accept: POST /orders/{id}/accept, outcome stored, the cabinet is re-read', () async {
      final api = FakeWorkApi({'POST /orders/o1/accept': (_, _) => const <String, dynamic>{}});
      final c = workContainer(api);
      final n = c.read(answerProvider.notifier);

      expect(await n.accept('o1'), AnswerOutcome.accepted);
      expect(c.read(answerProvider).outcomeOf('o1'), AnswerOutcome.accepted);
      expect(c.read(answerProvider).isBusy('o1'), isFalse);
      await pumpEventQueue();
      expect(api.calls, ['POST /orders/o1/accept', _cabinet]);
    });

    test('decline: reason code, text and note in the body (web body)', () async {
      final api = FakeWorkApi({
        'POST /orders/o1/decline': (_, _) => const <String, dynamic>{},
        'POST /orders/o2/decline': (_, _) => const <String, dynamic>{},
      });
      final c = workContainer(api);
      final n = c.read(answerProvider.notifier);

      expect(await n.decline('o1', reasonCode: 'other', note: '  Ish hajmi katta  '), AnswerOutcome.declined);
      expect(api.bodies['POST /orders/o1/decline'], {
        'reason_code': 'other',
        'reason_text': 'Ish hajmi katta',
        'reason': 'Ish hajmi katta',
        'note': 'Ish hajmi katta',
      });
      await n.decline('o2', reasonCode: 'busy');
      expect(api.bodies['POST /orders/o2/decline'], {'reason_code': 'busy', 'reason': 'busy'});
    });

    test('409 → taken, deadline code → expired, 403 → forbidden with its reason; cabinet re-read each time', () async {
      final forbidden = ApiError.fromResponse(403, {'detail': "Ruxsat yo'q"});
      final api = FakeWorkApi({
        'POST /orders/a/accept': (_, _) => throw ApiError(409, message: 'Boshqa ijrochi oldi'),
        'POST /orders/b/accept': (_, _) => throw ApiError(400, code: 'assignment_response_deadline_expired'),
        'POST /orders/c/decline': (_, _) => throw forbidden,
      });
      final c = workContainer(api);
      final n = c.read(answerProvider.notifier);

      expect(await n.accept('a'), AnswerOutcome.taken);
      expect(await n.accept('b'), AnswerOutcome.expired);
      expect(await n.decline('c', reasonCode: 'busy'), AnswerOutcome.forbidden);
      final s = c.read(answerProvider);
      expect(s.outcomes, {'a': AnswerOutcome.taken, 'b': AnswerOutcome.expired, 'c': AnswerOutcome.forbidden});
      expect(s.forbiddenOf('c'), same(forbidden));
      expect(s.forbiddenOf('a'), isNull);
      expect(n.errorOf('a')!.isConflict, isTrue);
      await pumpEventQueue();
      expect(api.count(_cabinet), 3);
    });

    test('dialog codes and other errors are thrown, nothing is marked, the cabinet is still re-read', () async {
      final api = FakeWorkApi({
        'POST /orders/a/decline': (_, _) => throw ApiError(422, code: 'decline_reason_required'),
        'POST /orders/b/accept': (_, _) => throw ApiError(500),
      });
      final c = workContainer(api);
      final n = c.read(answerProvider.notifier);

      await expectLater(n.decline('a', reasonCode: 'other'), throwsA(isA<ApiError>()));
      await expectLater(n.accept('b'), throwsA(isA<ApiError>()));
      expect(c.read(answerProvider).outcomes, isEmpty);
      expect(c.read(answerProvider).busy, isEmpty);
      await pumpEventQueue();
      expect(api.count(_cabinet), 2);
    });

    test('a second tap while the first is on its way sends nothing new (home + inbox at once)', () async {
      final gate = Completer<void>();
      final api = FakeWorkApi({
        'POST /orders/o1/accept': (_, _) async {
          await gate.future;
          return const <String, dynamic>{};
        },
      });
      final c = workContainer(api);
      final n = c.read(answerProvider.notifier);

      final first = n.accept('o1');
      final second = n.accept('o1');
      await pumpEventQueue();
      expect(c.read(answerProvider).isBusy('o1'), isTrue);
      gate.complete();
      expect(await first, AnswerOutcome.accepted);
      expect(await second, AnswerOutcome.accepted);
      expect(api.count('POST /orders/o1/accept'), 1);
      expect(c.read(answerProvider).isBusy('o1'), isFalse);
    });

    test('another account does not see the previous answers', () async {
      final api = FakeWorkApi({'POST /orders/o1/accept': (_, _) => const <String, dynamic>{}});
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: workOverrides(api, session: _Switchable.new),
      );
      addTearDown(c.dispose);
      c.listen(answerProvider, (_, _) {});
      await c.read(answerProvider.notifier).accept('o1');
      expect(c.read(answerProvider).outcomes, isNotEmpty);

      (c.read(sessionProvider.notifier) as _Switchable).switchTo('u-other');
      expect(c.read(answerProvider).outcomes, isEmpty);
    });
  });

  // 2026-11-21 (MOBILE §8): call-markaz buyurtmani boshqa advokatga o'tkazsa —
  // `marketplace.assignment_revoked`; belgi hamma joy uchun bitta.
  group('revoked orders (assignment_revoked)', () {
    test('revoke / isRevoked / clearRevoke; a repeat keeps the first mark; nothing is sent', () async {
      final api = FakeWorkApi(const {});
      final c = workContainer(api);
      c.listen(answerProvider, (_, _) {});
      final n = c.read(answerProvider.notifier);
      final at = DateTime.utc(2026, 11, 21, 10);
      expect(n.isRevoked('o1'), isFalse);

      n.revoke('o1', at: at);
      expect(c.read(answerProvider).revoked, {'o1': at});
      expect(n.isRevoked('o1'), isTrue);
      expect(c.read(answerProvider).isRevoked('o1', deadline: DateTime.utc(2026, 11, 21, 11)), isTrue);

      n.revoke('o1', at: at.add(const Duration(hours: 1)));
      expect(c.read(answerProvider).revoked['o1'], at, reason: 'takror belgini o\'zgartirmaydi');

      n.revoke('  ');
      expect(c.read(answerProvider).revoked, hasLength(1));

      n.clearRevoke('o1');
      expect(n.isRevoked('o1'), isFalse);
      expect(c.read(answerProvider).revoked, isEmpty);
      await pumpEventQueue();
      expect(api.calls, isEmpty, reason: 'belgi — faqat ilovada, so\'rov yo\'q');
    });

    test('bound to the deadline: a new assignment (another deadline) is not hidden by an old mark', () {
      final c = workContainer(FakeWorkApi(const {}));
      c.listen(answerProvider, (_, _) {});
      final first = DateTime.utc(2026, 11, 21, 10, 30);
      c.read(answerProvider.notifier).revoke('o1', deadline: first);
      final s = c.read(answerProvider);
      expect(s.isRevoked('o1', deadline: first), isTrue);
      expect(s.isRevoked('o1', deadline: first.add(const Duration(seconds: 20))), isTrue, reason: 'o\'sha biriktirish');
      expect(s.isRevoked('o1', deadline: first.add(const Duration(minutes: 40))), isFalse, reason: 'yangi muddat');
      expect(s.isRevoked('o1'), isTrue, reason: 'muddat noma\'lum — belgi qo\'llanadi');
      expect(s.isRevoked('o2'), isFalse);
    });

    test('another account does not inherit the marks', () {
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: workOverrides(FakeWorkApi(const {}), session: _Switchable.new),
      );
      addTearDown(c.dispose);
      c.listen(answerProvider, (_, _) {});
      c.read(answerProvider.notifier).revoke('o1');
      (c.read(sessionProvider.notifier) as _Switchable).switchTo('u-other');
      expect(c.read(answerProvider).revoked, isEmpty);
    });
  });

  group('the old answer surfaces use it and keep their results', () {
    Map<String, dynamic> row(String id) => {'id': id, 'status': 'sent_to_seller', 'source': 'marketplace'};

    test('offersProvider: outcomes match, 403 reason kept, shared with the other surfaces', () async {
      final api = FakeWorkApi({
        'GET /orders': (_, _) => {
          'orders': [row('a'), row('b'), row('c')],
        },
        'POST /orders/a/accept': (_, _) => const <String, dynamic>{},
        'POST /orders/b/accept': (_, _) => throw ApiError(409),
        'POST /orders/c/accept': (_, _) => throw ApiError.fromResponse(403, {'detail': "Ruxsat yo'q"}),
      });
      final c = workContainer(api);
      c.listen(offersProvider, (_, _) {});
      await c.read(offersProvider.future);
      final offers = c.read(offersProvider.notifier);

      expect(await offers.accept('a'), OfferOutcome.accepted);
      expect(await offers.accept('b'), OfferOutcome.taken);
      expect(await offers.accept('c'), isNull);
      final s = c.read(offersProvider).value!;
      expect(s.outcomes, {'a': OfferOutcome.accepted, 'b': OfferOutcome.taken});
      expect(s.forbidden['c']!.serverText, "Ruxsat yo'q");
      expect(s.visible.map((o) => o.id), ['a', 'c']);
      // Bosh sahifadagi karta ham shu natijani ko'radi.
      expect(c.read(answerProvider).outcomes, {
        'a': AnswerOutcome.accepted,
        'b': AnswerOutcome.taken,
        'c': AnswerOutcome.forbidden,
      });
    });

    test('order page: success re-reads the order; expired / 409 / 403 still reach the old card as errors', () async {
      const awaiting = {
        'id': 'mo-1',
        'status': 'assigned',
        'details': {'assignment_status': 'waiting_seller_response'},
      };
      var accepts = 0;
      final api = FakeWorkApi({
        'GET /marketplace/me/orders/mo-1': (_, _) => awaiting,
        'POST /orders/mo-1/accept': (_, _) {
          accepts++;
          if (accepts == 1) return const <String, dynamic>{};
          if (accepts == 2) throw ApiError(400, code: 'assignment_response_deadline_expired');
          throw ApiError(409);
        },
      });
      final c = workContainer(api);
      c.listen(sellerOrderProvider('mo-1'), (_, _) {});
      await c.read(sellerOrderProvider('mo-1').future);
      final order = c.read(sellerOrderProvider('mo-1').notifier);

      await order.accept();
      expect(api.count('GET /marketplace/me/orders/mo-1'), 2, reason: 're-read after a successful answer');

      await expectLater(
        order.accept(),
        throwsA(isA<ApiError>().having((e) => e.errorCode, 'code', 'assignment_response_deadline_expired')),
      );
      await expectLater(order.accept(), throwsA(isA<ApiError>().having((e) => e.isConflict, 'conflict', isTrue)));
      expect(api.count('GET /marketplace/me/orders/mo-1'), 2, reason: 'the old card refreshes these itself');
      expect(c.read(answerProvider).outcomeOf('mo-1'), AnswerOutcome.taken);
    });
  });
}

/// Tasdiqlangan advokat; [switchTo] — boshqa hisob kirdi.
class _Switchable extends FakeWorkSession {
  void switchTo(String id) =>
      state = state.copyWith(user: AppUser.fromJson({'id': id, 'role': 'yurist', 'name': 'Yurist'}));
}
