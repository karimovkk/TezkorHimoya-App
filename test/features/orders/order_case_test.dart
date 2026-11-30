import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_case.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_status.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_facts_card.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_labels.dart';

import '../../../test_preview/fakes/orders_fakes.dart';

final l = lookupAppLocalizations(const Locale('uz'));

/// Ko'rinish modeli: holat turi, qadam (bosh sahifa bilan bitta jadval),
/// muddat halqasi va "navbat mijozda" — faqat backend maydonlaridan.
void main() {
  final now = DateTime.now().toUtc();
  final rows = {for (final r in previewOrderRows(now)) r['id'] as String: MarketOrder.fromJson(r, now: now)};
  OrderCase of(String id) => OrderCase.of(rows[id]!);

  test('every preview state maps to one kind and one step', () {
    final expected = {
      ordersPreviewRequestOrderId: (OrderCaseKind.request, 1),
      ordersPreviewAwaitingOrderId: (OrderCaseKind.awaiting, 2),
      ordersPreviewResolutionOrderId: (OrderCaseKind.choose, 3),
      ordersPreviewOrderId: (OrderCaseKind.working, 3),
      ordersPreviewDoneOrderId: (OrderCaseKind.done, 4),
      ordersPreviewRatedOrderId: (OrderCaseKind.rated, 4),
      ordersPreviewCancelledOrderId: (OrderCaseKind.cancelled, 0),
    };
    for (final MapEntry(key: id, value: (kind, step)) in expected.entries) {
      final c = of(id);
      expect((c.kind, c.step), (kind, step), reason: id);
      expect(OrderCase.shown(c.order), isTrue, reason: id);
    }
  });

  test('an order still being settled on the website is not shown in the app', () {
    expect(OrderCase.shown(rows[ordersPreviewPaymentOrderId]!), isFalse);
    for (final status in ['pending_payment', 'payment_pending', 'waiting_payment', 'full_payment_required']) {
      final o = MarketOrder.fromJson({'id': 'o', 'status': status, 'payment_status': 'pending'});
      expect(OrderCase.shown(o), isFalse, reason: status);
    }
    // `accepted` va `pending` — rasmiylashtirilmaguncha ko'rsatilmaydi, keyin — ko'rinadi.
    expect(OrderCase.shown(MarketOrder.fromJson({'id': 'o', 'status': 'accepted'})), isFalse);
    expect(OrderCase.shown(MarketOrder.fromJson({'id': 'o', 'status': 'accepted', 'payment_status': 'paid'})), isTrue);
    // Mutaxassis javobi kutilayotgan buyurtma — ko'rinadi.
    final asked = MarketOrder.fromJson({
      'id': 'o',
      'status': 'pending_payment',
      'details': {'assignment_status': 'waiting_seller_response'},
    });
    expect(OrderCase.shown(asked), isTrue);
  });

  test('the order waiting for the specialist sits on «Qabul» with a shrinking ring', () {
    final awaiting = of(ordersPreviewAwaitingOrderId);
    expect(awaiting.step, 2);
    expect(orderStepLabels(l)[awaiting.step - 1], l.ordersStepAccept);
    // Muddat backenddan (`acceptance_deadline_at`), oyna — `seller_response_minutes` (30).
    expect(awaiting.window, const Duration(minutes: 30));
    final ring = awaiting.ringAt(now)!;
    expect(ring, inExclusiveRange(0.75, 0.85), reason: '24:12 of 30:00 left');
    expect(awaiting.ringAt(now.add(const Duration(hours: 1))), 0);
    expect(of(ordersPreviewOrderId).ringAt(now), isNull, reason: 'no deadline — the usual glow, no ring');
  });

  test('"your turn": choose, rate inside the window — not waiting for others', () {
    final turn = {for (final id in rows.keys) id: of(id).needsYouAt(now)};
    expect(turn[ordersPreviewResolutionOrderId], isTrue);
    expect(turn[ordersPreviewDoneOrderId], isTrue, reason: 'the 15-minute rating window is open');
    for (final id in [
      ordersPreviewRequestOrderId,
      ordersPreviewAwaitingOrderId,
      ordersPreviewOrderId,
      ordersPreviewRatedOrderId,
      ordersPreviewCancelledOrderId,
    ]) {
      expect(turn[id], isFalse, reason: id);
    }
    // Baholash oynasi yopilgach — navbat yo'q.
    expect(of(ordersPreviewDoneOrderId).needsYouAt(now.add(const Duration(hours: 1))), isFalse);
  });

  test('a settled order paused on an extra agreement is work (paused) and stays visible', () {
    // `started_at` yo'q: faza "kutilmoqda" (`waiting_payment`) — aynan "rasmiylashtirilgan va to'xtatilgan
    // ish" tarmog'i tekshiriladi.
    final o = MarketOrder.fromJson({
      'id': 'o',
      'status': 'waiting_payment',
      'payment_status': 'paid',
      'additional_payment_request': {'id': 'ap', 'status': 'pending'},
    });
    expect(marketPhaseOf(o), MarketPhase.pending);
    expect(o.paused, isTrue);
    expect(OrderCase.shown(o), isTrue);
    final c = OrderCase.of(o);
    expect(c.kind, OrderCaseKind.working);
    expect(c.step, 3);
    expect(c.needsYouAt(now), isFalse);
    expect(orderStateLine(l, c, now).title, l.ordersPaused);
  });

  test('late work statuses are named by the backend status and match the step', () {
    final expected = {
      'result_ready': (l.ordersStatusResultReady, 3),
      'quality_check': (l.ordersStatusQualityCheck, 3),
      'delivered': (l.ordersStatusDelivered, 4),
      'client_confirmation': (l.ordersStatusClientConfirmation, 4),
    };
    for (final MapEntry(key: status, value: (title, step)) in expected.entries) {
      final c = OrderCase.of(
        MarketOrder.fromJson({
          'id': 'o',
          'status': status,
          'payment_status': 'paid',
          'started_at': '2026-11-10T10:00:00Z',
          'expected_completed_at': now.add(const Duration(days: 1)).toIso8601String(),
        }),
      );
      expect(c.kind, OrderCaseKind.working, reason: status);
      expect(c.step, step, reason: status);
      final line = orderStateLine(l, c, now);
      expect(line.title, title, reason: status);
      expect(line.title, isNot(l.ordersStageTextWork), reason: '$status is not "the specialist is working"');
      expect(line.tone, StateBarTone.info, reason: status);
      // Topshirilgan natijada topshirishgacha qolgan vaqt ko'rsatilmaydi.
      if (step == 4) expect(orderStateTime(l, c, now), '', reason: status);
    }
  });

  test('the previous specialist is not shown while a new one is searched', () {
    expect(of(ordersPreviewResolutionOrderId).seller, '');
    expect(of(ordersPreviewOrderId).seller, 'Dilnoza Rahimova');
  });

  test('state lines: one glyph + text per kind; red only for an overdue job, grey for closed', () {
    final overdue = OrderCase.of(
      MarketOrder.fromJson({
        'id': 'o',
        'status': 'in_progress',
        'payment_status': 'paid',
        'started_at': '2026-11-01T10:00:00Z',
        'expected_completed_at': now.subtract(const Duration(hours: 2)).toIso8601String(),
      }),
    );
    expect(orderStateLine(l, overdue, now).tone, StateBarTone.danger);
    expect(orderStateLine(l, overdue, now).title, l.ordersOverdue);
    expect(orderStateLine(l, of(ordersPreviewCancelledOrderId), now).tone, StateBarTone.neutral);
    for (final id in rows.keys.where((id) => id != ordersPreviewCancelledOrderId)) {
      expect(orderStateLine(l, of(id), now).tone, StateBarTone.info, reason: id);
    }
    expect(orderStateTime(l, of(ordersPreviewAwaitingOrderId), now), matches(RegExp(r'^2[34]:\d\d$')));
    expect(orderStateTime(l, of(ordersPreviewOrderId), now), l.ordersDueDays(2));
  });

  test('clock and due texts', () {
    expect(orderClock(const Duration(minutes: 24, seconds: 12)), '24:12');
    expect(orderClock(const Duration(hours: 1, minutes: 2, seconds: 3)), '1:02:03');
    expect(orderDueLeft(l, const Duration(days: 2, hours: 3)), l.ordersDueDays(2));
    expect(orderDueLeft(l, const Duration(hours: 5)), l.ordersDueHours(5));
    expect(orderDueLeft(l, const Duration(seconds: 20)), l.ordersDueMinutes(1));
  });

  test('owner decision 9: a closed service hides the phone row today; the prepared switch shows the closed text', () {
    final l = lookupAppLocalizations(const Locale('uz'));
    MarketOrder withReason(String reason) => MarketOrder.fromJson({
      'id': 'o-9',
      'status': 'completed',
      'payment_status': 'paid',
      'lawyer': {'id': 'u-9', 'name': 'Aziz Karimov', 'phone_visible': false, 'phone_hidden_reason': reason},
    });
    final closed = withReason('service_closed');
    expect(OrderFactsCard.showServiceClosed, isFalse, reason: 'today: hidden (owner decision pending)');
    expect(OrderFactsCard.phoneValue(l, closed), '');
    expect(OrderFactsCard.phoneValue(l, closed, closedRow: true), l.ordersPhoneServiceClosed);
    expect(OrderFactsCard.phoneValue(l, withReason('payment_pending')), l.ordersPhoneHidden, reason: 'unchanged');
  });
}
