import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_order_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/complete_order_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_answer_bar.dart';

import '../../../helpers/app_harness.dart';
import 'work_fakes.dart';

// Buyurtma sahifasidagi amallar (2026-11-21, v3 "A"): pastda yopishgan BITTA
// asosiy amal ([Rad etish] [Qabul qilish], "Ishni boshlash", "Natijani
// topshirish"), Material dialog o'rniga pastki oynalar; biznes qoidalari
// (409, muddat, 403, 422) o'zgarmagan.

String _in(Duration d) => DateTime.now().toUtc().add(d).toIso8601String();

Map<String, dynamic> _awaiting() => {
  'id': 'mo-1',
  'work_id': 'MP-20261121-0533',
  'status': 'assigned',
  'payment_status': 'paid',
  'service_title': 'Shartnoma ekspertizasi',
  'details': {
    'assignment_status': 'waiting_seller_response',
    'client_note': 'Tezroq kerak',
    'acceptance_deadline_at': _in(const Duration(minutes: 20)),
  },
};

const _paid = <String, dynamic>{
  'id': 'mo-1',
  'status': 'paid',
  'payment_status': 'paid',
  'service_title': 'Ishonchnoma',
  'can_start': true,
  'start_url': '/marketplace/orders/mo-1/start',
  'duration': {'value': 1, 'unit': 'day'},
};

Map<String, dynamic> _working() => {
  'id': 'mo-1',
  'status': 'in_progress',
  'payment_status': 'paid',
  'service_title': 'Shartnoma ekspertizasi',
  'started_at': _in(const Duration(days: -1)),
  'expected_completed_at': _in(const Duration(days: 2)),
  'secure_chat_room_id': 'room-1',
  'can_start_chat': true,
  'complete_url': '/marketplace/orders/mo-1/complete-v2',
  'cancellation_review_url': '/marketplace/orders/mo-1/cancellation-review',
  'can_request_cancellation': true,
};

Future<AppLocalizations> _pumpOrder(WidgetTester tester, FakeWorkApi api, {Locale locale = const Locale('uz')}) async {
  await tester.binding.setSurfaceSize(const Size(400, 1800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    appHarness(
      const SellerOrderScreen(orderId: 'mo-1'),
      overrides: workOverrides(api),
      locale: locale,
    ),
  );
  await _frames(tester);
  return AppLocalizations.of(tester.element(find.byType(SellerOrderScreen)));
}

/// Sanoq har soniyada yangilanadi, oynada tugma aylanadi — `pumpAndSettle`
/// tugamaydi, shuning uchun kadrlar qo'lda.
Future<void> _frames(WidgetTester tester, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder _inBar(String text) => find.descendant(of: find.byType(SellerBottomPanel), matching: find.text(text));

/// Call-markaz buyurtmani boshqa advokatga o'tkazdi (`marketplace.assignment_revoked`):
/// hodisa kuzatuvchisi qo'yadigan belgi.
Future<void> _revoke(WidgetTester tester) async {
  ProviderScope.containerOf(tester.element(find.byType(SellerOrderScreen)))
      .read(answerProvider.notifier)
      .revoke('mo-1');
  await _frames(tester);
}

/// Rad etish: pastdagi tugma, keyin pastdan chiqqan oynadagi "Rad etish".
Future<void> _decline(WidgetTester tester, AppLocalizations l) async {
  await tester.tap(_inBar(l.sellerWorkDecline));
  await _frames(tester);
  final submit = find.descendant(of: find.byType(BottomSheet), matching: find.text(l.sellerWorkDecline));
  await tester.ensureVisible(submit);
  await tester.tap(submit);
  await _frames(tester);
}

void main() {
  group('javob kutayotgan biriktirish', () {
    testWidgets('qabul: pastki oynada tasdiq, so\'ng bitta so\'rov va buyurtma qayta o\'qiladi', (tester) async {
      var accepted = false;
      final api = FakeWorkApi({
        'GET /marketplace/me/orders/mo-1': (_, _) => accepted ? {..._paid, 'id': 'mo-1'} : _awaiting(),
        'POST /orders/mo-1/accept': (_, _) {
          accepted = true;
          return const <String, dynamic>{};
        },
      });
      final l = await _pumpOrder(tester, api);
      expect(find.byType(SellerAnswerButtons), findsOneWidget);

      await tester.tap(_inBar(l.sellerWorkAccept));
      await _frames(tester);
      expect(find.text(l.sellerWorkAcceptConfirmTitle), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      await tester.tap(find.text(l.sellerWorkAcceptConfirmYes));
      await _frames(tester);

      expect(api.count('POST /orders/mo-1/accept'), 1);
      expect(api.count('GET /marketplace/me/orders/mo-1'), greaterThanOrEqualTo(2));
      expect(find.descendant(of: find.byType(SnackBar), matching: find.text(l.sellerWorkAccepted)), findsOneWidget);
      // Endi to'langan, boshlanmagan: asosiy amal — "Ishni boshlash".
      expect(find.byType(SellerAnswerButtons), findsNothing);
      expect(_inBar(l.sellerWorkStartTitle), findsOneWidget);
    });

    testWidgets('rad etilgach tugmalar qaytmaydi (server hali kutilayotgan biriktirishni bersa ham)', (tester) async {
      final api = FakeWorkApi({
        'GET /marketplace/me/orders/mo-1': (_, _) => _awaiting(),
        'POST /orders/mo-1/decline': (_, _) => const <String, dynamic>{},
      });
      final l = await _pumpOrder(tester, api);
      await _decline(tester, l);

      expect(api.count('POST /orders/mo-1/decline'), 1);
      expect(api.bodies['POST /orders/mo-1/decline'], containsPair('reason_code', 'busy'));
      expect(find.byType(SellerAnswerButtons), findsNothing);
      expect(find.text(l.sellerWorkDeclined), findsWidgets);
    });

    testWidgets('rad etilgach buyurtma yo\'qolsa — "Siz bu buyurtmani rad etdingiz", xabar bilan', (tester) async {
      var gone = false;
      final api = FakeWorkApi({
        'GET /marketplace/me/orders/mo-1': (_, _) => gone
            ? throw ApiError.fromResponse(404, {
                'detail': {'code': 'marketplace_order_not_found'},
              })
            : _awaiting(),
        'POST /orders/mo-1/decline': (_, _) {
          gone = true;
          return const <String, dynamic>{};
        },
      });
      final l = await _pumpOrder(tester, api);
      await _decline(tester, l);

      expect(find.text(l.sellerOrdersDeclinedTitle), findsOneWidget);
      expect(find.text(l.sellerWorkOrderMissingTitle), findsNothing);
      expect(find.descendant(of: find.byType(SnackBar), matching: find.text(l.sellerWorkDeclined)), findsOneWidget);
    });

    testWidgets('403 sababi ru tilida tarjima qilinadi, tugmalar yashiriladi', (tester) async {
      final api = FakeWorkApi({
        'GET /marketplace/me/orders/mo-1': (_, _) => _awaiting(),
        'POST /orders/mo-1/accept': (_, _) => throw ApiError.fromResponse(403, {'detail': "Ruxsat yo'q"}),
      });
      final l = await _pumpOrder(tester, api, locale: const Locale('ru'));
      await tester.tap(_inBar(l.sellerWorkAccept));
      await _frames(tester);
      await tester.tap(find.text(l.sellerWorkAcceptConfirmYes));
      await _frames(tester);

      expect(find.descendant(of: find.byType(SnackBar), matching: find.text('Нет доступа.')), findsOneWidget);
      expect(find.byType(SellerAnswerButtons), findsNothing);
      // Sabab ish kartasining holat qatorida ham.
      expect(find.text('Нет доступа.'), findsNWidgets(2));
    });
  });

  group('boshqa mutaxassisga o\'tdi (assignment_revoked, 2026-11-21)', () {
    testWidgets('backend still returns the order: no answer buttons; the card says it moved; one refresh', (
      tester,
    ) async {
      final api = FakeWorkApi({'GET /marketplace/me/orders/mo-1': (_, _) => _awaiting()});
      final l = await _pumpOrder(tester, api);
      expect(find.byType(SellerAnswerButtons), findsOneWidget);
      final reads = api.count('GET /marketplace/me/orders/mo-1');

      await _revoke(tester);
      expect(find.byType(SellerAnswerButtons), findsNothing);
      expect(find.byType(SellerBottomPanel), findsNothing);
      final bar = find.widgetWithText(StateBar, l.newOrderLiveReassigned);
      expect(bar, findsOneWidget);
      expect(find.descendant(of: bar, matching: find.text(l.newOrderRevokedText)), findsOneWidget);
      expect(find.widgetWithText(WideButton, l.shellRequests), findsOneWidget, reason: 'the one action');
      expect(api.count('GET /marketplace/me/orders/mo-1'), reads + 1, reason: 'read again once');
    });

    testWidgets('the order is gone (404) or closed (403) after the revoke: the reason, never the stale buttons', (
      tester,
    ) async {
      for (final status in [404, 403]) {
        var revoked = false;
        final api = FakeWorkApi({
          'GET /marketplace/me/orders/mo-1': (_, _) => revoked
              ? throw ApiError.fromResponse(status, {
                  'detail': {'code': status == 404 ? 'marketplace_order_not_found' : 'not_order_participant'},
                })
              : _awaiting(),
        });
        final l = await _pumpOrder(tester, api);
        revoked = true;
        await _revoke(tester);
        expect(find.text(l.newOrderLiveReassigned), findsOneWidget, reason: '$status');
        expect(find.text(l.newOrderRevokedText), findsOneWidget, reason: '$status');
        expect(find.byType(SellerAnswerButtons), findsNothing, reason: '$status');
        expect(find.byType(SellerBottomPanel), findsNothing, reason: '$status');
        expect(find.text(l.sellerWorkOrderMissingTitle), findsNothing, reason: '$status');
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  testWidgets('403 on pull-to-refresh: the stale order and its buttons go away (no revoke event)', (tester) async {
    var closed = false;
    final api = FakeWorkApi({
      'GET /marketplace/me/orders/mo-1': (_, _) =>
          closed ? throw ApiError.fromResponse(403, {'detail': "Ruxsat yo'q"}) : _awaiting(),
    });
    final l = await _pumpOrder(tester, api);
    expect(find.byType(SellerAnswerButtons), findsOneWidget);
    closed = true;
    await tester.fling(find.byType(SingleChildScrollView), const Offset(0, 500), 1200);
    await _frames(tester, 20);
    expect(find.byType(SellerAnswerButtons), findsNothing);
    expect(find.byType(SellerBottomPanel), findsNothing);
    expect(find.text(l.sellerWorkOrderMissingTitle), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing, reason: 'no error snack for a closed order');
  });

  group('to\'langan, boshlanmagan', () {
    testWidgets('"Ishni boshlash": pastki oynada tasdiq, so\'rov va muddat xabari', (tester) async {
      final due = DateTime.now().toUtc().add(const Duration(days: 1));
      final api = FakeWorkApi({
        'GET /marketplace/me/orders/mo-1': (_, _) => _paid,
        'POST /marketplace/orders/mo-1/start': (_, _) => {'expected_completed_at': due.toIso8601String()},
      });
      final l = await _pumpOrder(tester, api);
      await tester.tap(_inBar(l.sellerWorkStartTitle));
      await _frames(tester);
      expect(find.text(l.sellerWorkStartConfirmTitle), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      // Tasdiq oynasi (matnsiz) — sudrab yopiladi: tutqich bor, yopilsa so'rov ketmaydi.
      final handle = find.byKey(const ValueKey('sheet-handle'));
      expect(handle, findsOneWidget);
      await tester.dragFrom(tester.getCenter(handle), const Offset(0, 700));
      await _frames(tester);
      expect(find.text(l.sellerWorkStartConfirmTitle), findsNothing);
      expect(api.count('POST /marketplace/orders/mo-1/start'), 0);
      await tester.tap(_inBar(l.sellerWorkStartTitle));
      await _frames(tester);
      await tester.tap(find.text(l.sellerWorkStartConfirm));
      await _frames(tester);
      expect(api.count('POST /marketplace/orders/mo-1/start'), 1);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('403 — "Ishni boshlash" yashiriladi', (tester) async {
      final api = FakeWorkApi({
        'GET /marketplace/me/orders/mo-1': (_, _) => _paid,
        'POST /marketplace/orders/mo-1/start': (_, _) => throw ApiError.fromResponse(403, {'detail': "Ruxsat yo'q"}),
      });
      final l = await _pumpOrder(tester, api);
      await tester.tap(_inBar(l.sellerWorkStartTitle));
      await _frames(tester);
      await tester.tap(find.text(l.sellerWorkStartConfirm));
      await _frames(tester);
      expect(find.byType(SellerBottomPanel), findsNothing);
      expect(find.descendant(of: find.byType(SnackBar), matching: find.text("Ruxsat yo'q")), findsOneWidget);
    });
  });

  group('ish jarayonida', () {
    testWidgets('majburiy band qolsa "Natijani topshirish" nofaol va sababi yozilgan', (tester) async {
      final api = FakeWorkApi({
        'GET /marketplace/me/orders/mo-1': (_, _) => _working(),
        'GET /marketplace/orders/mo-1/checklist': (_, _) => const {
          'items': [
            {'id': 'i1', 'title': "Shartnomani o'qish", 'required': true, 'status': 'done'},
            {'id': 'i2', 'title': 'Xulosa yozish', 'required': true},
          ],
        },
      });
      final l = await _pumpOrder(tester, api);
      final deliver = find.descendant(
        of: find.byType(SellerBottomPanel),
        matching: find.widgetWithText(WideButton, l.sellerOrdersDeliverAction),
      );
      expect(deliver, findsOneWidget);
      expect(tester.widget<WideButton>(deliver).onPressed, isNull);
      expect(_inBar(l.sellerWorkDeliverLeft(1)), findsOneWidget);
      // Nazorat ro'yxati ish jarayonida ochiq turadi.
      expect(find.text('Xulosa yozish'), findsOneWidget);
    });

    testWidgets('majburiy band qolmasa — topshirish oynasi ochiladi', (tester) async {
      final api = FakeWorkApi({'GET /marketplace/me/orders/mo-1': (_, _) => _working()});
      final l = await _pumpOrder(tester, api);
      await tester.tap(_inBar(l.sellerOrdersDeliverAction));
      await _frames(tester);
      expect(find.byType(CompleteOrderSheet), findsOneWidget);
    });

    testWidgets('bekor qilishni so\'rash: sabab kamida 3 belgi; so\'rov allaqachon ochiq (409) — muvaffaqiyat', (
      tester,
    ) async {
      final api = FakeWorkApi({
        'GET /marketplace/me/orders/mo-1': (_, _) => _working(),
        'POST /marketplace/orders/mo-1/cancellation-review': (_, _) => throw ApiError.fromResponse(409, {
          'detail': {'code': 'cancellation_review_already_open'},
        }),
      });
      final l = await _pumpOrder(tester, api);
      final problem = find.widgetWithText(InfoCapsule, l.sellerWorkCancelProblemTitle);
      await tester.ensureVisible(problem);
      await tester.tap(find.descendant(of: problem, matching: find.byType(InkWell)).first);
      await _frames(tester, 5);
      final ask = find.widgetWithText(WideButton, l.sellerWorkCancelRequest);
      await tester.ensureVisible(ask);
      await tester.tap(ask);
      await _frames(tester);
      final sheet = find.byType(BottomSheet);
      expect(sheet, findsOneWidget);
      final submit = find.descendant(of: sheet, matching: find.text(l.sellerWorkCancelSubmit));

      await tester.enterText(find.descendant(of: sheet, matching: find.byType(TextField)), 'ab');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await _frames(tester, 4);
      expect(api.count('POST /marketplace/orders/mo-1/cancellation-review'), 0);
      expect(find.text(l.sellerWorkCancelReasonShort(3)), findsOneWidget);

      await tester.enterText(find.descendant(of: sheet, matching: find.byType(TextField)), 'Mijoz javob bermayapti');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await _frames(tester);
      expect(api.count('POST /marketplace/orders/mo-1/cancellation-review'), 1);
      expect(find.byType(BottomSheet), findsNothing);
    });
  });

  testWidgets('CompleteOrderSheet: bajarilmagan majburiy bandlar — oddiy nuqta bilan (radio tugma emas)', (
    tester,
  ) async {
    final api = FakeWorkApi({
      'GET /marketplace/me/orders/mo-1': (_, _) => const {
        'id': 'mo-1',
        'status': 'in_progress',
        'payment_status': 'paid',
        'started_at': '2026-11-12T08:00:00Z',
        'secure_chat_room_id': 'room-1',
        'complete_url': '/marketplace/orders/mo-1/complete-v2',
      },
      'GET /marketplace/orders/mo-1/checklist': (_, _) => const {
        'items': [
          {'id': 'i1', 'title': "Shartnomani o'qish", 'required': true, 'status': 'done'},
          {'id': 'i2', 'title': 'Xulosa yozish', 'required': true},
        ],
      },
    });
    await tester.pumpWidget(appHarness(const _SheetHost(), overrides: workOverrides(api)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final sheet = find.byType(CompleteOrderSheet);
    expect(find.descendant(of: sheet, matching: find.text('Xulosa yozish')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('•')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.byIcon(AppIcons.radioOff)), findsNothing);
    // Matn yoziladi — oyna sudrab yopilmaydi (tutqich yo'q).
    expect(find.byKey(const ValueKey('sheet-handle')), findsNothing);
  });

  testWidgets('CompleteOrderSheet: yuborish paytida fon bosilishi yoki sudrash bilan yopilmaydi', (tester) async {
    final gate = Completer<void>();
    final api = FakeWorkApi({
      'GET /marketplace/me/orders/mo-1': (_, _) => const {
        'id': 'mo-1',
        'status': 'in_progress',
        'payment_status': 'paid',
        'started_at': '2026-11-12T08:00:00Z',
        'secure_chat_room_id': 'room-1',
        'complete_url': '/marketplace/orders/mo-1/complete-v2',
      },
      'POST /marketplace/orders/mo-1/complete-v2': (_, _) async {
        await gate.future;
        return const {'status': 'completed'};
      },
    });
    await tester.pumpWidget(appHarness(const _SheetHost(), overrides: workOverrides(api)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final l = AppLocalizations.of(tester.element(find.byType(CompleteOrderSheet)));

    await tester.enterText(find.widgetWithText(TextField, l.sellerWorkCompleteTextLabel), 'Xulosa tayyor');
    final submit = find.text(l.sellerWorkCompleteConfirm);
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump(const Duration(milliseconds: 100));
    expect(api.count('POST /marketplace/orders/mo-1/complete-v2'), 1);

    await tester.tapAt(const Offset(10, 10)); // fon
    await tester.pump(const Duration(milliseconds: 500));
    await tester.fling(find.byType(CompleteOrderSheet), const Offset(0, 600), 2000);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(CompleteOrderSheet), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();
    // Oyna `true` bilan yopiladi — "Natija topshirildi" oynasini buyurtma sahifasi ochadi (15-band).
    expect(find.byType(CompleteOrderSheet), findsNothing);
  });
}

/// Buyurtmani yuklab, yakunlash oynasini ochadigan sahifa.
class _SheetHost extends ConsumerWidget {
  const _SheetHost();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(sellerOrderProvider('mo-1')).value;
    return Scaffold(
      body: Center(
        child: order == null
            ? const SizedBox.shrink()
            : TextButton(onPressed: () => showCompleteOrderSheet(context, order), child: const Text('open')),
      ),
    );
  }
}
