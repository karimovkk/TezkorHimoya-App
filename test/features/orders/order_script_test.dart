import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/features/home/data/models/home_order.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/home_order_card.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_facts_card.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_tile.dart';

import '../../helpers/app_harness.dart';

const _cyrl = Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl');
const _latn = Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Latn');

MarketOrder _order({String service = "Ijara shartnomasini ko'rib chiqish"}) => MarketOrder.fromJson({
  'id': 'ord-1',
  'work_id': 'MP-4821',
  'status': 'in_progress',
  'payment_status': 'paid',
  'service_title': service,
  'details': {'client_note': "Shartnoma 5 bet, ertaga kerak", 'contact_speed_label': '1 soat ichida'},
  'lawyer': {'id': 'u-9', 'name': 'Aliyev Vali'},
  'created_at': '2026-11-10T09:00:00Z',
});

/// Buyurtmalar (2026-11-18): xizmat nomi va bog'lanish tezligi —
/// backend matni, ilova yozuvida; mijoz izohi, mutaxassis ismi, ish raqami
/// o'zgarmaydi. Kirilldagi katalog nomi lotin interfeysda (va inglizchada) lotin.
void main() {
  testWidgets('order tile and facts: catalog text converted, the client note and names are not', (tester) async {
    await tester.pumpWidget(
      appHarness(
        Scaffold(
          body: ListView(
            children: [
              OrderTile(order: _order(), onTap: () {}),
              OrderFactsCard(order: _order()),
            ],
          ),
        ),
        locale: _cyrl,
      ),
    );
    await tester.pump();
    expect(find.text('Ижара шартномасини кўриб чиқиш'), findsOneWidget);
    expect(find.text('1 соат ичида'), findsOneWidget);
    expect(find.text('Shartnoma 5 bet, ertaga kerak'), findsOneWidget);
    expect(find.textContaining('MP-4821'), findsWidgets);
  });

  testWidgets('new Latin alphabet in the order tile', (tester) async {
    await tester.pumpWidget(
      appHarness(
        Scaffold(
          body: OrderTile(order: _order(), onTap: () {}),
        ),
        locale: _latn,
      ),
    );
    await tester.pump();
    expect(find.text('Ijara şartnomasini körib çiqiş'), findsOneWidget);
  });

  group('home order card: a Cyrillic catalog title', () {
    final order = HomeOrder.fromJson({
      'id': 'o-1',
      'status': 'in_progress',
      'service_title': 'Ижара шартномасини текшириш',
      'lawyer_name': 'Dilnoza Rahimova',
    });

    for (final (locale, shown) in [
      (const Locale('uz'), 'Ijara shartnomasini tekshirish'),
      (const Locale('en'), 'Ijara shartnomasini tekshirish'),
      (_cyrl, 'Ижара шартномасини текшириш'),
      (_latn, 'Ijara şartnomasini tekşiriş'),
      (const Locale('ru'), 'Ижара шартномасини текшириш'),
    ]) {
      testWidgets('$locale', (tester) async {
        await tester.pumpWidget(
          appHarness(
            Scaffold(body: HomeOrderCard(order: order)),
            locale: locale,
          ),
        );
        await tester.pump(const Duration(seconds: 2));
        expect(find.text(shown), findsOneWidget);
        expect(find.text('Dilnoza Rahimova'), findsOneWidget);
      });
    }
  });
}
