import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_case.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_order_row.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/process_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_state.dart';
import 'package:tezkor_himoya_app/features/seller/ui/requests_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_offer_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/decision_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_answer_bar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_empty_card.dart';

import '../../../helpers/app_harness.dart';
import 'work_fakes.dart';

// "Buyurtmalar" tabi (2026-11-21, v3 "A"): bitta qator kapsula filtr — "Yangi"
// (javob kutayotgan biriktirishlar va takliflar, bitta navbat), "Faol" va
// "Yakunlangan"; taklif sahifasidagi javob (tasdiq oynasi, rad etish sababi).

/// Sanoqlar har soniyada yangilanadi — pumpAndSettle o'rniga kadrlar.
Future<void> _frames(WidgetTester tester, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

String _in(Duration d) => DateTime.now().toUtc().add(d).toIso8601String();

/// Taklif (`GET /orders`): marketplace emas — taklif sahifasi.
Map<String, dynamic> _offer(String id, Duration left) => {
  'id': id,
  'status': 'new',
  'details': {'question': 'Savol $id', 'region': 'Toshkent'},
  'service': {'name': 'Xizmat $id'},
  'price': 200000,
  'acceptance_deadline_at': _in(left),
  'created_at': _in(const Duration(minutes: -5)),
};

/// Sizga biriktirilgan, javob kutayotgan marketplace buyurtmasi.
Map<String, dynamic> _assigned(String id, Duration left) => {
  'id': id,
  'work_id': 'MP-20261121-${id.hashCode.abs() % 9000 + 1000}',
  'status': 'assigned',
  'payment_status': 'paid',
  'service_title': 'Biriktirish $id',
  'client': {'name': 'Mijoz $id'},
  'details': {'assignment_status': 'waiting_seller_response', 'acceptance_deadline_at': _in(left)},
};

final _rows = <Map<String, dynamic>>[
  _assigned('mo-new', const Duration(minutes: 5)),
  {
    'id': 'mo-active',
    'work_id': 'MP-20261112-0418',
    'status': 'in_progress',
    'payment_status': 'paid',
    'service_title': 'Faol ish',
    'client': {'name': 'Karimova Dilnoza'},
    'started_at': _in(const Duration(days: -1)),
    'expected_completed_at': _in(const Duration(days: 2)),
    'secure_chat_room_id': 'room-1',
    'can_start_chat': true,
  },
  {'id': 'mo-pay', 'status': 'pending_payment', 'payment_status': 'pending', 'service_title': 'Rasmiylashtirilmoqda'},
  {
    'id': 'mo-paid',
    'status': 'paid',
    'payment_status': 'paid',
    'service_title': 'Boshlanmagan ish',
    'can_start': true,
    'start_url': '/marketplace/orders/mo-paid/start',
  },
  {'id': 'mo-done', 'status': 'completed', 'service_title': 'Tugagan ish'},
  {'id': 'mo-cancel', 'status': 'cancelled', 'service_title': 'Bekor ish'},
];

class _Orders extends SellerOrdersController {
  _Orders(this.rows);

  final List<Map<String, dynamic>> rows;

  @override
  Future<SellerOrdersState> build() async => SellerOrdersState(
    items: [for (final r in rows) SellerOrder.fromJson(r)],
    hasMore: false,
    pagedCount: rows.length,
  );
}

/// Tasdiqlanmagan advokat (cheklangan kabinet).
class _LimitedSession extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u-adv', 'role': 'advokat'}),
    policy: RolePolicyState(PolicyStatus.ready, RolePolicy.fromJson(const {'hidden_page_ids': []})),
    seller: SellerAccess.fromJson(const {'limited_access': true}),
  );
}

Future<AppLocalizations> _pumpTab(WidgetTester tester, FakeWorkApi api, {List<Map<String, dynamic>>? rows}) async {
  await tester.binding.setSurfaceSize(const Size(400, 3200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    appHarness(
      const RequestsScreen(),
      overrides: [...workOverrides(api), sellerOrdersProvider.overrideWith(() => _Orders(rows ?? _rows))],
    ),
  );
  await _frames(tester);
  return AppLocalizations.of(tester.element(find.byType(RequestsScreen)));
}

List<CapsuleFilter<SellerOrdersFilter>> _filters(WidgetTester tester) =>
    tester.widget<CapsuleFilterBar<SellerOrdersFilter>>(find.byType(CapsuleFilterBar<SellerOrdersFilter>)).items;

void main() {
  testWidgets('"Yangi": biriktirish va takliflar bitta navbatda, muddat tartibida; '
      'hujjat va Tezkor so\'rovlari so\'ralmaydi', (tester) async {
    final api = FakeWorkApi({
      'GET /orders': (_, _) => {
        'orders': [_offer('o-1', const Duration(minutes: 20)), _offer('o-2', const Duration(minutes: 10))],
      },
    });
    final l = await _pumpTab(tester, api);

    final ids = tester.widgetList<DecisionCard>(find.byType(DecisionCard)).map((c) => c.item.id).toList();
    expect(ids, ['mo-new', 'o-2', 'o-1']);
    expect(_filters(tester).map((f) => f.label), [
      l.commonAll,
      l.sellerWorkStageNew,
      l.sellerWorkStageActive,
      l.sellerWorkStageCompleted,
    ]);
    // Hammasi; yangi — javob kutayotganlar; faol — ochiq va javob kutmayotganlar; yakunlangan — bajarilgan va bekor.
    // 2026-11-27: son faqat "Yangi"da (javob kutayotganlar).
    expect(_filters(tester).map((f) => f.count), [null, 3, null, null]);
    expect(api.calls.where((c) => c.contains('urgent') || c.contains('document')), isEmpty);
    // Mijoz to'lovini kutayotgan buyurtma yangi buyurtmalarga kirmaydi.
    expect(ids, isNot(contains('mo-pay')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('2026-11-24: kirishda «Hammasi» — javob kutayotganlar, faol va yakunlanganlar bitta ro\'yxatda', (
    tester,
  ) async {
    final l = await _pumpTab(
      tester,
      FakeWorkApi({
        'GET /orders': (_, _) => {
          'orders': [_offer('o-1', const Duration(minutes: 20))],
        },
      }),
    );
    expect(
      tester.widget<CapsuleFilterBar<SellerOrdersFilter>>(find.byType(CapsuleFilterBar<SellerOrdersFilter>)).value,
      SellerOrdersFilter.all,
      reason: 'avtomatik filtr yo\'q',
    );
    expect(find.byType(FilterSwitcher), findsOneWidget);
    final decisions = tester.widgetList<DecisionCard>(find.byType(DecisionCard)).map((c) => c.item.id).toList();
    expect(decisions, ['mo-new', 'o-1']);
    final active = _listed(tester).where((c) => _activeKinds.contains(c.kind)).map((c) => c.order.id).toList();
    expect(active, ['mo-paid', 'mo-active'], reason: 'rasmiylashtirilayotgani ro\'yxatda yo\'q');
    final done = _listed(tester).where((c) => !_activeKinds.contains(c.kind)).map((c) => c.order.id);
    expect(done, ['mo-done', 'mo-cancel']);
    // Guruhlar tartibi: Yangi → Faol → Yakunlangan (ichida "Bekor qilinganlar").
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('${l.sellerWorkStageNew}\u00A0· 2'), lessThan(top('${l.sellerWorkStageActive}\u00A0· 2')));
    expect(top('${l.sellerWorkStageActive}\u00A0· 2'), lessThan(top('${l.sellerWorkStageCompleted}\u00A0· 2')));
    expect(top('${l.sellerWorkStageCompleted}\u00A0· 2'), lessThan(top('${l.aiWorkCancelledGroup}\u00A0· 1')));
    expect(
      tester.getTopLeft(find.byType(DecisionCard).last).dy,
      lessThan(tester.getTopLeft(find.byType(SellerOrderRow).first).dy),
    );

    // Qidiruv hamma guruh bo'yicha.
    await tester.enterText(find.byType(TextField).first, 'Tugagan');
    await _frames(tester, 5);
    expect(find.byType(DecisionCard), findsNothing);
    expect(_listed(tester).where((c) => _activeKinds.contains(c.kind)), isEmpty);
    expect(_listed(tester).where((c) => !_activeKinds.contains(c.kind)).map((c) => c.order.id), ['mo-done']);
    await tester.enterText(find.byType(TextField).first, 'qwerty');
    await _frames(tester, 5);
    expect(find.byType(WorkEmptyCard), findsOneWidget);
    expect(find.text(l.aiWorkEmptyFiltered), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('"Faol": advokatdan amal kutilayotgani birinchi; "Yakunlangan": ixcham qatorlar', (tester) async {
    final l = await _pumpTab(
      tester,
      FakeWorkApi({
        'GET /orders': (_, _) => const {'orders': <Object>[]},
      }),
    );

    await tester.tap(find.text(l.sellerWorkStageActive));
    await _frames(tester, 5);
    final active = _listed(tester).where((c) => _activeKinds.contains(c.kind)).map((c) => c.order.id).toList();
    expect(active, ['mo-paid', 'mo-active'], reason: 'rasmiylashtirilayotgani ro\'yxatda yo\'q');
    // 2026-11-28: oddiy qatorlar — tugma yo'q, holat qatorda ("Ishni boshlang").
    expect(find.text(l.sellerWorkOpenChat), findsNothing);
    expect(find.textContaining(l.sellerOrdersStartTitle), findsOneWidget);
    expect(find.textContaining(l.sellerOrdersPreparingTitle), findsNothing);
    expect(find.byType(DecisionCard), findsNothing);

    await tester.tap(find.text(l.sellerWorkStageCompleted));
    await _frames(tester, 5);
    final done = _listed(tester).where((c) => !_activeKinds.contains(c.kind)).map((c) => c.order.id);
    expect(done, ['mo-done', 'mo-cancel']);
    expect(_listed(tester).where((c) => _activeKinds.contains(c.kind)), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bo\'sh "Yangi": izoh va "Xizmatlarimni ochish"', (tester) async {
    final l = await _pumpTab(
      tester,
      FakeWorkApi({
        'GET /orders': (_, _) => const {'orders': <Object>[]},
      }),
      rows: const [],
    );
    expect(find.text(l.sellerWorkOrdersEmptyTitle), findsOneWidget, reason: '«Hammasi» — hali buyurtma yo\'q');
    expect(find.text(l.sellerOrdersNewEmptyCta), findsOneWidget);
    expect(_filters(tester).map((f) => f.count), [null, 0, null, null]);
    await tester.tap(find.text(l.sellerWorkStageNew));
    await _frames(tester, 5);
    expect(find.text(l.sellerOrdersNewEmptyTitle), findsOneWidget);
    await tester.tap(find.text(l.sellerWorkStageActive));
    await _frames(tester, 5);
    expect(find.byType(WorkEmptyCard), findsOneWidget, reason: 'bo\'sh filtr — glifli karta');
    expect(find.text(l.sellerOrdersActiveEmpty), findsOneWidget);
  });

  testWidgets('tasdiqlanmagan hisob: buyurtmalar yopiq, tasdiq yo\'li, hech narsa so\'ralmaydi', (tester) async {
    final api = FakeWorkApi({});
    await tester.pumpWidget(
      appHarness(const RequestsScreen(), overrides: workOverrides(api, session: _LimitedSession.new)),
    );
    await _frames(tester);
    final l = AppLocalizations.of(tester.element(find.byType(RequestsScreen)));
    expect(find.text(l.sellerV3KitLockOrdersTitle), findsOneWidget);
    expect(find.text(l.sellerKitMenuVerify), findsOneWidget);
    expect(find.byType(CapsuleFilterBar<SellerOrdersFilter>), findsNothing);
    expect(api.calls, isEmpty);
  });

  group('taklif sahifasi', () {
    testWidgets('qabul qilish tasdiq oynasidan keyin yuboriladi; "Orqaga" — so\'rov yo\'q', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final api = FakeWorkApi({
        'GET /orders': (_, _) => {
          'orders': [
            {..._offer('o-1', const Duration(minutes: 20)), 'source': 'marketplace'},
          ],
        },
        'POST /orders/o-1/accept': (_, _) => const <String, dynamic>{},
      });
      await tester.pumpWidget(appHarness(const SellerOfferScreen(offerId: 'o-1'), overrides: workOverrides(api)));
      await _frames(tester);
      final l = AppLocalizations.of(tester.element(find.byType(SellerOfferScreen)));
      final bar = find.byType(SellerAnswerButtons);
      expect(bar, findsOneWidget);

      await tester.tap(find.descendant(of: bar, matching: find.text(l.sellerWorkAccept)));
      await _frames(tester);
      expect(find.text(l.sellerWorkAcceptConfirmTitle), findsOneWidget);
      await tester.tap(find.text(l.commonBack));
      await _frames(tester);
      expect(api.count('POST /orders/o-1/accept'), 0);

      await tester.tap(find.descendant(of: bar, matching: find.text(l.sellerWorkAccept)));
      await _frames(tester);
      await tester.tap(find.text(l.sellerWorkAcceptConfirmYes));
      await _frames(tester);
      expect(api.count('POST /orders/o-1/accept'), 1);
      // Natija: muvaffaqiyat belgisi va "Buyurtmani ochish"; pastdagi tugmalar yo'qoladi.
      expect(find.byType(ProcessBadge), findsOneWidget);
      expect(find.text(l.sellerWorkOpenOrder), findsOneWidget);
      expect(find.byType(SellerAnswerButtons), findsNothing);
    });

    testWidgets('rad etish: "Boshqa" sababida izohsiz yuborilmaydi, izoh bilan — yuboriladi', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final api = FakeWorkApi({
        'GET /orders': (_, _) => {
          'orders': [_offer('o-1', const Duration(minutes: 20))],
        },
        'POST /orders/o-1/decline': (_, _) => const <String, dynamic>{},
      });
      await tester.pumpWidget(appHarness(const SellerOfferScreen(offerId: 'o-1'), overrides: workOverrides(api)));
      await _frames(tester);
      final l = AppLocalizations.of(tester.element(find.byType(SellerOfferScreen)));

      await tester.tap(find.descendant(of: find.byType(SellerAnswerButtons), matching: find.text(l.sellerWorkDecline)));
      await _frames(tester);
      final sheet = find.byType(BottomSheet);
      expect(sheet, findsOneWidget);
      await tester.tap(find.descendant(of: sheet, matching: find.text(l.sellerWorkReasonOther)));
      await _frames(tester, 4);
      final submit = find.descendant(of: sheet, matching: find.widgetWithText(FilledButton, l.sellerWorkDecline));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await _frames(tester, 4);
      expect(api.count('POST /orders/o-1/decline'), 0);
      expect(find.text(l.sellerKitDeclineNoteNeeded), findsOneWidget);

      await tester.enterText(find.descendant(of: sheet, matching: find.byType(TextField)), 'Boshqa ishim bor');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await _frames(tester);
      expect(api.count('POST /orders/o-1/decline'), 1);
      expect(api.bodies['POST /orders/o-1/decline'], containsPair('reason_code', 'other'));
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text(l.sellerWorkDeclined), findsWidgets);
      expect(find.byType(SellerAnswerButtons), findsNothing);
    });
  });

  group('2026-11-23: search, cancelled group and the queue TH AI', () {
    testWidgets('search by service, ISH number or client — in "Yangi", "Faol" and "Yakunlangan"', (tester) async {
      final api = FakeWorkApi({
        'GET /orders': (_, _) => const {'items': []},
      });
      final l = await _pumpTab(tester, api);
      await tester.ensureVisible(
        find.descendant(
          of: find.byType(CapsuleFilterBar<SellerOrdersFilter>),
          matching: find.text(l.sellerWorkStageNew),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(
        find.descendant(
          of: find.byType(CapsuleFilterBar<SellerOrdersFilter>),
          matching: find.text(l.sellerWorkStageNew),
        ),
      );
      await _frames(tester, 6);
      expect(find.byType(DecisionCard), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'karimova');
      await _frames(tester, 4);
      expect(find.byType(DecisionCard), findsNothing);
      expect(find.text(l.aiWorkEmptyFiltered), findsOneWidget);
      await tester.ensureVisible(
        find.descendant(
          of: find.byType(CapsuleFilterBar<SellerOrdersFilter>),
          matching: find.text(l.sellerWorkStageActive),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(
        find.descendant(
          of: find.byType(CapsuleFilterBar<SellerOrdersFilter>),
          matching: find.text(l.sellerWorkStageActive),
        ),
      );
      await _frames(tester, 6);
      expect(find.byType(SellerOrderRow), findsOneWidget);
      expect(find.text('Faol ish'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'MP-20261112-0418');
      await _frames(tester, 4);
      expect(find.text('Faol ish'), findsOneWidget, reason: 'by the ISH number');
      await tester.enterText(find.byType(TextField).first, 'yoq');
      await _frames(tester, 4);
      expect(_listed(tester).where((c) => _activeKinds.contains(c.kind)), isEmpty);
      expect(find.text(l.aiWorkEmptyFiltered), findsOneWidget);
    });

    testWidgets('"Yakunlangan": completed first, then "Bekor qilinganlar · N" as its own group', (tester) async {
      final l = await _pumpTab(
        tester,
        FakeWorkApi({
          'GET /orders': (_, _) => const {'items': []},
        }),
      );
      await tester.ensureVisible(
        find.descendant(
          of: find.byType(CapsuleFilterBar<SellerOrdersFilter>),
          matching: find.text(l.sellerWorkStageCompleted),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(
        find.descendant(
          of: find.byType(CapsuleFilterBar<SellerOrdersFilter>),
          matching: find.text(l.sellerWorkStageCompleted),
        ),
      );
      await _frames(tester, 6);
      expect(find.byType(SellerOrderRow), findsNWidgets(2));
      final head = find.text('${l.aiWorkCancelledGroup}\u00A0· 1');
      expect(head, findsOneWidget);
      // Bekor qilingan — sarlavhadan keyin, yakunlangan — undan oldin.
      final y = tester.getTopLeft(head).dy;
      expect(tester.getTopLeft(find.text('Tugagan ish')).dy, lessThan(y));
      expect(tester.getTopLeft(find.text('Bekor ish')).dy, greaterThan(y));
    });

    testWidgets('the app bar has "TH AI: review the queue"', (tester) async {
      final l = await _pumpTab(
        tester,
        FakeWorkApi({
          'GET /orders': (_, _) => const {'items': []},
        }),
      );
      expect(find.byTooltip(l.aiWorkQueueAi), findsOneWidget);
    });
  });
}

/// Ro'yxatdagi qatorlar (2026-11-28: faol va yakunlanganlar — [SellerOrderRow]).
List<SellerOrderCase> _listed(WidgetTester tester) =>
    tester.widgetList<SellerOrderRow>(find.byType(SellerOrderRow)).map((r) => r.c).toList();

/// Faol ish turlari (yakunlangan va bekor qilinganlardan tashqari).
const _activeKinds = {
  SellerOrderKind.awaiting,
  SellerOrderKind.preparing,
  SellerOrderKind.start,
  SellerOrderKind.working,
  SellerOrderKind.paused,
  SellerOrderKind.review,
  SellerOrderKind.resolving,
};
