import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/open_offer.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/offers_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/offers_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_state.dart';
import 'package:tezkor_himoya_app/features/seller/ui/requests_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_offer_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_order_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/decision_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_answer_bar.dart';

import '../../../helpers/app_harness.dart';

// Tor ekran (320 pt): "Buyurtmalar" tabi, buyurtma va taklif sahifalari
// toshib ketmaydi. (Haqiqiy shriftlar, tillar va matn kattaligi —
// `seller_orders_layout_test.dart`.)

class _Session extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u-1', 'role': 'yurist'}),
    policy: RolePolicyState(
      PolicyStatus.ready,
      RolePolicy.fromJson(const {
        'hidden_page_ids': ['urgent_jobs', 'lawyer_document_requests'],
      }),
    ),
    seller: SellerAccess.fromJson(const {'limited_access': false}),
  );
}

class _Badges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts();
}

final _deadline = DateTime.now().toUtc().add(const Duration(minutes: 20)).toIso8601String();

class _Offers extends OffersController {
  @override
  Future<OffersState> build() async => OffersState(
    items: [
      OpenOffer.fromJson({
        'id': 'o-1',
        'work_id': 'MP-20261113-0042',
        'status': 'sent_to_seller',
        'details': {
          'question': 'Ijara shartnomasini tekshirib bering, muddati uzaytirilishi kerak',
          'region': 'Toshkent viloyati',
        },
        'service': {'name': "Shartnoma ekspertizasi va xavflarni baholash (to'liq)"},
        'price': 250000,
        'acceptance_deadline_at': _deadline,
        'created_at': DateTime.now().toUtc().subtract(const Duration(minutes: 5)).toIso8601String(),
      }),
      OpenOffer.fromJson(const {
        'id': 'o-2',
        'status': 'new',
        'title': 'Oilaviy nizo',
        'details': {'budget': "300–500 ming so'm"},
      }),
    ],
  );
}

final _awaiting = <String, dynamic>{
  'id': 'mo-9',
  'work_id': 'MP-20261113-0009',
  'status': 'assigned',
  'payment_status': 'paid',
  'service_title': "Mehnat nizosi bo'yicha maslahat va da'vo arizasini tayyorlash",
  'price': 400000,
  'details': {
    'assignment_status': 'waiting_seller_response',
    'acceptance_deadline_at': _deadline,
    'client_note': "Ishdan noqonuniy bo'shatildim",
  },
  'client': {'name': 'Juda uzun ismli mijoz Abdurahmonov Abdurashid'},
};

class _Orders extends SellerOrdersController {
  @override
  Future<SellerOrdersState> build() async => SellerOrdersState(
    items: [
      SellerOrder.fromJson(_awaiting),
      SellerOrder.fromJson({
        'id': 'mo-2',
        'work_id': 'MP-20261110-0077',
        'status': 'waiting_payment',
        'payment_status': 'paid',
        'service_title': 'Shartnoma',
        'started_at': '2026-11-12T08:00:00Z',
        'client': {'name': 'Otabek Jurayev'},
        'additional_payment_request': {'id': 's', 'status': 'pending'},
      }),
    ],
    hasMore: false,
    pagedCount: 2,
  );
}

class _Order extends SellerOrderController {
  _Order(super.orderId);

  @override
  Future<SellerOrder> build() async => SellerOrder.fromJson(_awaiting);
}

Widget _app(Widget child) => appHarness(
  child,
  overrides: [
    sessionProvider.overrideWith(_Session.new),
    badgesProvider.overrideWith(_Badges.new),
    offersProvider.overrideWith(_Offers.new),
    sellerOrdersProvider.overrideWith(_Orders.new),
    sellerOrderProvider.overrideWith2(_Order.new),
  ],
);

/// Sanoqlar har soniyada yangilanadi — pumpAndSettle o'rniga kadrlar.
Future<void> _frames(WidgetTester tester, [int n = 6]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('Tor ekran (320): "Buyurtmalar" — yangi va faol buyurtmalar toshib ketmaydi', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(const RequestsScreen()));
    await _frames(tester);
    final l = AppLocalizations.of(tester.element(find.byType(RequestsScreen)));
    expect(find.byType(DecisionCard), findsNWidgets(3));
    expect(tester.takeException(), isNull);

    await tester.tap(find.text(l.sellerWorkStageActive));
    await _frames(tester);
    // Qo'shimcha to'lov kutilayotgan ish — to'xtatilgan.
    // 2026-11-28: holat — qator ichida ("Mijoz · Ish to'xtatilgan").
    expect(find.textContaining(l.sellerOrdersPausedTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tor ekran (320): biriktirilgan buyurtmaga javob paneli', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(const SellerOrderScreen(orderId: 'mo-9')));
    await _frames(tester);
    final l = AppLocalizations.of(tester.element(find.byType(SellerOrderScreen)));
    expect(find.byType(SellerAnswerButtons), findsOneWidget);
    expect(find.text(l.sellerWorkAccept), findsOneWidget);
    expect(find.text(l.sellerWorkDecline), findsOneWidget);
    expect(find.text(l.sellerKitAnswerNow), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tor ekran (320): taklif sahifasi (narxsiz — mijoz byudjeti)', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(const SellerOfferScreen(offerId: 'o-1')));
    await _frames(tester);
    expect(find.byType(SellerAnswerButtons), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(_app(const SellerOfferScreen(offerId: 'o-2')));
    await _frames(tester);
    expect(find.text('Oilaviy nizo'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
