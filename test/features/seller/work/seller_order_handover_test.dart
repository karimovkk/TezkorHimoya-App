// Advokat buyurtmasida "boshqa mutaxassisdan o'tkazildi" (GM A1, 2026-11-23):
// mijoz tomoni bilan BITTA qoida — yadrodagi `OrderHandover`. Yolg'iz
// `waiting_replacement_acceptance` almashtirish emas (2026-10-27 dan har
// biriktirish "to'langan, qabul kutilmoqda" ko'rinishida keladi); faqat
// `reassignment_history` dagi haqiqiy yozuv (avvalgi mutaxassis ma'lum,
// yangisi boshqa odam yoki hali yashirin) hisoblanadi.
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';

Map<String, dynamic> _awaiting({Object? history, bool flag = true, bool inDetails = true}) => {
  'id': 'o1',
  'status': 'assigned',
  'payment_status': 'paid',
  if (flag) 'waiting_replacement_acceptance': true,
  'details': {
    'assignment_status': 'waiting_seller_response',
    if (inDetails && history != null) 'reassignment_history': history,
  },
  if (!inDetails && history != null) 'reassignment_history': history,
};

void main() {
  test('the flag alone (first assignment, empty or missing history) is not a handover', () {
    for (final history in [null, <Object>[]]) {
      final o = SellerOrder.fromJson(_awaiting(history: history));
      expect(o.waitingReplacement, isTrue, reason: 'the raw flag is still read ($history)');
      expect(o.reassigned, isFalse, reason: '$history');
    }
  });

  test('a first-assignment row (no previous seller, the new one known) is not a handover', () {
    final o = SellerOrder.fromJson(
      _awaiting(
        history: [
          {
            'status': 'waiting_seller_response',
            'new_seller': {'id': 'me', 'name': 'Men'},
          },
        ],
      ),
    );
    expect(o.reassignmentCount, 1);
    expect(o.reassigned, isFalse);
  });

  test('a resend to the same seller is not a handover', () {
    final o = SellerOrder.fromJson(
      _awaiting(
        history: [
          {
            'previous_seller': {'id': 'me', 'name': 'Men'},
            'new_seller': {'id': 'me', 'name': 'Men'},
          },
        ],
      ),
    );
    expect(o.reassigned, isFalse);
  });

  test('a real handover counts — in details or at the top, with or without the flag', () {
    final row = {
      'status': 'waiting_seller_response',
      'previous_seller': {'id': 'u-old', 'name': 'Avvalgi Advokat'},
      'new_seller': {'id': 'me', 'name': 'Men'},
    };
    expect(SellerOrder.fromJson(_awaiting(history: [row])).reassigned, isTrue);
    expect(SellerOrder.fromJson(_awaiting(history: [row], inDetails: false)).reassigned, isTrue);
    expect(SellerOrder.fromJson(_awaiting(history: [row], flag: false)).reassigned, isTrue);
    // Yangi mutaxassis hali yashirin — baribir almashtirish.
    final hidden = {'previous_seller_user_id': 'u-old', 'new_seller': null};
    expect(SellerOrder.fromJson(_awaiting(history: [hidden])).reassigned, isTrue);
  });
}
