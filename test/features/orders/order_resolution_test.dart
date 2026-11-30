import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/order_resolution.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/order_resolution_offer.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_case.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_detail_controller.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_resolution_view.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_status.dart';
import 'package:tezkor_himoya_app/features/orders/ui/order_detail_screen.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_labels.dart';

import 'order_test_app.dart';

final l = lookupAppLocalizations(const Locale('uz'));

/// Ro'yxat hali qurmagan vidjetgacha aylantirib (aylantirish to'xtashini
/// kutib), bosadi.
Future<void> _tapIn(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(f, 150, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
  await tester.tap(f);
}

final _uuid = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');

Map<String, dynamic> _offered({String deadline = '2099-01-01T00:00:00Z'}) => {
  'id': 'o5',
  'work_id': 'MP-20261105-0005',
  'status': 'resolution_required',
  'payment_status': 'paid',
  'service_title': 'Maslahat',
  'lawyer': {'id': 'u-1', 'name': 'Avvalgi Ijrochi'},
  'resolution': {
    'can_choose': true,
    'offer': {
      'id': 'off-1',
      'status': 'pending_client_choice',
      // Backend ikkinchi yo'lni (yopish) ham taklif qilishi mumkin — ilovada faqat boshqa mutaxassis.
      'options': ['reassign', 'refund'],
      'deadline_at': deadline,
      'message': 'Ijrochi bugun band. Qanday davom etamiz?',
    },
  },
};

MarketOrder _order(Map<String, dynamic> extra) =>
    MarketOrder.fromJson({'id': 'o1', 'status': 'paid', 'payment_status': 'paid', ...extra});

void main() {
  group('models', () {
    test('OrderResolution: offer, closing and can_choose; empty shapes are null', () {
      final r = OrderResolution.tryParse(_offered()['resolution'])!;
      expect(r.canChoose, isTrue);
      expect(r.offer!.id, 'off-1');
      expect(r.offer!.deadlineAt, DateTime.utc(2099));
      expect(r.closing, isFalse);

      expect(OrderResolution.tryParse(null), isNull);
      expect(OrderResolution.tryParse(const {'note': 'x'}), isNull);
      expect(OrderResolution.tryParse(const {'can_choose': true})!.offer, isNull);
      // `details.resolution` ham o'qiladi.
      final o = MarketOrder.fromJson({
        'id': 'o2',
        'details': {
          'resolution': {
            'refund': {'refund_status': 'processing'},
          },
        },
      });
      expect(o.resolution!.closing, isTrue);
    });

    test('OrderResolutionOffer fallbacks', () {
      final offer = OrderResolutionOffer.tryParse({
        'status': 'selected',
        'options': ['reassign', '', null],
        'selected_choice': 'reassign',
        'selected_at': '2026-11-05T10:00:00Z',
      })!;
      expect(offer.id, '');
      expect(offer.options, ['reassign']);
      expect(offer.selectedAt, DateTime.utc(2026, 11, 5, 10));
      expect(OrderResolutionOffer.tryParse({'message': 'x'}), isNull);
      final closing = OrderResolution.tryParse({
        'refund': {'id': 'rf-1', 'updated_at': '2026-11-06T09:00:00Z'},
      })!;
      expect(closing.closing, isTrue);
      expect(closing.updatedAt, DateTime.utc(2026, 11, 6, 9));
    });
  });

  group('ResolutionView (web ResolutionPanel)', () {
    test('modes', () {
      expect(ResolutionView.of(_order({})).involved, isFalse);

      final working = ResolutionView.of(_order({'status': 'resolution_required'}));
      expect(working.involved, isTrue);
      expect(working.mode, ResolutionMode.working);

      final choose = ResolutionView.of(MarketOrder.fromJson(_offered()));
      expect(choose.mode, ResolutionMode.choose);
      expect(choose.canChoose, isTrue);
      // 403 yoki shu ekranda yuborilgan tanlov — tugmalar yo'q.
      expect(ResolutionView.of(MarketOrder.fromJson(_offered()), refused: true).canChoose, isFalse);
      final sent = ResolutionView.of(MarketOrder.fromJson(_offered()), sent: 'reassign');
      expect(sent.mode, ResolutionMode.reassign);
      expect(sent.newSeller, '');

      final expired = ResolutionView.of(
        _order({
          'status': 'resolution_required',
          'resolution': {
            'offer': {'id': 'off', 'status': 'expired'},
          },
        }),
      );
      expect(expired.mode, ResolutionMode.expired);

      final found = ResolutionView.of(
        _order({
          'status': 'in_progress',
          'lawyer': {'name': 'Yangi Ijrochi'},
          'resolution': {
            'offer': {'id': 'off', 'status': 'selected', 'selected_choice': 'reassign'},
          },
        }),
      );
      expect(found.mode, ResolutionMode.reassign);
      expect(found.newSeller, 'Yangi Ijrochi');

      final searching = ResolutionView.of(
        _order({
          'status': 'sent_to_seller',
          'payment_status': 'paid',
          'lawyer': {'name': 'Avvalgi'},
          'resolution': {
            'offer': {'id': 'off', 'status': 'selected', 'selected_choice': 'reassign'},
          },
        }),
      );
      expect(searching.newSeller, '');

      // Operator buyurtmani yopmoqda yoki yopdi — bitta "yopildi" ko'rinishi, tanlovsiz.
      final closing = ResolutionView.of(
        _order({
          'status': 'refund_pending',
          'resolution': {
            'refund': {'status': 'processing'},
          },
        }),
      );
      expect(closing.mode, ResolutionMode.closed);
      expect(closing.canChoose, isFalse);
      expect(closing.chosen, '');
      expect(ResolutionView.of(_order({'status': 'refunded'})).mode, ResolutionMode.closed);
      final picked = ResolutionView.of(
        _order({
          'status': 'resolution_required',
          'resolution': {
            'offer': {'id': 'off', 'status': 'selected', 'selected_choice': 'refund'},
          },
        }),
      );
      expect(picked.closed, isTrue);
      // Faqat yopish taklif qilingan — ilovada tanlov yo'q, operator shug'ullanadi.
      final onlyClose = ResolutionView.of(
        _order({
          'status': 'resolution_required',
          'resolution': {
            'can_choose': true,
            'offer': {
              'id': 'off',
              'status': 'pending_client_choice',
              'options': ['refund'],
            },
          },
        }),
      );
      expect(onlyClose.canChoose, isFalse);
      expect(onlyClose.mode, ResolutionMode.working);
    });

    test('labels: a pending decision is named as such and the previous executor is not shown', () {
      final o = MarketOrder.fromJson(_offered());
      expect(orderNeedsResolution(o), isTrue);
      // Kartada: "Qanday davom etamiz?" (navbat mijozda) — "Tayinlanmoqda" emas.
      final c = OrderCase.of(o);
      expect(c.kind, OrderCaseKind.choose);
      expect(orderStateLine(l, c, DateTime.now().toUtc()).title, l.ordersChooseTitle);
      expect(orderPhaseLabel(l, o, marketPhaseOf(o)), l.ordersStatusResolutionRequired);
      expect(orderSellerName(o), '');
      // Yangi mutaxassis qabul qilgach — u ko'rsatiladi.
      final found = _order({
        'status': 'in_progress',
        'lawyer': {'name': 'Yangi Ijrochi'},
        'resolution': {
          'offer': {'id': 'off', 'status': 'selected', 'selected_choice': 'reassign'},
        },
      });
      expect(orderSellerName(found), 'Yangi Ijrochi');
      expect(
        orderSellerName(
          _order({
            'lawyer': {'name': 'Ali Valiyev'},
          }),
        ),
        'Ali Valiyev',
      );
    });

    test('idempotency keys are UUID v4; only a lost answer keeps its key', () {
      expect(newIdempotencyKey(), matches(_uuid));
      expect(newIdempotencyKey(), isNot(newIdempotencyKey()));
      expect(isIdempotencyLost(ApiError.network()), isTrue);
      expect(isIdempotencyLost(ApiError(409)), isFalse);
      expect(isIdempotencyLost(StateError('x')), isTrue);
    });
  });

  test('controller: the same request after a lost answer reuses its key; a new action gets a new key', () async {
    var fail = true;
    final api = FakeOrdersApi({
      'GET /marketplace/me/orders/o5': (_, _) => _offered(),
      'POST /marketplace/me/orders/o5/resolution': (_, _) {
        if (fail) throw ApiError.network();
        return {'idempotent_replay': false};
      },
    });
    final c = ProviderContainer(retry: (retryCount, error) => null, overrides: orderOverrides(api));
    addTearDown(c.dispose);
    c.listen(orderDetailProvider('o5'), (_, _) {});
    await c.read(orderDetailProvider('o5').future);
    final n = c.read(orderDetailProvider('o5').notifier);
    String key() => api.headers['POST /marketplace/me/orders/o5/resolution']!['Idempotency-Key']!;

    await expectLater(n.chooseResolution('reassign', ' Boshqa mutaxassis kerak '), throwsA(isA<ApiError>()));
    final first = key();
    expect(first, matches(_uuid));
    expect(api.bodies['POST /marketplace/me/orders/o5/resolution'], {
      'choice': 'reassign',
      'reason': 'Boshqa mutaxassis kerak',
    });

    fail = false;
    await n.chooseResolution('reassign', 'Boshqa mutaxassis kerak');
    expect(key(), first);

    await n.chooseResolution('reassign', 'Boshqa mutaxassis kerak');
    expect(key(), isNot(first));
  });

  testWidgets('screen: the client picks another specialist; only that choice is offered', (tester) async {
    var order = _offered();
    final api = FakeOrdersApi({
      'GET /marketplace/me/orders/o5': (_, _) => order,
      'POST /marketplace/me/orders/o5/resolution': (_, _) {
        order = {
          ..._offered(),
          'status': 'sent_to_seller',
          'resolution': {
            'can_choose': false,
            'offer': {'id': 'off-1', 'status': 'selected', 'selected_choice': 'reassign'},
          },
        };
        return {'ok': true};
      },
    });
    await tester.pumpWidget(orderTestApp(api, const OrderDetailScreen(orderId: 'o5')));
    await tester.pumpAndSettle();

    expect(find.text(l.ordersResolutionTitleChoose), findsOneWidget);
    expect(find.text('Ijrochi bugun band. Qanday davom etamiz?'), findsOneWidget);
    // Rad etgan ijrochi "Ijrochi" sifatida ko'rsatilmaydi.
    expect(find.text('Avvalgi Ijrochi'), findsNothing);
    expect(find.text(l.ordersResolutionChoiceReassign), findsOneWidget);
    expect(find.textContaining(l.ordersResolutionDeadline('')), findsOneWidget);

    await _tapIn(tester, find.text(l.ordersResolutionChoiceReassign));
    await tester.pumpAndSettle();
    expect(find.text(l.ordersResolutionConfirmReassign), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Tezroq kerak');
    await tester.tap(find.widgetWithText(FilledButton, l.ordersResolutionSubmitReassign));
    await tester.pumpAndSettle();

    expect(api.bodies['POST /marketplace/me/orders/o5/resolution'], {'choice': 'reassign', 'reason': 'Tezroq kerak'});
    expect(api.headers['POST /marketplace/me/orders/o5/resolution']!['Idempotency-Key'], matches(_uuid));
    expect(find.text(l.ordersResolutionTitleReassign), findsOneWidget);
    expect(find.text(l.ordersResolutionChoiceReassign), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('screen: an offer that is already closed just reloads the order', (tester) async {
    var gets = 0;
    final api = FakeOrdersApi({
      'GET /marketplace/me/orders/o5': (_, _) {
        gets++;
        return _offered();
      },
      'POST /marketplace/me/orders/o5/resolution': (_, _) =>
          throw ApiError(409, message: 'Taklif yopilgan', code: 'resolution_offer_closed'),
    });
    await tester.pumpWidget(orderTestApp(api, const OrderDetailScreen(orderId: 'o5')));
    await tester.pumpAndSettle();
    await _tapIn(tester, find.text(l.ordersResolutionChoiceReassign));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, l.ordersResolutionSubmitReassign));
    await tester.pumpAndSettle();

    expect(find.text(l.ordersResolutionConfirmReassign), findsNothing);
    expect(gets, 2);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
  testWidgets('screen: after a lost answer the sheet cannot be swiped or tapped away; the retry reuses the key', (
    tester,
  ) async {
    var fail = true;
    final api = FakeOrdersApi({
      'GET /marketplace/me/orders/o5': (_, _) => _offered(),
      'POST /marketplace/me/orders/o5/resolution': (_, _) {
        if (fail) throw ApiError.network();
        return {'ok': true};
      },
    });
    String key() => api.headers['POST /marketplace/me/orders/o5/resolution']!['Idempotency-Key']!;
    await tester.pumpWidget(orderTestApp(api, const OrderDetailScreen(orderId: 'o5')));
    await tester.pumpAndSettle();
    await _tapIn(tester, find.text(l.ordersResolutionChoiceReassign));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, l.ordersResolutionSubmitReassign));
    await tester.pumpAndSettle();
    expect(find.textContaining(l.ordersResolutionLost), findsOneWidget);
    final first = key();

    // Sudrash (tutqich joyidan ham, tarkibdan ham), fon va "orqaga" — oyna yopilmaydi.
    final sheet = find.byType(BottomSheet);
    final top = tester.getTopLeft(sheet);
    final x = tester.getCenter(sheet).dx;
    await tester.flingFrom(Offset(x, top.dy + 10), const Offset(0, 500), 2500);
    await tester.pumpAndSettle();
    expect(sheet, findsOneWidget, reason: 'no drag-to-dismiss');
    await tester.fling(sheet, const Offset(0, 500), 2500);
    await tester.pumpAndSettle();
    expect(sheet, findsOneWidget, reason: 'no drag-to-dismiss from the content');
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(sheet, findsOneWidget, reason: 'the barrier does not close it');
    await tester.state<NavigatorState>(find.byType(Navigator).last).maybePop();
    await tester.pumpAndSettle();
    expect(sheet, findsOneWidget, reason: 'system back does not close it');

    // O'sha so'rov o'sha kalit bilan qayta ketadi.
    fail = false;
    await tester.tap(find.widgetWithText(FilledButton, l.ordersResolutionSubmitReassign));
    await tester.pumpAndSettle();
    expect(key(), first);
    expect(api.count('POST /marketplace/me/orders/o5/resolution'), 2);
    expect(sheet, findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
