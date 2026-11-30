import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/utils/person_name.dart';
import 'package:tezkor_himoya_app/features/home/data/models/home_order.dart';
import 'package:tezkor_himoya_app/features/home/data/models/home_text.dart';

/// `GET /marketplace/me/orders?role_view=client` elementi (web e2e fixture).
Map<String, dynamic> order([Map<String, dynamic> extra = const {}]) => {
  'id': 'o-1',
  'work_id': 'MP-TEST1',
  'status': 'PAID',
  'payment_status': 'paid',
  'service_id': 'svc-1',
  'service_title': '_Test xizmat.',
  'created_at': '2026-10-20T10:00:00Z',
  'lawyer_name': 'Test Advokat',
  'lawyer': {'id': 'u-adv', 'name': 'Test Advokat'},
  'secure_chat_room_id': 'room-1',
  'chat_url': '/secure-chats/room-1',
  'can_start_chat': true,
  'contact_unlocked': true,
  'details': {'client_status_message': 'Mutaxassis ishlamoqda'},
  ...extra,
};

void main() {
  group('HomeOrder.fromJson', () {
    test('reads the card fields', () {
      final o = HomeOrder.fromJson(order());
      expect(o.id, 'o-1');
      expect(o.workId, 'MP-TEST1');
      expect(o.status, 'paid');
      expect(o.serviceTitle, 'Test xizmat');
      expect(o.title, 'Test xizmat');
      expect(o.createdAt, DateTime.utc(2026, 10, 20, 10));
      expect(o.lawyerName, 'Test Advokat');
      expect(o.clientMessage, 'Mutaxassis ishlamoqda');
      expect(o.roomId, 'room-1');
      expect(o.canStartChat, isTrue);
      expect(o.isActive, isTrue);
    });

    test('fallbacks: order_id, details title, package title, room from chat_url', () {
      final o = HomeOrder.fromJson({
        'order_id': 'o-2',
        'status': 'pending_payment',
        'details': {
          'package_snapshot': {'title': 'Oila paketi'},
        },
        'chat_url': 'https://lexgo.api/secure-chats/room-9?x=1',
        'can_start_chat': true,
        'lawyer': {'name': ' Ali '},
      });
      expect(o.id, 'o-2');
      expect(o.title, 'Oila paketi');
      expect(o.roomId, 'room-9');
      expect(o.canStartChat, isTrue);
      expect(o.lawyerName, 'Ali');
      expect(HomeOrder.fromJson({'id': 'o', 'work_id': 'W-1'}).title, 'W-1');
    });

    test('chat gates and hidden seller while a replacement is pending', () {
      expect(HomeOrder.fromJson(order({'contact_unlocked': false})).canStartChat, isFalse);
      expect(HomeOrder.fromJson(order({'chat_url': ' '})).canStartChat, isFalse);
      expect(HomeOrder.fromJson(order({'secure_chat_room_id': null, 'chat_url': null})).canStartChat, isFalse);
      final hidden = HomeOrder.fromJson(
        order({
          'details': {'waiting_replacement_acceptance': true},
        }),
      );
      expect(hidden.lawyerName, '');
    });

    test('GM A1: the flag alone does not hide a chosen specialist; a real handover row does', () {
      final chosen = HomeOrder.fromJson(
        order({'status': 'sent_to_seller', 'waiting_replacement_acceptance': true, 'reassignment_history': []}),
      );
      expect(chosen.lawyerName, 'Test Advokat');
      final handedOver = HomeOrder.fromJson(
        order({
          'status': 'sent_to_seller',
          'waiting_replacement_acceptance': true,
          'reassignment_history': [
            {
              'id': 'ra-1',
              'previous_seller': {'id': 'u-old', 'name': 'Avvalgi'},
            },
          ],
        }),
      );
      expect(handedOver.lawyerName, '');
    });

    test('list: array or {items}, final statuses are not active', () {
      final list = HomeOrder.listFromJson({
        'items': [
          order(),
          order({'id': 'o-c', 'status': 'completed'}),
          order({'id': 'o-r', 'status': 'refunded'}),
          {'status': 'new'},
        ],
      });
      expect(list.map((o) => o.id), ['o-1', 'o-c', 'o-r']);
      expect(list.where((o) => o.isActive).map((o) => o.id), ['o-1']);
      expect(HomeOrder.listFromJson([order()]).length, 1);
    });
  });

  // Bosh sahifa kartasi Buyurtmalar bilan bitta jadvaldan (`core/utils/case_step.dart`) foydalanadi.
  test('4-step bar: one table with Orders; an order waiting for the specialist is "Accept"', () {
    int step(Map<String, dynamic> extra) => HomeOrder.fromJson({'id': 'o', ...extra}).step;
    expect(step({'status': 'new'}), 1);
    expect(step({'status': 'seller_selection'}), 1);
    expect(step({'status': 'waiting_payment'}), 2);
    expect(step({'status': 'IN_PROGRESS'}), 3);
    expect(step({'status': 'client_confirmation'}), 4);
    expect(step({'status': 'something_else'}), 1);
    expect(step({'status': 'sent_to_seller', 'payment_status': 'paid'}), 3);
    expect(step({'status': 'pending_payment', 'payment_status': 'pending'}), 2);
    expect(
      step({
        'status': 'paid',
        'payment': {'status': 'paid'},
        'details': {'assignment_status': 'waiting_seller_acceptance'},
      }),
      2,
    );
    final awaiting = HomeOrder.fromJson({
      'id': 'o',
      'status': 'accepted',
      'payment': {'status': 'awaiting_seller_acceptance', 'stage': 'advance'},
    });
    expect(awaiting.awaitingSeller, isTrue);
    expect(awaiting.step, 2);
  });

  test('orders still being arranged on the website are not shown; the specialist\'s answer and work are', () {
    bool shown(Map<String, dynamic> extra) => HomeOrder.fromJson({'id': 'o', ...extra}).shown;
    expect(shown({'status': 'pending_payment', 'payment_status': 'pending'}), isFalse);
    expect(shown({'status': 'waiting_payment'}), isFalse);
    expect(shown({'status': 'accepted', 'payment_status': 'pending'}), isFalse);
    expect(shown({'status': 'paid', 'payment_status': 'paid'}), isTrue);
    expect(shown({'status': 'in_progress'}), isTrue);
    expect(shown({'status': 'new'}), isTrue);
    expect(
      shown({
        'status': 'accepted',
        'payment': {'status': 'awaiting_seller_acceptance', 'stage': 'advance'},
      }),
      isTrue,
    );
  });

  test('text helpers', () {
    expect(cleanDocTitle('  _Ariza namunasi.docx '), 'Ariza namunasi');
    expect(initials('Ali Valiyev'), 'AV');
    expect(firstName('  Ali Valiyev '), 'Ali');
    expect(firstName(''), '');
    expect(humanizeSlug('service_on_hold'), 'On hold');
  });
}
