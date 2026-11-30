// Buyurtmalar ko'rinishi (2026-11-20, "Tanish karta"):
//   flutter test test_preview/orders_preview_test.dart → build/previews/orders_*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/features/orders/ui/order_detail_screen.dart';
import 'package:tezkor_himoya_app/features/orders/ui/orders_screen.dart';

import 'fakes/base_fakes.dart';
import 'fakes/orders_fakes.dart';
import 'preview_harness.dart';

Future<List<Override>> _overrides({bool loading = false, bool empty = false, String lang = 'uz'}) async {
  // test_preview/ — test papkasi emas, lekin bu ham test.
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({'locale': lang});
  // Himoyalangan xotira (soxta, bo'sh).
  // ignore: invalid_use_of_visible_for_testing_member
  FlutterSecureStorage.setMockInitialValues({});
  final prefs = Prefs(await SharedPreferences.getInstance());
  return [
    ...basePreviewOverrides(),
    prefsProvider.overrideWithValue(prefs),
    ...ordersPreviewOverrides(loading: loading, empty: empty),
  ];
}

/// Joriy holatni (oyna va pastki oynalar bilan) qayta PNG qiladi — `savePreview`
/// dan keyin bosish/aylantirishdan so'ng.
Future<void> _capture(WidgetTester tester, String name) async {
  // Rasmlar (holat belgilari — IconBadge ham) haqiqiy vaqtda yechiladi; soxta vaqt surilmaydi.
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
  await tester.pump();
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byWidgetPredicate((w) => w is RepaintBoundary && w.key is GlobalKey).first,
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/previews/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

/// Daraxt yopiladi: taymerlar (muddat hisoblagichlari) to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Ro'yxatni [target] ko'ringuncha aylantirib, bosadi.
Future<void> _tapIn(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(target, 200, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _detail(
  WidgetTester tester,
  String name,
  String id, {
  Size size = const Size(393, 1500),
  String lang = 'uz',
  bool dark = false,
  double textScale = 1,
  bool loading = false,
}) async {
  await savePreview(
    tester,
    name,
    OrderDetailScreen(orderId: id),
    overrides: await _overrides(lang: lang, loading: loading),
    size: size,
    lang: lang,
    dark: dark,
    textScale: textScale,
  );
}

Future<void> _list(
  WidgetTester tester,
  String name, {
  Size size = const Size(393, 852),
  String lang = 'uz',
  bool dark = false,
  double textScale = 1,
  bool loading = false,
  bool empty = false,
}) async {
  await savePreview(
    tester,
    name,
    const OrdersScreen(),
    overrides: await _overrides(lang: lang, loading: loading, empty: empty),
    size: size,
    lang: lang,
    dark: dark,
    textScale: textScale,
  );
}

void main() {
  setUpAll(loadPreviewFonts);
  final l = lookupAppLocalizations(const Locale('uz'));

  testWidgets('orders list: cards, filter, loading, empty', (tester) async {
    await _list(tester, 'orders_list', size: const Size(393, 2900));
    await _close(tester);
    await _list(tester, 'orders_list_screen');
    await tester.tap(find.text(l.ordersTabActive));
    await tester.pumpAndSettle();
    await _capture(tester, 'orders_list_active');
    await tester.tap(find.text(l.ordersTabCompleted));
    await tester.pumpAndSettle();
    await _capture(tester, 'orders_list_completed');
    await _close(tester);
    await _list(tester, 'orders_list_loading', loading: true);
    await _close(tester);
    await _list(tester, 'orders_list_empty', empty: true);
    await _close(tester);
  });

  testWidgets('orders list: dark, languages, narrow screen, large text', (tester) async {
    await _list(tester, 'orders_list_dark', dark: true, size: const Size(393, 2900));
    await _close(tester);
    await _list(tester, 'orders_list_ru', lang: 'ru', size: const Size(393, 2900));
    await _close(tester);
    await _list(tester, 'orders_list_en', lang: 'en', size: const Size(393, 1400));
    await _close(tester);
    await _list(tester, 'orders_list_320', size: const Size(320, 3300));
    await _close(tester);
    await _list(tester, 'orders_list_text13', size: const Size(393, 3700), textScale: 1.3);
    await _close(tester);
    await _list(tester, 'orders_list_text20', textScale: 2);
    await _close(tester);
    // Kirill oxirida: `savePreview` `Intl.defaultLocale` ni test oxirigacha shu yozuvda qoldiradi.
    await _list(tester, 'orders_list_cyrl', lang: 'uz_Cyrl', size: const Size(393, 1400));
    await _close(tester);
  });

  testWidgets('order detail: in progress (capsules), a request and its cancel sheet, awaiting', (tester) async {
    await _detail(tester, 'orders_detail_progress', ordersPreviewOrderId, size: const Size(393, 1250));
    await _close(tester);
    // Kapsulalar ochiq (tafsilotlar, "Muammo bormi?").
    await _detail(tester, 'orders_detail_progress_full', ordersPreviewOrderId, size: const Size(393, 2300));
    for (final row in [l.ordersRowDetails, l.ordersReviewProblemTitle]) {
      await _tapIn(tester, find.descendant(of: find.byType(InfoCapsule), matching: find.text(row)));
    }
    await tester.scrollUntilVisible(
      find.text(l.ordersReviewProblemTitle),
      -400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await _capture(tester, 'orders_detail_capsules');
    await _close(tester);
    await _detail(tester, 'orders_detail_request', ordersPreviewRequestOrderId, size: const Size(393, 1000));
    await _tapIn(tester, find.text(l.ordersReviewProblemTitle));
    await _tapIn(tester, find.widgetWithText(OutlinedButton, l.ordersCancel));
    await _capture(tester, 'orders_detail_cancel_sheet');
    await _close(tester);
    await _detail(tester, 'orders_detail_awaiting', ordersPreviewAwaitingOrderId, size: const Size(393, 1000));
    await _close(tester);
  });

  testWidgets('order detail: completed, rated, resolution and its sheet, cancelled, loading', (tester) async {
    await _detail(tester, 'orders_detail_done', ordersPreviewDoneOrderId, size: const Size(393, 2300));
    await _close(tester);
    await _detail(tester, 'orders_detail_rated', ordersPreviewRatedOrderId, size: const Size(393, 1100));
    await _close(tester);
    await _detail(tester, 'orders_detail_resolution', ordersPreviewResolutionOrderId, size: const Size(393, 1500));
    await tester.tap(find.text(l.ordersResolutionChoiceReassign));
    await tester.pumpAndSettle();
    await _capture(tester, 'orders_detail_resolution_sheet');
    await _close(tester);
    await _detail(tester, 'orders_detail_cancelled', ordersPreviewCancelledOrderId, size: const Size(393, 1000));
    await _close(tester);
    await _detail(tester, 'orders_detail_loading', ordersPreviewOrderId, loading: true, size: const Size(393, 852));
    await _close(tester);
  });

  testWidgets('order detail: dark, languages, narrow screen, large text', (tester) async {
    await _detail(tester, 'orders_detail_dark', ordersPreviewOrderId, dark: true, size: const Size(393, 1250));
    await _close(tester);
    await _detail(
      tester,
      'orders_detail_awaiting_dark',
      ordersPreviewAwaitingOrderId,
      dark: true,
      size: const Size(393, 1000),
    );
    await _close(tester);
    await _detail(tester, 'orders_detail_ru', ordersPreviewOrderId, lang: 'ru', size: const Size(393, 1300));
    await _close(tester);
    await _detail(tester, 'orders_detail_320', ordersPreviewOrderId, size: const Size(320, 1500));
    await _close(tester);
    await _detail(tester, 'orders_detail_text20', ordersPreviewOrderId, textScale: 2, size: const Size(393, 852));
    await _close(tester);
    // Kirill oxirida (yuqoridagi izohga qarang).
    await _detail(
      tester,
      'orders_detail_cyrl',
      ordersPreviewAwaitingOrderId,
      lang: 'uz_Cyrl',
      size: const Size(393, 1000),
    );
    await _close(tester);
  });
  // Holat bir marta (2026-11-20 tanqidi): holatning o'z bo'limi bo'lsa, ish kartasida holat qatori yo'q.
  testWidgets('order detail: review, paused, operator-closed, delivered; 430 pt', (tester) async {
    await _detail(tester, 'orders_detail_review', ordersPreviewReviewOrderId, size: const Size(393, 1250));
    await _close(tester);
    await _detail(tester, 'orders_detail_paused', ordersPreviewPausedOrderId, size: const Size(393, 1300));
    await _close(tester);
    await _detail(tester, 'orders_detail_closed', ordersPreviewClosedOrderId, size: const Size(393, 1250));
    await _close(tester);
    await _detail(tester, 'orders_detail_delivered', ordersPreviewDeliveredOrderId, size: const Size(393, 1100));
    await _close(tester);
    await _detail(tester, 'orders_detail_430', ordersPreviewOrderId, size: const Size(430, 1250));
    await _close(tester);
    await _list(tester, 'orders_list_430', size: const Size(430, 2700));
    await _close(tester);
    // Past baho: izoh maydoni (yorliq qisqa, "ixtiyoriy" — ostida), ruscha, tor ekran, katta matn.
    await _detail(
      tester,
      'orders_detail_rate_low_ru_320',
      ordersPreviewDoneOrderId,
      lang: 'ru',
      textScale: 1.3,
      size: const Size(320, 1400),
    );
    final lru = lookupAppLocalizations(const Locale('ru'));
    await _tapIn(tester, find.byTooltip('${lru.ordersRatingStar(1)} — ${lru.ordersRatingLabel1}'));
    await _capture(tester, 'orders_detail_rate_low_ru_320');
    await _close(tester);
  });
}
