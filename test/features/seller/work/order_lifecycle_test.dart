import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/contact_sla.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/rating_window.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/service_runtime.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_duration.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_phase.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_timing.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_case.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/service_runtime_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_events.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/contact_sla_line.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_case_line.dart';

import '../../../helpers/app_harness.dart';
import 'work_fakes.dart';

// Buyurtma hayoti (2026-11-23, web bilan tenglik): qayta bajarish
// (shikoyatdan keyin), mijoz bilan bog'lanish muddati, baholash oynasi,
// qayta biriktirish, topshirish muddati (ish kunlari, to'xtatilgan qoldiq,
// kechikish) va `runtime-configuration` (5 daqiqa kesh).

final _l = lookupAppLocalizations(const Locale('uz'));

/// Juma, 12:00 (Toshkent) — ish kunlari hisobi uchun.
final _friday = DateTime.utc(2026, 11, 20, 7);

String _iso(DateTime d) => d.toUtc().toIso8601String();

SellerOrderCase _case(Map<String, dynamic> j) => SellerOrderCase.of(SellerOrder.fromJson(j));

Map<String, dynamic> _working({Map<String, dynamic> extra = const {}}) => {
  'id': 'o1',
  'status': 'in_progress',
  'payment_status': 'paid',
  'service_title': 'Ekspertiza',
  'started_at': _iso(_friday.subtract(const Duration(days: 1))),
  ...extra,
};

void main() {
  group('lifecycle models', () {
    test('rework: complaint on the order or in details; only rework_required reopens', () {
      final o = SellerOrder.fromJson(
        _working(
          extra: {
            'details': {
              'complaint': {
                'status': 'RESOLVED',
                'action': 'valid_rework',
                'rework_required': true,
                'rework_iteration': '2',
                'rework_deadline_at': '2026-11-23T12:00:00Z',
                'note': 'Manzil xato',
                'resolved_at': '2026-11-23T05:00:00Z',
              },
            },
          },
        ),
      );
      final r = o.rework;
      expect((r.status, r.resolution, r.resolutionNote), ('resolved', 'valid_rework', 'Manzil xato'));
      expect((r.required, r.iteration), (true, 2));
      expect(r.deadlineAt, DateTime.utc(2026, 11, 23, 12));
      expect(r.resolvedAt, DateTime.utc(2026, 11, 23, 5));
      final settledOnly = SellerOrder.fromJson(_working(extra: {'complaint': 'open'}));
      expect(settledOnly.rework.status, 'open');
      expect(settledOnly.rework.required, isFalse, reason: 'never guessed from a status');
    });

    test('contact SLA: flat or in details; channels; states', () {
      final sla = SellerOrder.fromJson(
        _working(
          extra: {
            'contact_speed_label': '1 soat ichida',
            'details': {
              'contact_speed': 'HOUR',
              'contact_deadline_at': '2026-11-20T08:00:00Z',
              'contact_started_at': '2026-11-20T07:40:00Z',
              'contact_started_channel': 'Chat_File',
            },
          },
        ),
      ).contactSla;
      expect((sla.speed, sla.speedLabel, sla.channel), ('hour', '1 soat ichida', ContactChannel.chatFile));
      expect(sla.started, isTrue);
      expect(contactSlaStateOf(sla, const Duration(minutes: 3)), ContactSlaState.started);
      const pending = ContactSla(
        deadlineAt: null,
        startedAt: null,
        channel: ContactChannel.none,
        speed: '',
        speedLabel: '',
      );
      expect(contactSlaStateOf(pending, null), ContactSlaState.none);
      expect(contactSlaStateOf(pending, const Duration(seconds: 30)), ContactSlaState.running);
      expect(contactSlaStateOf(pending, Duration.zero), ContactSlaState.late);
      expect(ContactChannel.of('phone'), ContactChannel.none, reason: 'unknown channels are not shown');
    });

    test('rating window: remaining seconds first, then the deadline; open only while available', () {
      final now = DateTime.utc(2026, 11, 23, 10);
      final byRemaining = RatingWindow.of(
        const {
          'rating_window': {'available': true, 'remaining_seconds': 600, 'deadline_at': '2026-11-23T11:00:00Z'},
        },
        const {},
        now: now,
      );
      expect(byRemaining.expiresAt, now.add(const Duration(minutes: 10)));
      expect(byRemaining.open, isTrue);
      final byDeadline = RatingWindow.of(
        const {
          'rating_deadline_at': '2026-11-23T10:15:00Z',
          'rating': {'can_rate': true},
        },
        const {},
        now: now,
      );
      expect(byDeadline.expiresAt, DateTime.utc(2026, 11, 23, 10, 15));
      expect(byDeadline.open, isTrue);
      final closed = RatingWindow.of(const {}, const {
        'rating_window': {'available': true, 'closed': true},
      });
      expect(closed.open, isFalse);
      // Baholangan buyurtmada (`rating: 5`) oyna o'qilmaydi.
      expect(SellerOrder.fromJson(const {'id': 'x', 'rating': 5}).ratingWindow.open, isFalse);
    });

    test('reassignment history: newest first, people and reason; the reassigned flag', () {
      final o = SellerOrder.fromJson(const {
        'id': 'o1',
        'details': {
          'reassignment_history': [
            {'id': 'old', 'status': 'ACCEPTED', 'reassigned_at': '2026-11-01T10:00:00Z'},
            {
              'id': 'new',
              'status': 'waiting_seller_response',
              'reassigned_at': '2026-11-20T10:00:00Z',
              'previous_seller': {'full_name': ' Aliyev Sardor '},
              'new_seller': {'name': 'Dilnoza'},
              'operator': {'name': 'Komil'},
              'client_visible_reason': ' Javob bermadi ',
              'acceptance_deadline_at': '2026-11-20T10:30:00Z',
            },
            {'id': 'undated', 'status': 'declined'},
          ],
        },
      });
      expect(o.reassignments.map((r) => r.id), ['new', 'old', 'undated']);
      final r = o.reassignments.first;
      expect(
        (r.previousSeller, r.newSeller, r.operator, r.reason),
        ('Aliyev Sardor', 'Dilnoza', 'Komil', 'Javob bermadi'),
      );
      expect(r.deadlineAt, DateTime.utc(2026, 11, 20, 10, 30));
      expect(o.reassignments[1].status, 'accepted');
      expect(o.reassignmentCount, 3);
      expect(o.reassigned, isTrue);
      // GM A1 (2026-11-23): yolg'iz bayroq almashtirish emas (birinchi biriktirishda ham keladi).
      expect(SellerOrder.fromJson(const {'id': 'x', 'waiting_replacement_acceptance': true}).reassigned, isFalse);
      expect(SellerOrder.fromJson(const {'id': 'x'}).reassigned, isFalse);
    });

    test('paused deadline: remaining seconds from the order, the details or remaining_seconds_at_pause', () {
      expect(
        SellerOrder.fromJson(const {'id': 'x', 'deadline_remaining_seconds': '7200'}).deadlineRemainingSeconds,
        7200,
      );
      expect(
        SellerOrder.fromJson(const {
          'id': 'x',
          'details': {'deadline_remaining_seconds': 60},
        }).deadlineRemainingSeconds,
        60,
      );
      expect(SellerOrder.fromJson(const {'id': 'x', 'remaining_seconds_at_pause': 30}).deadlineRemainingSeconds, 30);
      expect(SellerOrder.fromJson(const {'id': 'x'}).deadlineRemainingSeconds, isNull);
    });

    test('runtime-configuration: duration, template kind and executor rules', () {
      final r = ServiceRuntime.fromJson({
        'service_id': 's1',
        'duration': {'value': 3, 'unit': 'days', 'calendar': 'business'},
        'template': {'template_mode': 'Required', 'source': 'catalog_or_upload', 'filename': 'ariza.DOCX'},
        'rules': [
          {'id': 'a', 'title': 'Faqat chatda', 'audience': 'executor', 'accepted_at': '2026-11-02T09:00:00Z'},
          {'id': 'a', 'title': 'Takror'},
          {'id': 'c', 'title': 'Mijoz uchun', 'audience': 'customer'},
          {'rule_key': 'k', 'title': 'Kalit bilan', 'audience': 'lawyer'},
          {'id': 'empty', 'title': '', 'body': '  '},
        ],
      }, placement: 'in_progress');
      expect(r.placement, 'in_progress');
      expect((r.duration!.value, r.duration!.unit, r.duration!.business), (3, 'day', true));
      expect(r.template.on, isTrue);
      expect(r.template.required, isTrue);
      expect(r.template.kind, OrderDocKind.docx, reason: 'upload kind from the file name');
      expect(r.executorRules.map((x) => x.title), ['Faqat chatda', 'Kalit bilan']);
      expect(r.executorRules.first.accepted, isTrue);
      expect(
        RuntimeTemplate.fromJson(const {'mode': 'optional', 'source': 'catalog_or_upload', 'document_template_id': 't'})
            .kind,
        OrderDocKind.catalog,
      );
      expect(RuntimeTemplate.fromJson(const {'mode': 'not_required', 'source': 'catalog'}).on, isFalse);
      expect(
        RuntimeTemplate.fromJson(const {'source': 'upload', 'mime_type': 'application/pdf'}).kind,
        OrderDocKind.pdf,
      );
    });
  });

  group('OrderTiming', () {
    test('placement by phase', () {
      expect(OrderTiming.placementOf(MarketPhase.pending), 'negotiation');
      expect(OrderTiming.placementOf(MarketPhase.inProgress), 'in_progress');
      expect(OrderTiming.placementOf(MarketPhase.review), 'in_progress');
      expect(OrderTiming.placementOf(MarketPhase.ready), 'post_payment_order');
      expect(OrderTiming.placementOf(MarketPhase.completed), 'post_payment_order');
    });

    test('business days skip Saturday and Sunday; calendar days round up', () {
      // Juma 12:00 → seshanba 18:00: dushanba va seshanba.
      expect(OrderTiming.businessDaysLeft(_friday, DateTime.utc(2026, 11, 24, 13)), 2);
      expect(OrderTiming.businessDaysLeft(_friday, DateTime.utc(2026, 11, 22, 13)), 0, reason: 'only the weekend');
      expect(OrderTiming.businessDaysLeft(_friday, _friday.subtract(const Duration(hours: 1))), 0);
      expect(OrderTiming.calendarDaysLeft(_friday, _friday.add(const Duration(days: 1, hours: 3))), 2);
      expect(OrderTiming.calendarDaysLeft(_friday, _friday.subtract(const Duration(days: 1))), 0);
    });

    test('due if started now: calendar time only (working days are the backend\'s)', () {
      WorkDuration d(num v, String unit, {bool business = false}) =>
          WorkDuration(value: v, unit: unit, business: business);
      expect(OrderTiming.dueIfStartedNow(_friday, d(2, 'hour')), _friday.add(const Duration(hours: 2)));
      expect(OrderTiming.dueIfStartedNow(_friday, d(1, 'week')), _friday.add(const Duration(days: 7)));
      expect(OrderTiming.dueIfStartedNow(_friday, d(1, 'month')), DateTime.utc(2026, 12, 20, 7));
      expect(OrderTiming.dueIfStartedNow(_friday, d(3, 'day', business: true)), isNull);
      expect(OrderTiming.dueIfStartedNow(_friday, null), isNull);
    });

    test('case deadline: answer, work, rework, the client rating window', () {
      final now = DateTime.now().toUtc();
      final due = now.add(const Duration(days: 2));
      final reworkDue = now.add(const Duration(hours: 5));
      expect(OrderTiming.caseDeadline(_case(_working(extra: {'expected_completed_at': _iso(due)}))), due);
      final rework = _case(
        _working(
          extra: {
            'expected_completed_at': _iso(due),
            'complaint': {'rework_required': true, 'rework_deadline_at': _iso(reworkDue)},
          },
        ),
      );
      expect(OrderTiming.reworking(rework), isTrue);
      expect(OrderTiming.caseDeadline(rework), reworkDue);
      final paused = _case(_working(extra: {'expected_completed_at': _iso(due), 'deadline_paused': true}));
      expect(OrderTiming.caseDeadline(paused), isNull);
      final delivered = _case({
        'id': 'o1',
        'status': 'completed',
        'payment_status': 'paid',
        'rating_window': {'available': true, 'remaining_seconds': 600},
      });
      expect(OrderTiming.ratingOpen(delivered), isTrue);
      expect(OrderTiming.caseDeadline(delivered)!.difference(now).inMinutes, inInclusiveRange(9, 10));
      final rated = _case({'id': 'o1', 'status': 'rated', 'payment_status': 'paid', 'rating': 5});
      expect(OrderTiming.caseDeadline(rated), isNull);
    });

    test('contact SLA shows once the order is ready, not while answering and not once closed', () {
      final sla = {'contact_deadline_at': _iso(DateTime.now().toUtc().add(const Duration(minutes: 30)))};
      expect(OrderTiming.contactShows(_case(_working(extra: sla))), isTrue);
      expect(
        OrderTiming.contactShows(
          _case({'id': 'o1', 'status': 'paid', 'payment_status': 'paid', 'can_start': true, 'start_url': '/x', ...sla}),
        ),
        isTrue,
      );
      expect(
        OrderTiming.contactShows(
          _case({
            'id': 'o1',
            'status': 'assigned',
            'payment_status': 'paid',
            'details': {'assignment_status': 'waiting_seller_response'},
            ...sla,
          }),
        ),
        isFalse,
      );
      expect(OrderTiming.contactShows(_case({'id': 'o1', 'status': 'completed', ...sla})), isFalse);
      expect(OrderTiming.contactShows(_case(_working())), isFalse, reason: 'no SLA times');
    });

    test('overdue in days or hours (at least one hour)', () {
      expect(overdueOf(_friday, _friday.subtract(const Duration(days: 2, hours: 5))), (days: 2, hours: 0));
      expect(overdueOf(_friday, _friday.subtract(const Duration(hours: 5, minutes: 10))), (days: 0, hours: 5));
      expect(overdueOf(_friday, _friday.subtract(const Duration(minutes: 10))), (days: 0, hours: 1));
    });
  });

  group('status line', () {
    test('a reassigned assignment says the earlier chat is not visible', () {
      final c = _case({
        'id': 'o1',
        'status': 'assigned',
        'payment_status': 'paid',
        'waiting_replacement_acceptance': true,
        'details': {
          'assignment_status': 'waiting_seller_response',
          'reassignment_history': [
            {
              'status': 'waiting_seller_response',
              'previous_seller': {'id': 'u-old', 'name': 'Avvalgi Advokat'},
              'new_seller': {'id': 'me', 'name': 'Men'},
            },
          ],
        },
      });
      expect(sellerCaseLine(_l, c, left: const Duration(minutes: 20)).text, _l.sellerOrdersReassignedHint);
      // GM A1: bayroq bor, lekin tarix bo'sh (birinchi biriktirish) — oddiy javob izohi.
      final first = _case({
        'id': 'o1',
        'status': 'assigned',
        'payment_status': 'paid',
        'waiting_replacement_acceptance': true,
        'details': {'assignment_status': 'waiting_seller_response', 'reassignment_history': <Object>[]},
      });
      expect(sellerCaseLine(_l, first, left: const Duration(minutes: 20)).text, _l.sellerOrdersAnswerAssignHint);
      final plain = _case({
        'id': 'o1',
        'status': 'assigned',
        'payment_status': 'paid',
        'details': {'assignment_status': 'waiting_seller_response'},
      });
      expect(sellerCaseLine(_l, plain, left: const Duration(minutes: 20)).text, _l.sellerOrdersAnswerAssignHint);
    });

    test('working: working days with the weekend note; calendar days round up', () {
      final due = DateTime.utc(2026, 11, 24, 13);
      final business = _case(
        _working(
          extra: {
            'expected_completed_at': _iso(due),
            'duration': {'value': 3, 'unit': 'day', 'calendar': 'business_days'},
          },
        ),
      );
      final line = sellerCaseLine(_l, business, left: due.difference(_friday), now: _friday);
      expect(line.time, _l.sellerOrdersBusinessDays(2));
      expect(line.text, '${_l.sellerWorkDueOn(formatDue(due))}\n${_l.sellerOrdersWeekendNote}');
      expect(line.tone, StateBarTone.info);
      final calendar = _case(_working(extra: {'expected_completed_at': _iso(due)}));
      expect(
        sellerCaseLine(_l, calendar, left: const Duration(days: 1, hours: 3), now: _friday).time,
        _l.sellerWorkDurationDay(2),
      );
      expect(
        sellerCaseLine(_l, calendar, left: const Duration(hours: 5), now: _friday).time,
        _l.sellerWorkDurationHour(5),
      );
      expect(sellerCaseLine(_l, calendar, left: const Duration(minutes: 3, seconds: 7), now: _friday).time, '03:07');
    });

    test('overdue: in days or hours, red; paused: the remaining time', () {
      final due = _friday.subtract(const Duration(days: 2, hours: 3));
      final late = sellerCaseLine(
        _l,
        _case(_working(extra: {'expected_completed_at': _iso(due)})),
        left: Duration.zero,
        warn: true,
        now: _friday,
      );
      expect(late.title, _l.sellerOrdersOverdueTitle);
      expect(late.text, startsWith(_l.sellerOrdersOverdueDays(2)));
      expect(late.tone, StateBarTone.danger);
      final hours = sellerCaseLine(
        _l,
        _case(_working(extra: {'expected_completed_at': _iso(_friday.subtract(const Duration(hours: 4)))})),
        left: Duration.zero,
        now: _friday,
      );
      expect(hours.text, startsWith(_l.sellerOrdersOverdueHours(4)));
      final paused = sellerCaseLine(
        _l,
        _case(_working(extra: {'deadline_paused': true, 'deadline_remaining_seconds': 2 * 86400 + 3 * 3600})),
      );
      expect(paused.title, _l.sellerWorkDeadlinePaused);
      expect(paused.text, _l.sellerOrdersPausedLeft('${_l.sellerWorkDurationDay(2)} ${_l.sellerWorkDurationHour(3)}'));
      expect(paused.tone, StateBarTone.neutral);
    });

    test('rework: "Work reopened · N times" and its own deadline', () {
      final reworkDue = DateTime.now().toUtc().add(const Duration(hours: 5));
      final c = _case(
        _working(
          extra: {
            'complaint': {'rework_required': true, 'rework_iteration': 2, 'rework_deadline_at': _iso(reworkDue)},
          },
        ),
      );
      final line = sellerCaseLine(_l, c, left: const Duration(hours: 5));
      expect(line.title, _l.sellerOrdersReworkTitleN(2));
      expect(line.text, _l.sellerOrdersReworkDue(formatDue(reworkDue)));
      expect(line.time, _l.sellerWorkDurationHour(5));
      final over = sellerCaseLine(_l, c, left: Duration.zero, warn: true);
      expect(over.title, _l.sellerOrdersReworkOver);
      final noCount = _case(
        _working(
          extra: {
            'complaint': {'rework_required': true},
          },
        ),
      );
      expect(sellerCaseLine(_l, noCount).title, _l.sellerOrdersReworkTitle);
    });

    test('review: remaining time when the backend says it', () {
      final c = _case({
        'id': 'o1',
        'status': 'cancellation_review',
        'payment_status': 'paid',
        'started_at': _iso(_friday),
        'deadline_remaining_seconds': 5400,
      });
      final w = _l.sellerOrdersPausedLeft('${_l.sellerWorkDurationHour(1)} ${_l.sellerWorkDurationMinute(30)}');
      expect(sellerCaseLine(_l, c).text, w);
    });

    test('delivered: the rating window counts down in blue; without it — waiting for the client', () {
      final c = _case({
        'id': 'o1',
        'status': 'completed',
        'payment_status': 'paid',
        'rating_window': {'available': true, 'remaining_seconds': 760},
      });
      final open = sellerCaseLine(_l, c, left: const Duration(minutes: 12, seconds: 40), warn: true);
      expect(open.text, _l.sellerOrdersRatingWindowText);
      expect(open.time, '12:40');
      expect(open.tone, StateBarTone.info, reason: "the client's window, not the lawyer's deadline");
      expect(sellerCaseLine(_l, c).text, _l.sellerWorkOrderClientConfirmation);
    });
  });

  group('runtime-configuration cache', () {
    test('kept 5 minutes after it is read; a failed read is not kept', () {
      fakeAsync((async) {
        var reads = 0;
        var fail = true;
        final api = FakeWorkApi({
          'GET /marketplace/services/s1/runtime-configuration': (_, q) {
            reads++;
            return {'service_id': 's1', 'placement': q?['placement']};
          },
          'GET /marketplace/services/s2/runtime-configuration': (_, _) {
            reads++;
            if (fail) throw ApiError(500);
            return const {'service_id': 's2'};
          },
        });
        final c = workContainer(api);
        const key = (serviceId: 's1', placement: 'in_progress');
        var sub = c.listen(serviceRuntimeProvider(key), (_, _) {});
        async.flushMicrotasks();
        expect(c.read(serviceRuntimeProvider(key)).value?.placement, 'in_progress');
        expect(api.queries['GET /marketplace/services/s1/runtime-configuration']!.single, {'placement': 'in_progress'});
        sub.close();
        async.elapse(const Duration(minutes: 4));
        sub = c.listen(serviceRuntimeProvider(key), (_, _) {});
        async.flushMicrotasks();
        expect(reads, 1, reason: 'still fresh');
        sub.close();
        async.elapse(const Duration(minutes: 2));
        c.listen(serviceRuntimeProvider(key), (_, _) {});
        async.flushMicrotasks();
        expect(reads, 2, reason: 'older than 5 minutes — read again');

        const bad = (serviceId: 's2', placement: 'in_progress');
        final s = c.listen(serviceRuntimeProvider(bad), (_, _) {});
        async.flushMicrotasks();
        expect(c.read(serviceRuntimeProvider(bad)).hasError, isTrue);
        s.close();
        async.elapse(const Duration(seconds: 1));
        fail = false;
        c.listen(serviceRuntimeProvider(bad), (_, _) {});
        async.flushMicrotasks();
        expect(c.read(serviceRuntimeProvider(bad)).value?.serviceId, 's2');
        expect(reads, 4);
      });
    });

    test('the order picks the placement by its phase; a failure is just "no configuration"', () async {
      final api = FakeWorkApi({
        'GET /marketplace/me/orders/o1': (_, _) => {..._working(), 'service_id': 's1'},
        'GET /marketplace/me/orders/o2': (_, _) => const {
          'id': 'o2',
          'status': 'paid',
          'payment_status': 'paid',
          'service_id': 's9',
        },
        'GET /marketplace/me/orders/o3': (_, _) => const {'id': 'o3', 'status': 'paid', 'payment_status': 'paid'},
        'GET /marketplace/services/s1/runtime-configuration': (_, q) => {
          'service_id': 's1',
          'placement': q?['placement'],
        },
        'GET /marketplace/services/s9/runtime-configuration': (_, _) => throw ApiError(503),
      });
      final c = workContainer(api);
      for (final id in ['o1', 'o2', 'o3']) {
        c.listen(orderRuntimeProvider(id), (_, _) {});
      }
      expect((await c.read(orderRuntimeProvider('o1').future))?.placement, 'in_progress');
      expect(await c.read(orderRuntimeProvider('o2').future), isNull);
      expect(await c.read(orderRuntimeProvider('o3').future), isNull, reason: 'no service — no request');
      expect(api.count('GET /marketplace/services/s9/runtime-configuration'), 1);
    });
  });

  test('WorkEvents: order bindings', () {
    expect(
      WorkEvents.hasOrderBinding(const {
        'event': 'marketplace.order_started',
        'data': {'work_id': 'MP-1'},
      }),
      isTrue,
    );
    expect(WorkEvents.hasOrderBinding(const {'event': 'marketplace.order_started'}), isFalse);
  });

  testWidgets('contact SLA line: blue with time to spare, red under 5 minutes', (tester) async {
    for (final (left, red) in [(const Duration(minutes: 6), false), (const Duration(minutes: 4), true)]) {
      final order = SellerOrder.fromJson({
        ..._working(),
        'contact_deadline_at': _iso(DateTime.now().toUtc().add(left)),
      });
      await tester.pumpWidget(
        appHarness(
          Scaffold(body: ContactSlaLine(order: order)),
          overrides: workOverrides(FakeWorkApi({})),
        ),
      );
      await tester.pump();
      expect(find.textContaining(_l.sellerOrdersSlaTitle), findsOneWidget);
      final time = _span(tester, RegExp(r'^\d\d:\d\d'));
      final cs = Theme.of(tester.element(find.byType(ContactSlaLine))).colorScheme;
      expect(time.style?.color == cs.error, red, reason: '$left left');
      expect(find.text(_l.sellerOrdersSlaHint), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('contact SLA line: when the time runs out — "passed" and the order is re-read once', (tester) async {
    final deadline = _iso(DateTime.now().toUtc().add(const Duration(milliseconds: 1500)));
    final api = FakeWorkApi({
      'GET /marketplace/me/orders/o1': (_, _) => {..._working(), 'contact_deadline_at': deadline},
    });
    // Buyurtma sahifasidagidek: buyurtma provayderi tirik.
    await tester.pumpWidget(
      appHarness(
        Scaffold(
          body: Consumer(
            builder: (context, ref, _) {
              final o = ref.watch(sellerOrderProvider('o1')).value;
              return o == null ? const SizedBox() : ContactSlaLine(order: o);
            },
          ),
        ),
        overrides: workOverrides(api),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byType(ContactSlaLine), findsOneWidget);
    final before = api.count('GET /marketplace/me/orders/o1');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1700)));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(_l.sellerOrdersSlaLate), findsOneWidget);
    expect(api.count('GET /marketplace/me/orders/o1') - before, 1);
    await tester.pump(const Duration(seconds: 3));
    expect(api.count('GET /marketplace/me/orders/o1') - before, 1, reason: 'once');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('contact SLA line: made contact — time and channel, no countdown', (tester) async {
    final started = DateTime.now().toUtc().subtract(const Duration(minutes: 30));
    final order = SellerOrder.fromJson({
      ..._working(),
      'contact_started_at': _iso(started),
      'contact_started_channel': 'video',
    });
    await tester.pumpWidget(
      appHarness(
        Scaffold(body: ContactSlaLine(order: order)),
        overrides: workOverrides(FakeWorkApi({})),
      ),
    );
    await tester.pump();
    expect(find.textContaining(_l.sellerOrdersSlaChannelVideo), findsOneWidget);
    expect(find.textContaining(_l.sellerOrdersSlaTitle), findsNothing);
  });
}

/// Holat qatoridagi sana ko'rinishi (`formatDateTime`).
String formatDue(DateTime d) {
  final l = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(l.day)}.${two(l.month)}.${l.year}, ${two(l.hour)}:${two(l.minute)}';
}

/// [ContactSlaLine] ichidagi [pattern] ga mos matn bo'lagi.
TextSpan _span(WidgetTester tester, Pattern pattern) {
  TextSpan? hit;
  for (final e in find.descendant(of: find.byType(ContactSlaLine), matching: find.byType(RichText)).evaluate()) {
    (e.widget as RichText).text.visitChildren((span) {
      if (hit == null && span is TextSpan && (span.text ?? '').startsWith(pattern)) hit = span;
      return hit == null;
    });
  }
  return hit!;
}
