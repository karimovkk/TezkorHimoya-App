// "Jarayondagi ishlar" kartasi har bosqichda:
// flutter test test_preview/home_order_card_preview_test.dart → build/previews/order_card_*.png
//
// 2026-11-20: karta umumiy `core` bo'laklaridan (Buyurtmalar bilan bitta) va qadam bitta
// jadvaldan — to'langan, mutaxassis javobi kutilayotgan ish "Jarayonda"; haqiqiy 16 belgili
// raqam ham ko'rsatiladi (`order_card_long_*`).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/features/home/data/models/home_order.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/home_order_card.dart';

import 'preview_harness.dart';

HomeOrder _order(
  String status, {
  String lawyer = 'Dilnoza Rahimova',
  bool chat = true,
  String message = '',
  String workId = 'MP-4821',
}) => HomeOrder.fromJson({
  'id': 'o-$status',
  'work_id': workId,
  'status': status,
  'service_title': 'Ijara shartnomasini tekshirish va xulosa',
  'created_at': '2026-11-12T10:00:00Z',
  'lawyer_name': lawyer,
  'secure_chat_room_id': 'room-1',
  'can_start_chat': chat,
  'client_status_message': message,
});

Widget _cards({double textScale = 1}) => Builder(
  builder: (context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
    child: Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          HomeOrderCard(order: _order('new', lawyer: '', chat: false)),
          const SizedBox(height: 12),
          HomeOrderCard(order: _order('sent_to_seller')),
          const SizedBox(height: 12),
          HomeOrderCard(order: _order('in_progress')),
          const SizedBox(height: 12),
          HomeOrderCard(order: _order('delivered', message: 'Natija yuklandi — tekshirib, tasdiqlang.')),
        ],
      ),
    ),
  ),
);

/// Haqiqiy raqam: mutaxassis javobi kutilmoqda («Qabul») va ish jarayonda; ikkalasida 16 belgili raqam.
Widget _fix({double textScale = 1}) => Builder(
  builder: (context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
    child: Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          HomeOrderCard(order: _order('sent_to_seller', chat: false, workId: 'MP-20261114-0511')),
          const SizedBox(height: 12),
          HomeOrderCard(order: _order('in_progress', chat: false, workId: 'MP-20261114-0503')),
        ],
      ),
    ),
  ),
);

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('order card', (tester) async {
    const size = Size(393, 1180);
    await savePreview(tester, 'order_card_light', _cards(), size: size);
    await savePreview(tester, 'order_card_dark', _cards(), size: size, dark: true);
    await savePreview(tester, 'order_card_ru', _cards(), size: size, lang: 'ru');
    await savePreview(tester, 'order_card_en', _cards(), size: size, lang: 'en');
    await savePreview(tester, 'order_card_320', _cards(), size: const Size(320, 1300));
    await savePreview(tester, 'order_card_text13', _cards(textScale: 1.3), size: const Size(393, 1400));
    await savePreview(tester, 'order_card_long_393', _fix(), size: const Size(393, 640));
    await savePreview(tester, 'order_card_long_320', _fix(), size: const Size(320, 700));
    await savePreview(tester, 'order_card_long_text20', _fix(textScale: 2), size: const Size(393, 1300));
  });
}
