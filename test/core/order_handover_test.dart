import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/utils/order_handover.dart';

/// GM A1 (2026-11-23): mutaxassisni o'zi tanlagan mijozga "boshqa mutaxassisga
/// topshirildi" chiqmasin — almashtirish faqat tarixdagi haqiqiy yozuvdan.
void main() {
  Map<String, dynamic> row({Object? previous, Object? next, Map<String, dynamic> extra = const {}}) => {
    'id': 'ra-1',
    'status': 'waiting_seller_response',
    'previous_seller': ?previous,
    'new_seller': ?next,
    ...extra,
  };

  group('OrderHandoverRow.handover', () {
    test('a previous seller and a hidden (not yet accepted) new one — a real handover', () {
      final r = OrderHandoverRow.fromJson(row(previous: {'id': 'u-old', 'name': 'Avvalgi'}));
      expect(r.previousId, 'u-old');
      expect(r.previousName, 'Avvalgi');
      expect(r.newId, '');
      expect(r.handover, isTrue);
    });

    test('a previous and a different new seller — a handover; the same seller again — not', () {
      expect(OrderHandoverRow.fromJson(row(previous: {'id': 'a'}, next: {'id': 'b'})).handover, isTrue);
      expect(OrderHandoverRow.fromJson(row(previous: {'id': 'a'}, next: {'id': 'a'})).handover, isFalse);
    });

    test('no previous seller but a known new one — the first assignment, not a handover', () {
      final r = OrderHandoverRow.fromJson(row(next: {'id': 'u-chosen', 'name': 'Bekzod Yusupov'}));
      expect(r.handover, isFalse);
    });

    test('flat id keys and full_name are read (web `reassignmentOf`)', () {
      final r = OrderHandoverRow.fromJson({
        'previous_seller_user_id': 'u-old',
        'new_seller': {'user_id': 'u-new', 'full_name': 'Yangi'},
        'client_visible_reason': ' Sabab ',
        'reassigned_at': '2026-11-21T14:54:00Z',
        'status': 'ACCEPTED',
      });
      expect(r.previousId, 'u-old');
      expect(r.newId, 'u-new');
      expect(r.newName, 'Yangi');
      expect(r.reason, 'Sabab');
      expect(r.status, 'accepted');
      expect(r.reassignedAt, DateTime.utc(2026, 11, 21, 14, 54));
      expect(r.handover, isTrue);
    });

    test('a row naming nobody is still a reassignment record (safe side)', () {
      expect(OrderHandoverRow.fromJson(const {'id': 'r-1'}).handover, isTrue);
    });
  });

  group('OrderHandover.of', () {
    test('the flag with an empty history: the chosen specialist stays visible, no handover', () {
      final h = OrderHandover.of({'waiting_replacement_acceptance': true, 'reassignment_history': <Object>[]});
      expect(h.flag, isTrue);
      expect(h.historyKnown, isTrue);
      expect(h.happened, isFalse);
      expect(h.hideSeller, isFalse);
    });

    test('the flag with a real handover row: the candidate is hidden', () {
      final h = OrderHandover.of({
        'waiting_replacement_acceptance': true,
        'reassignment_history': [
          row(previous: {'id': 'u-old', 'name': 'Avvalgi'}),
        ],
      });
      expect(h.happened, isTrue);
      expect(h.hideSeller, isTrue);
    });

    test('the flag without any history key (a list row may omit it): hidden, but no handover text', () {
      final h = OrderHandover.of({'waiting_replacement_acceptance': true});
      expect(h.historyKnown, isFalse);
      expect(h.happened, isFalse);
      expect(h.hideSeller, isTrue);
    });

    test('a handover row without the flag (the new seller already shown) — handover, seller visible', () {
      final h = OrderHandover.of({
        'reassignment_history': [
          row(previous: {'id': 'u-old'}, next: {'id': 'u-new', 'name': 'Yangi'}),
        ],
      });
      expect(h.happened, isTrue);
      expect(h.hideSeller, isFalse);
    });

    test('details fallback, like the web: `details.waiting_replacement_acceptance` and history', () {
      final h = OrderHandover.of(const {}, {
        'waiting_replacement_acceptance': true,
        'reassignment_history': [
          row(next: {'id': 'u-chosen'}),
        ],
      });
      expect(h.flag, isTrue);
      expect(h.rows, hasLength(1));
      expect(h.happened, isFalse);
      expect(h.hideSeller, isFalse);
    });
  });
}
