import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_case.dart';

// Advokat yo'li (Qabul → Boshlash → Bajarish → Topshirish): holat turi, qadam,
// sanoq muddati (faqat backenddan), halqa va "Faol" navbati.

final _now = DateTime.now().toUtc();
String _at(Duration d) => _now.add(d).toIso8601String();

SellerOrderCase _case(Map<String, dynamic> json) => SellerOrderCase.of(SellerOrder.fromJson({'id': 'o', ...json}));

void main() {
  test('kind and step follow the order phase', () {
    final awaiting = _case({
      'status': 'assigned',
      'details': {
        'assignment_status': 'waiting_seller_response',
        'acceptance_deadline_at': _at(const Duration(minutes: 20)),
      },
    });
    expect((awaiting.kind, awaiting.step), (SellerOrderKind.awaiting, 1));

    final preparing = _case({'status': 'pending_payment', 'payment_status': 'pending'});
    expect((preparing.kind, preparing.step), (SellerOrderKind.preparing, 1));
    expect(preparing.active, isFalse, reason: 'rasmiylashtirilayotgan buyurtma "Faol"da yo\'q');

    final start = _case({
      'status': 'paid',
      'payment_status': 'paid',
      'can_start': true,
      'start_url': '/marketplace/orders/o/start',
    });
    expect((start.kind, start.step), (SellerOrderKind.start, 2));

    final working = _case({
      'status': 'in_progress',
      'payment_status': 'paid',
      'started_at': _at(const Duration(days: -1)),
    });
    expect((working.kind, working.step), (SellerOrderKind.working, 3));

    final paused = _case({
      'status': 'waiting_payment',
      'payment_status': 'paid',
      'started_at': _at(const Duration(days: -1)),
      'additional_payment_request': {'id': 's', 'status': 'pending'},
    });
    expect((paused.kind, paused.step), (SellerOrderKind.paused, 3));

    final review = _case({'status': 'cancellation_review', 'payment_status': 'paid'});
    expect((review.kind, review.step), (SellerOrderKind.review, 3));

    // To'langan, boshlanmagan va qo'shimcha to'lov so'rovi kutilmoqda, lekin server
    // boshlashga ruxsat bergan — "Ishni boshlash" (web `StartWork`, eski `OrderStartCard`).
    final startPaused = _case({
      'status': 'paid',
      'payment_status': 'paid',
      'can_start': true,
      'start_url': '/marketplace/orders/o/start',
      'additional_payment_request': {'id': 's', 'status': 'pending'},
    });
    expect(startPaused.order.workPaused, isTrue);
    expect((startPaused.kind, startPaused.step), (SellerOrderKind.start, 2));
    expect(startPaused.active, isTrue);

    final delivered = _case({'status': 'completed'});
    expect((delivered.kind, delivered.step, delivered.finished), (SellerOrderKind.delivered, 4, true));

    final rated = _case({'status': 'completed', 'rating': 5});
    expect((rated.kind, rated.step), (SellerOrderKind.rated, 4));

    final cancelled = _case({'status': 'cancelled'});
    expect((cancelled.kind, cancelled.step, cancelled.finished), (SellerOrderKind.cancelled, 0, true));

    final resolving = _case({'status': 'resolution_required', 'payment_status': 'paid'});
    expect(resolving.kind, SellerOrderKind.resolving);
  });

  test('deadline only from the backend: answer deadline, delivery deadline (not while paused)', () {
    final answer = _at(const Duration(minutes: 20));
    expect(
      _case({
        'status': 'assigned',
        'details': {'assignment_status': 'waiting_seller_response', 'acceptance_deadline_at': answer},
      }).deadline,
      DateTime.parse(answer),
    );
    final due = _at(const Duration(days: 2));
    expect(_case({'status': 'in_progress', 'expected_completed_at': due}).deadline, DateTime.parse(due));
    expect(_case({'status': 'in_progress', 'expected_completed_at': due, 'deadline_paused': true}).deadline, isNull);
    // Muddatsiz biriktirish — sanoq yo'q (o'zimiz 30 daqiqa qo'ymaymiz).
    expect(
      _case({
        'status': 'assigned',
        'details': {'assignment_status': 'waiting_seller_response'},
      }).deadline,
      isNull,
    );
  });

  test('ring: the share left of a known window; implausible or unknown windows draw no ring', () {
    final c = _case({
      'status': 'in_progress',
      'started_at': _at(const Duration(days: -1)),
      'expected_completed_at': _at(const Duration(days: 1)),
    });
    expect(c.ringAt(_now), closeTo(0.5, 0.001));
    expect(c.ringAt(_now.add(const Duration(days: 2))), 0);
    final answer = _case({
      'status': 'assigned',
      'created_at': _at(const Duration(hours: -5)),
      'details': {
        'assignment_status': 'waiting_seller_response',
        'acceptance_deadline_at': _at(const Duration(minutes: 20)),
      },
    });
    expect(answer.ringAt(_now), isNull);
  });

  // 2026-11-21 (MOBILE §8): javob oynasi backenddan (`seller_response_minutes`):
  // halqa boshi = muddat − oyna, yaratilgan vaqtga qaralmaydi.
  test('ring: the answer window is seller_response_minutes (start = deadline − window)', () {
    final known = _case({
      'status': 'assigned',
      'created_at': _at(const Duration(hours: -5)),
      'details': {
        'assignment_status': 'waiting_seller_response',
        'acceptance_deadline_at': _at(const Duration(minutes: 15)),
        'seller_response_minutes': 60,
      },
    });
    expect(known.order.responseMinutes, 60);
    expect(known.ringAt(_now), closeTo(0.25, 0.001), reason: '15 of 60 minutes left');
    expect(known.ringAt(_now.add(const Duration(minutes: 20))), 0);
    // Oyna tepada keladi (kabinet shakli); yaratilgan vaqt yo'q bo'lsa ham halqa bor.
    final top = _case({
      'status': 'assigned',
      'seller_response_minutes': 30,
      'details': {
        'assignment_status': 'waiting_seller_response',
        'acceptance_deadline_at': _at(const Duration(minutes: 30)),
      },
    });
    expect(top.ringAt(_now), closeTo(1, 0.001));
    // Oyna yo'q — avvalgidek yaratilgan vaqtdan (3 soatdan uzun — halqa yo'q).
    final fallback = _case({
      'status': 'assigned',
      'created_at': _at(const Duration(minutes: -10)),
      'details': {
        'assignment_status': 'waiting_seller_response',
        'acceptance_deadline_at': _at(const Duration(minutes: 10)),
      },
    });
    expect(fallback.ringAt(_now), closeTo(0.5, 0.001));
    // Ishdagi halqa oynaga bog'liq emas (boshlangandan topshirishgacha).
    final working = _case({
      'status': 'in_progress',
      'seller_response_minutes': 30,
      'started_at': _at(const Duration(days: -1)),
      'expected_completed_at': _at(const Duration(days: 1)),
    });
    expect(working.ringAt(_now), closeTo(0.5, 0.001));
  });

  test('active queue: what needs the lawyer first, then by delivery deadline, the rest in server order', () {
    final rows = [
      _case({'id': 'wait', 'status': 'pending_payment', 'payment_status': 'pending'}),
      _case({
        'id': 'late',
        'status': 'in_progress',
        'started_at': _at(const Duration(days: -3)),
        'expected_completed_at': _at(const Duration(days: 3)),
      }),
      _case({
        'id': 'soon',
        'status': 'in_progress',
        'started_at': _at(const Duration(days: -1)),
        'expected_completed_at': _at(const Duration(hours: 5)),
      }),
      _case({'id': 'start', 'status': 'paid', 'payment_status': 'paid', 'can_start': true, 'start_url': '/x/start'}),
    ];
    expect(sortActiveCases(rows, 'u-1', now: _now).map((c) => c.order.id), ['start', 'soon', 'late', 'wait']);
  });
}
