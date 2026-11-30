import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/utils/case_step.dart';
import 'package:tezkor_himoya_app/core/utils/person_name.dart';

/// Bosh sahifadagi "Jarayondagi ishlar" kartasi va Buyurtmalar uchun bitta
/// qadam jadvali: So'rov · Qabul · Jarayonda · Natija.
void main() {
  group('caseStageOf (law/lib/orderStatus.ts STAGE_OF)', () {
    test('statuses and aliases; unknown is null', () {
      expect(caseStageOf('new'), CaseStage.request);
      expect(caseStageOf(' Seller_Selection '), CaseStage.matching);
      expect(caseStageOf('sent_to_seller'), CaseStage.matching);
      expect(caseStageOf('waiting_payment'), CaseStage.accept);
      expect(caseStageOf('cancellation_review'), CaseStage.work);
      expect(caseStageOf('delivered'), CaseStage.done);
      expect(caseStageOf('declined'), CaseStage.closed);
      expect(caseStageOf('resolution_required'), isNull);
    });
  });

  group('caseStepOf', () {
    test('the table: request 1, accept 2, work 3, result 4, closed 0', () {
      expect(caseStepOf(status: 'new'), 1);
      expect(caseStepOf(status: 'seller_selection'), 1);
      expect(caseStepOf(status: 'waiting_payment'), 2);
      expect(caseStepOf(status: 'in_progress'), 3);
      expect(caseStepOf(status: 'client_confirmation'), 4);
      expect(caseStepOf(status: 'completed', settlement: 'paid'), 4);
      expect(caseStepOf(status: 'done'), 4);
      for (final s in ['cancelled', 'canceled', 'declined', 'rejected', 'lost', 'refunded', 'refund_pending']) {
        expect(
          caseStepOf(status: s, settlement: 'paid'),
          0,
          reason: s,
        );
      }
      expect(caseStepOf(status: 'something_new'), 1);
    });

    test('waiting for the specialist is «Accept» (2); a settled order is «In progress» (3)', () {
      final settledWaiting = caseStepOf(
        status: 'sent_to_seller',
        settlement: 'paid',
        awaitingSeller: caseAwaitingSeller(
          status: 'sent_to_seller',
          settlement: 'paid',
          assignmentStatus: 'waiting_seller_acceptance',
        ),
      );
      expect(settledWaiting, 2);
      expect(caseStepOf(status: 'sent_to_seller', awaitingSeller: true), 2);
      // Rasmiylashtirilgan, mutaxassis hali tanlanmoqda — 3.
      expect(caseStepOf(status: 'seller_selection', settlement: 'PAID'), 3);
      expect(caseStepOf(status: 'resolution_required', settlement: 'paid'), 3);
    });

    test('not settled yet — step 2', () {
      expect(caseStepOf(status: 'accepted', settlement: 'pending'), 2);
      expect(caseStepOf(status: 'pending'), 2);
    });
  });

  group('caseAwaitingSeller, casePending, caseSettled', () {
    test('the assignment wins; once settled only the assignment counts', () {
      expect(caseAwaitingSeller(status: 'assigned'), isTrue);
      expect(caseAwaitingSeller(status: 'assigned', settlement: 'paid'), isFalse);
      expect(
        caseAwaitingSeller(status: 'paid', settlement: 'paid', assignmentStatus: 'waiting_seller_response'),
        isTrue,
      );
      expect(caseAwaitingSeller(status: 'accepted', advanceStatus: 'awaiting_seller_acceptance'), isTrue);
      expect(caseAwaitingSeller(status: 'in_progress', settlement: 'paid'), isFalse);
    });

    test('pending: not settled accepted/pending, or waiting for the specialist', () {
      expect(casePending(status: 'payment_pending'), isTrue);
      expect(casePending(status: 'accepted', settlement: 'pending'), isTrue);
      expect(casePending(status: 'accepted', settlement: 'paid'), isFalse);
      expect(casePending(status: 'paid', settlement: 'paid', awaitingSeller: true), isTrue);
      expect(casePending(status: 'in_progress', settlement: 'paid'), isFalse);
    });

    test('caseSettled reads the backend flag only', () {
      expect(caseSettled(' Paid '), isTrue);
      expect(caseSettled('pending'), isFalse);
      expect(caseSettled(''), isFalse);
    });
  });

  test('personName and initials (moved to core)', () {
    expect(personName('Ali Valiyev 3fa9c2e1'), 'Ali Valiyev');
    expect(personName(null), '');
    expect(initials('dilnoza  rahimova'), 'DR');
    expect(initials(''), '');
  });
}
