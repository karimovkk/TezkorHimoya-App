// Saidbek aka (GM) tasklari, 2026-11-23 — OLDIN / KEYIN rasmlari, iPhone 11 Pro
// o'lchamida (375 × 812 pt, xavfsiz hudud tepada 44, pastda 34):
//
// - A1: mijoz mutaxassisni o'zi tanlagan (Bekzod Yusupov), rasmiylashtirilgan,
//   qabul kutilayotgan buyurtma. Backend `waiting_replacement_acceptance: true`
//   qo'ygan, lekin almashtirish tarixi (`reassignment_history`) bo'sh — skrinshot
//   (27168–27170) bilan mos keladigan javob. Qo'shimcha: haqiqiy almashtirish
//   (tarixda avvalgi mutaxassis bor) — u yerda "boshqa mutaxassisga topshirildi" qoladi.
//
//   flutter test test_preview/gm_tasks_a1_b6_preview_test.dart --dart-define=GM_TAG=before
//   → build/previews/gm_a1_b6/A1_<tag>*.png
//
// Tarmoq yo'q: buyurtmalar soxta ombordan.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/data/orders_repository.dart';
import 'package:tezkor_himoya_app/features/orders/ui/order_detail_screen.dart';
import 'package:tezkor_himoya_app/features/orders/ui/orders_screen.dart';

import 'fakes/base_fakes.dart';
import 'fakes/orders_fakes.dart';
import 'preview_harness.dart';

/// Rasm nomidagi belgi: `before` yoki `after`.
const _tag = String.fromEnvironment('GM_TAG', defaultValue: 'after');

/// iPhone 11 Pro.
const _phone = Size(375, 812);

const _chosenId = 'ord-gm-a1';
const _handoverId = 'ord-gm-a1-handover';

/// Skrinshotdagi buyurtma: mijoz Bekzod Yusupovni o'zi tanlagan, buyurtma
/// rasmiylashtirilgan, mutaxassis javobi kutilmoqda (≈ 28 daqiqa qolgan). [handover] — call-markaz
/// haqiqatan boshqa mutaxassisga o'tkazgan (tarixda avvalgi mutaxassis bor).
Map<String, dynamic> _order(DateTime now, {bool handover = false}) {
  String at(Duration d) => now.add(d).toIso8601String();
  return {
    'id': handover ? _handoverId : _chosenId,
    'work_id': 'ADV-YI4F4',
    'status': 'sent_to_seller',
    'payment_status': 'paid',
    'service_title': "O'zbekiston fuqaroligini olish yoki tiklash",
    'lawyer': {'id': 'u-bekzod', 'name': 'Bekzod Yusupov'},
    'lawyer_user_id': 'u-bekzod',
    'lawyer_name': 'Bekzod Yusupov',
    'waiting_replacement_acceptance': true,
    'reassignment_history': [
      if (handover)
        {
          'id': 'ra-1',
          'status': 'waiting_seller_response',
          'previous_seller': {'id': 'u-old', 'name': 'Avvalgi Advokat'},
          'new_seller': null,
          'client_visible_reason': 'Avvalgi mutaxassis buyurtmani qabul qila olmadi',
          'reassigned_at': at(const Duration(minutes: -2)),
          'acceptance_deadline_at': at(const Duration(minutes: 27, seconds: 58)),
        },
    ],
    'client_status_message': handover
        ? "Call-markaz so'rovingizni ko'rib chiqmoqda."
        : 'Mutaxassisga qabul qilish so‘rovi yuborildi.',
    'created_at': at(const Duration(minutes: -3)),
    'details': {
      'assignment_status': 'waiting_seller_response',
      'acceptance_deadline_at': at(const Duration(minutes: 27, seconds: 58)),
      'seller_response_minutes': 30,
      'preferred_channel': 'audio',
      'contact_speed': 'today',
    },
  };
}

/// Faqat GM buyurtmalari (ro'yxatda — tanlangan mutaxassisli buyurtma).
class _GmOrdersRepository extends PreviewOrdersRepository {
  final _now = DateTime.now().toUtc();

  @override
  Future<OrdersPage> list({required int offset, int limit = OrdersRepository.pageSize}) async {
    final items = offset > 0 ? <MarketOrder>[] : [MarketOrder.fromJson(_order(_now))];
    return (items: items, total: items.length, hasMore: false);
  }

  @override
  Future<MarketOrder?> detail(String id) async => switch (id) {
    _chosenId => MarketOrder.fromJson(_order(_now)),
    _handoverId => MarketOrder.fromJson(_order(_now, handover: true)),
    _ => null,
  };
}

Future<List<Override>> _orderOverrides(String lang) async {
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({'locale': lang});
  // ignore: invalid_use_of_visible_for_testing_member
  FlutterSecureStorage.setMockInitialValues({});
  final prefs = Prefs(await SharedPreferences.getInstance());
  return [
    ...basePreviewOverrides(),
    prefsProvider.overrideWithValue(prefs),
    ordersRepositoryProvider.overrideWithValue(_GmOrdersRepository()),
  ];
}

/// iPhone 11 Pro xavfsiz hududi (notch 44, uy chizig'i 34).
void _insets(WidgetTester tester) {
  const insets = FakeViewPadding(top: 44 * 3, bottom: 34 * 3);
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
}

/// Sahifa boshqa sahifa ustida ochilgan ("orqaga" ko'rinadi), ilovadagidek.
Future<void> _page(
  WidgetTester tester,
  String name,
  Widget page, {
  required List<Override> overrides,
  String lang = 'uz',
  double textScale = 1,
  Size size = _phone,
}) async {
  _insets(tester);
  final router = GoRouter(
    initialLocation: '/page',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(),
        routes: [
          GoRoute(
            path: 'page',
            builder: (context, _) =>
                MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: page),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await savePreview(
    tester,
    'gm_a1_b6/$name',
    const SizedBox(),
    router: router,
    overrides: overrides,
    lang: lang,
    size: size,
    textScale: textScale,
  );
  expect(tester.takeException(), isNull);
}

/// Joriy kadrni qayta PNG qiladi.
Future<void> _capture(WidgetTester tester, String name) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
  await tester.pump();
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byWidgetPredicate((w) => w is RepaintBoundary && w.key is GlobalKey).first,
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/previews/gm_a1_b6/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('A1: chosen specialist awaiting acceptance — top, x1.3, x2, history, list', (tester) async {
    await _page(
      tester,
      'A1_$_tag',
      const OrderDetailScreen(orderId: _chosenId),
      overrides: await _orderOverrides('uz'),
    );
    // "Jarayon" (2026-11-28 dan sahifa tepasida, vaqtlari bilan): hozirgi qadam matni.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    await _capture(tester, 'A1_${_tag}_history');
    await _close(tester);
    for (final scale in [1.3, 2.0]) {
      await _page(
        tester,
        'A1_${_tag}_x$scale',
        const OrderDetailScreen(orderId: _chosenId),
        overrides: await _orderOverrides('uz'),
        textScale: scale,
      );
      await _close(tester);
    }
    await _page(tester, 'A1_${_tag}_list', const OrdersScreen(), overrides: await _orderOverrides('uz'));
    await _close(tester);
  });

  testWidgets('A1: real handover, ru, en, 320 and 430 pt', (tester) async {
    await _page(
      tester,
      'A1_${_tag}_reassigned',
      const OrderDetailScreen(orderId: _handoverId),
      overrides: await _orderOverrides('uz'),
    );
    await _close(tester);
    for (final lang in ['ru', 'en']) {
      await _page(
        tester,
        'A1_${_tag}_$lang',
        const OrderDetailScreen(orderId: _chosenId),
        overrides: await _orderOverrides(lang),
        lang: lang,
      );
      await _close(tester);
    }
    await _page(
      tester,
      'A1_${_tag}_320',
      const OrderDetailScreen(orderId: _chosenId),
      overrides: await _orderOverrides('uz'),
      size: const Size(320, 568),
    );
    await _close(tester);
    await _page(
      tester,
      'A1_${_tag}_430',
      const OrderDetailScreen(orderId: _chosenId),
      overrides: await _orderOverrides('uz'),
      size: const Size(430, 932),
    );
    await _close(tester);
  });
}
