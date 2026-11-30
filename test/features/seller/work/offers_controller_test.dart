import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/open_offer.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/offers_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/offers_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/offers_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/offers_state.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_offer_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_answer_bar.dart';

import '../../../helpers/app_harness.dart';
import 'work_fakes.dart';

Map<String, dynamic> _row(String id, {String status = 'sent_to_seller', String? deadline}) => {
  'id': id,
  'status': status,
  'source': 'marketplace',
  'title': 'Buyurtma $id',
  'acceptance_deadline_at': ?deadline,
};

Future<OffersController> _open(ProviderContainer c) async {
  c.listen(offersProvider, (_, _) {});
  await c.read(offersProvider.future);
  return c.read(offersProvider.notifier);
}

void main() {
  test('open(): javob muddati yaqini oldin, muddatsizlari oxirida, teng bo\'lsa server tartibi', () async {
    final api = FakeWorkApi({
      'GET /orders': (_, _) => {
        'orders': [
          _row('late', deadline: '2026-11-13T10:30:00Z'),
          _row('none-1'),
          _row('soon', deadline: '2026-11-13T10:05:00Z'),
          _row('none-2'),
          _row('paid', status: 'paid', deadline: '2026-11-13T09:00:00Z'),
        ],
      },
    });
    final open = await OffersRepository(OffersApi(api)).open();
    expect(open.map((o) => o.id), ['soon', 'late', 'none-1', 'none-2']);
  });

  test('javob berilgan taklif yangilangach ham qoladi (belgi bilan), boshqasi olgani qaytmaydi', () async {
    var rows = [
      _row('a', deadline: '2026-11-13T10:05:00Z'),
      _row('b', deadline: '2026-11-13T10:20:00Z'),
      _row('c', deadline: '2026-11-13T10:30:00Z'),
    ];
    final api = FakeWorkApi({
      'GET /orders': (_, _) => {'orders': rows},
      'POST /orders/b/accept': (_, _) => const <String, dynamic>{},
      'POST /orders/c/decline': (_, _) => const <String, dynamic>{},
      'POST /orders/a/accept': (_, _) => throw ApiError(409, message: 'Order boshqa yurist tomonidan olingan'),
    });
    final c = workContainer(api);
    final n = await _open(c);

    expect(await n.accept('b'), OfferOutcome.accepted);
    expect(await n.decline('c', reasonCode: 'busy'), OfferOutcome.declined);
    expect(await n.accept('a'), OfferOutcome.taken);

    // Server: javob berilganlar ochiq ro'yxatdan chiqdi (`accepted`/`declined`),
    // yangi taklif keldi.
    rows = [
      _row('b', status: 'accepted', deadline: '2026-11-13T10:20:00Z'),
      _row('d', deadline: '2026-11-13T10:10:00Z'),
    ];
    await n.refresh();
    final s = c.read(offersProvider).value!;
    expect(s.items.map((o) => o.id), ['d', 'b', 'c']);
    expect(s.outcomes['b'], OfferOutcome.accepted);
    expect(s.outcomes['c'], OfferOutcome.declined);
    expect(s.visible.map((o) => o.id), ['d', 'b', 'c']);
  });

  test('403: sabab ApiError sifatida saqlanadi (matn UI da tarjima qilinadi)', () async {
    final api = FakeWorkApi({
      'GET /orders': (_, _) => {
        'orders': [_row('a')],
      },
      'POST /orders/a/accept': (_, _) => throw ApiError.fromResponse(403, {'detail': "Ruxsat yo'q"}),
    });
    final c = workContainer(api);
    final n = await _open(c);
    expect(await n.accept('a'), isNull);
    expect(c.read(offersProvider).value!.forbidden['a']!.serverText, "Ruxsat yo'q");
  });

  group('SellerOfferScreen', () {
    OpenOffer offer() => OpenOffer.fromJson(_row('o-1'));

    testWidgets('qabul qilingan taklif: belgi va "Buyurtmani ochish" (yo\'qolmaydi)', (tester) async {
      final api = FakeWorkApi({});
      await tester.pumpWidget(
        appHarness(
          const SellerOfferScreen(offerId: 'o-1'),
          overrides: [
            ...workOverrides(api),
            offersProvider.overrideWith(
              () => _Offers(OffersState(items: [offer()], outcomes: const {'o-1': OfferOutcome.accepted})),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      final l = AppLocalizations.of(tester.element(find.byType(SellerOfferScreen)));
      expect(find.text(l.sellerWorkAccepted), findsOneWidget);
      expect(find.text(l.sellerWorkOpenOrder), findsOneWidget);
      expect(find.textContaining(l.sellerWorkOfferGone), findsNothing);
    });

    testWidgets('403 sababi ru tilida tarjima qilinadi', (tester) async {
      final api = FakeWorkApi({});
      await tester.pumpWidget(
        appHarness(
          const SellerOfferScreen(offerId: 'o-1'),
          locale: const Locale('ru'),
          overrides: [
            ...workOverrides(api),
            offersProvider.overrideWith(
              () => _Offers(
                OffersState(
                  items: [offer()],
                  forbidden: {
                    'o-1': ApiError.fromResponse(403, {'detail': "Ruxsat yo'q"}),
                  },
                ),
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Нет доступа.'), findsOneWidget);
      expect(find.text("Ruxsat yo'q"), findsNothing);
    });
  });

  testWidgets('taklif sahifasi: javob berilgan taklifda sanoq va javob tugmalari yo\'q, berilmaganida — bor', (
    tester,
  ) async {
    final deadline = DateTime.now().toUtc().add(const Duration(minutes: 20)).toIso8601String();
    final state = OffersState(
      items: [
        OpenOffer.fromJson(_row('a', deadline: deadline)),
        OpenOffer.fromJson(_row('b', deadline: deadline)),
      ],
      outcomes: const {'a': OfferOutcome.declined},
    );
    Future<AppLocalizations> pump(String id) async {
      await tester.pumpWidget(
        appHarness(
          SellerOfferScreen(key: ValueKey(id), offerId: id),
          overrides: [...workOverrides(FakeWorkApi({})), offersProvider.overrideWith(() => _Offers(state))],
        ),
      );
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      return AppLocalizations.of(tester.element(find.byType(SellerOfferScreen)));
    }

    final l = await pump('a');
    expect(find.text(l.sellerWorkDeclined), findsOneWidget);
    expect(find.text(l.sellerKitAnswerNow), findsNothing);
    expect(find.byType(SellerAnswerButtons), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await pump('b');
    expect(find.text(l.sellerKitAnswerNow), findsOneWidget);
    expect(find.byType(SellerAnswerButtons), findsOneWidget);
  });
}

class _Offers extends OffersController {
  _Offers(this.initial);

  final OffersState initial;

  @override
  Future<OffersState> build() async => initial;
}
