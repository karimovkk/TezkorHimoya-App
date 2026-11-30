import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/order_realtime_event.dart';
import 'package:tezkor_himoya_app/features/orders/data/order_paths.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_status.dart';

MarketOrder _o(Map<String, dynamic> j) => MarketOrder.fromJson({'id': 'o', ...j});

void main() {
  group('clientStageOf (lib/orderStatus.ts STAGE_OF)', () {
    test('19 base statuses and marketplace aliases', () {
      expect(clientStageOf('new'), OrderStage.request);
      expect(clientStageOf('waiting_docs'), OrderStage.request);
      expect(clientStageOf('seller_selection'), OrderStage.matching);
      expect(clientStageOf('pending'), OrderStage.matching);
      expect(clientStageOf('waiting_payment'), OrderStage.accept);
      expect(clientStageOf('full_payment_required'), OrderStage.accept);
      expect(clientStageOf('cancellation_review'), OrderStage.work);
      expect(clientStageOf('quality_check'), OrderStage.work);
      expect(clientStageOf('client_confirmation'), OrderStage.done);
      expect(clientStageOf('canceled'), OrderStage.closed);
      expect(clientStageOf('Declined'), OrderStage.closed);
      expect(clientStageOf('resolution_required'), isNull);
      expect(clientStageOf('awaiting_seller'), isNull);
    });

    // Bosh sahifa kartasi bilan bitta jadval (`core/utils/case_step.dart`, 2026-11-20).
    test('4-step track: one table with the home card', () {
      int step(Map<String, dynamic> j) => orderStepOf(_o(j));
      expect(step({'status': 'new'}), 1);
      expect(step({'status': 'seller_selection'}), 1);
      expect(step({'status': 'pending_payment', 'payment_status': 'pending'}), 2);
      expect(step({'status': 'in_progress', 'payment_status': 'paid'}), 3);
      expect(step({'status': 'client_confirmation'}), 4);
      expect(step({'status': 'done'}), 4);
      expect(step({'status': 'refunded'}), 0);
      expect(step({'status': 'declined'}), 0);
      // Noma'lum holat: rasmiylashtirilgan — ishda; mutaxassis javobi kutilayotgan — «Qabul» qadamida.
      expect(step({'status': 'resolution_required', 'payment_status': 'paid'}), 3);
      expect(step({'status': 'awaiting_seller'}), 2);
    });

    // Mutaxassis javobi kutilayotgan buyurtma — doim «Qabul» (2), rasmiylashtirilgan bo'lsa ham.
    test('an order waiting for the specialist sits on the acceptance step', () {
      final settled = _o({
        'status': 'sent_to_seller',
        'payment_status': 'paid',
        'details': {'assignment_status': 'waiting_seller_acceptance'},
      });
      expect(awaitingSeller(settled), isTrue);
      expect(orderStepOf(settled), 2);
      expect(orderStepOf(_o({'status': 'pending', 'payment_status': 'paid'})), 3);
      expect(orderStepOf(_o({'status': 'accepted', 'payment_status': 'pending'})), 2);
    });
  });

  group('phase and stage', () {
    test('awaiting seller', () {
      expect(awaitingSeller(_o({'status': 'assigned'})), isTrue);
      expect(awaitingSeller(_o({'status': 'assigned', 'payment_status': 'paid'})), isFalse);
      expect(
        awaitingSeller(
          _o({'status': 'paid', 'payment_status': 'paid', 'assignment_status': 'waiting_seller_acceptance'}),
        ),
        isTrue,
      );
      expect(
        awaitingSeller(
          _o({
            'status': 'accepted',
            'payment': {'status': 'awaiting_seller_acceptance', 'stage': 'advance'},
          }),
        ),
        isTrue,
      );
    });

    test('marketPhaseOf', () {
      expect(marketPhaseOf(_o({'status': 'pending_payment'})), MarketPhase.pending);
      expect(marketPhaseOf(_o({'status': 'accepted', 'payment_status': 'pending'})), MarketPhase.pending);
      expect(marketPhaseOf(_o({'status': 'accepted', 'payment_status': 'paid'})), MarketPhase.ready);
      expect(
        marketPhaseOf(_o({'status': 'paid', 'payment_status': 'paid', 'started_at': '2026-11-10T10:00:00Z'})),
        MarketPhase.inProgress,
      );
      expect(marketPhaseOf(_o({'status': 'cancellation_review'})), MarketPhase.review);
      expect(marketPhaseOf(_o({'status': 'completed'})), MarketPhase.completed);
      expect(marketPhaseOf(_o({'status': 'completed', 'rating': 5})), MarketPhase.rated);
      expect(marketPhaseOf(_o({'status': 'refund_pending'})), MarketPhase.cancelled);
    });

    test('marketStageOf and client cancel rule', () {
      expect(marketStageOf(_o({'status': 'rejected'})), MarketStage.cancelled);
      expect(marketStageOf(_o({'status': 'closed'})), MarketStage.completed);
      expect(marketStageOf(_o({'status': 'payment_pending'})), MarketStage.pending);
      expect(marketStageOf(_o({'status': 'in_progress', 'payment_status': 'paid'})), MarketStage.active);

      final pending = _o({'status': 'pending_payment', 'cancel_url': '/marketplace/me/orders/o/cancel'});
      expect(clientCanCancel(pending, marketPhaseOf(pending)), isTrue);
      final started = _o({'status': 'in_progress', 'payment_status': 'paid', 'cancel_url': '/x'});
      expect(clientCanCancel(started, marketPhaseOf(started)), isFalse);
      final explicit = _o({'status': 'in_progress', 'payment_status': 'paid', 'cancel_url': '/x', 'can_cancel': true});
      expect(clientCanCancel(explicit, marketPhaseOf(explicit)), isTrue);
      final review = _o({'status': 'cancellation_review', 'cancel_url': '/x', 'can_cancel': true});
      expect(clientCanCancel(review, marketPhaseOf(review)), isFalse);
    });
  });

  group('order paths', () {
    test('orderActionPath keeps only safe marketplace paths', () {
      const fallback = '/marketplace/me/orders/o/cancel';
      expect(
        orderActionPath(
          'https://lexgo.api.cognilabs.org/marketplace/me/orders/o/cancel?x=1',
          fallback,
          allow: OrderActionTail.cancel,
        ),
        '/marketplace/me/orders/o/cancel',
      );
      expect(
        orderActionPath(
          '/api/backend/marketplace/orders/o/cancellation-review',
          '/f',
          allow: OrderActionTail.cancellationReview,
        ),
        '/marketplace/orders/o/cancellation-review',
      );
      expect(orderActionPath('/admin/orders/o/cancel', fallback), fallback);
      expect(orderActionPath('/marketplace/me/orders/../admin/cancel', fallback), fallback);
      expect(orderActionPath('/marketplace/me/orders/o%2e%2e/cancel', fallback), fallback);
      expect(orderActionPath('/marketplace/me/orders/o/rating', fallback, allow: OrderActionTail.cancel), fallback);
      expect(orderActionPath(null, fallback), fallback);
    });

    test('orderDownloadPath never leaves the backend', () {
      expect(orderDownloadPath('/secure-chats/r/files/f?download=1'), '/secure-chats/r/files/f?download=1');
      expect(orderDownloadPath('https://lexgo.api.cognilabs.org/secure-chats/r/files/f'), '/secure-chats/r/files/f');
      expect(orderDownloadPath('https://evil.example.com/files/f'), isNull);
      expect(orderDownloadPath('http://lexgo.api.cognilabs.org/files/f'), isNull);
      expect(orderDownloadPath('//evil.example.com/x'), isNull);
      expect(orderDownloadPath('/files/../admin'), isNull);
      expect(orderDownloadPath(''), isNull);
    });
  });

  group('OrderRealtimeEvent', () {
    test('marketplace events carry order ids from nested sources', () {
      final e = OrderRealtimeEvent.tryParse({
        'event': 'marketplace.order_started',
        'data': {
          'order': {'id': 'ord-1', 'work_id': 'MP-1'},
        },
      })!;
      expect(e.orderIds, {'ord-1'});
      expect(e.workIds, {'MP-1'});
      expect(e.concerns('ord-1', ''), isTrue);
      expect(e.concerns('ord-2', 'MP-2'), isFalse);
    });

    test('marketplace notifications count; settlement notifications and unrelated events do not', () {
      final n = OrderRealtimeEvent.tryParse({
        'event': 'notification.created',
        'notification': {
          'data': {'event': 'marketplace_order_accepted', 'marketplace_order_id': 'ord-9'},
        },
      })!;
      expect(n.orderIds, {'ord-9'});
      expect(
        OrderRealtimeEvent.tryParse({
          'event': 'notification.created',
          'notification': {
            'data': {'event': 'payment_paid', 'order_id': 'ord-9'},
          },
        }),
        isNull,
      );
      expect(
        OrderRealtimeEvent.tryParse({
          'event': 'notification.created',
          'notification': {
            'data': {'event': 'chat'},
          },
        }),
        isNull,
      );
      expect(OrderRealtimeEvent.tryParse({'event': 'secure_chat.message_created'}), isNull);
      final bare = OrderRealtimeEvent.tryParse({'event': 'marketplace.checklist_updated'})!;
      expect(bare.concerns('any', ''), isTrue);
    });
  });
}
