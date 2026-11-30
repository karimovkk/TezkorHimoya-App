import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/features/orders/ui/order_detail_screen.dart';
import 'package:tezkor_himoya_app/features/orders/ui/orders_screen.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/order_view/order_view.dart';

import 'order_test_app.dart';

final l = lookupAppLocalizations(const Locale('uz'));

/// Daraxt yopiladi: providerlar va ularning taymerlari tozalanadi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Telefon eni va uzun ekran: ro'yxatdagi hamma karta quriladi (ish kartalari baland).
void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(393 * 3, 2400 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Ro'yxat hali qurmagan vidjetgacha aylantirib (aylantirish to'xtashini
/// kutib), bosadi. [delta] manfiy — yuqoriga.
Future<void> _tapIn(WidgetTester tester, Finder f, {double delta = 150}) async {
  await tester.scrollUntilVisible(f, delta, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
  await tester.tap(f);
}

/// Saytda rasmiylashtirilishi kutilayotgan buyurtma — ilovada ko'rsatilmaydi.
Map<String, dynamic> _pending() => {
  'id': 'o1',
  'work_id': 'MP-20261101-0001',
  'status': 'pending_payment',
  'payment_status': 'pending',
  'service_title': 'Shartnoma tekshiruvi',
  'can_cancel': true,
  'cancel_url': '/marketplace/me/orders/o1/cancel',
  'created_at': '2026-11-01T10:00:00Z',
};

/// Yangi so'rov: mutaxassis tanlanmoqda, mijoz bekor qila oladi.
Map<String, dynamic> _request() => {
  'id': 'o8',
  'work_id': 'MP-20261108-0008',
  'status': 'new',
  'service_title': 'Shartnoma tekshiruvi',
  'can_cancel': true,
  'cancel_url': '/marketplace/me/orders/o8/cancel',
  'created_at': '2026-11-08T10:00:00Z',
};

Map<String, dynamic> _working() => {
  'id': 'o2',
  'work_id': 'MP-20261102-0002',
  'status': 'in_progress',
  'payment_status': 'paid',
  'service_title': 'Da\'vo arizasi',
  'lawyer': {'id': 'u-9', 'name': 'Dilshod Rahimov', 'phone': '+998901234567', 'phone_visible': true},
  'can_start_chat': true,
  'contact_unlocked': true,
  'secure_chat_room_id': 'room-2',
  'started_at': '2026-11-02T10:00:00Z',
  'can_cancel': false,
  'can_request_cancellation': true,
  'cancellation_review_url': '/marketplace/orders/o2/cancellation-review',
  'created_at': '2026-11-02T09:00:00Z',
};

Map<String, dynamic> _done({num rated = 0}) => {
  'id': 'o3',
  'status': 'completed',
  'payment_status': 'paid',
  'service_title': 'Maslahat',
  'result_text': 'Shartnoma tekshirildi, izohlar ilova qilindi.',
  'result_files': [
    {'file_name': 'xulosa.pdf', 'download_url': '/marketplace/me/orders/o3/result-files/f1'},
  ],
  'rating': rated > 0 ? {'value': rated, 'available': false} : {'available': true},
  'rating_url': '/marketplace/me/orders/o3/rating',
  'complaint': {'available': true, 'submitted': false, 'url': '/marketplace/me/orders/o3/complaint'},
  'chat_read_only': true,
  'secure_chat_room_id': 'room-3',
};

/// Bekor qilish so'rovi ko'rib chiqilmoqda (yoki qaror chiqqan); call-markaz
/// alohida muhokama xonasini ochgan.
Map<String, dynamic> _inReview({bool resolved = false}) => {
  'id': 'o4',
  'work_id': 'MP-20261104-0004',
  'status': resolved ? 'in_progress' : 'cancellation_review',
  'payment_status': 'paid',
  'service_title': 'Shartnoma tuzish',
  'can_start_chat': true,
  'contact_unlocked': true,
  'secure_chat_room_id': 'room-4',
  'started_at': '2026-11-03T10:00:00Z',
  'cancellation_review': {
    'id': 'rev-4',
    'status': resolved ? 'resolved' : 'open',
    'reason': 'Ish to\'xtab qoldi',
    'requester_role': 'client',
    if (resolved) 'resolution': {'action': 'continue', 'client_visible_reason': 'Ish davom etadi'},
    'cancellation_chat': {'room_id': 'disc-4', 'read_only': resolved},
    'service_chat_room_id': 'room-4',
    'created_at': '2026-11-04T09:00:00Z',
  },
};

/// Rasmiylashtirilgan ish qo'shimcha kelishuv kutib to'xtagan (`waiting_payment`, `started_at` yo'q).
Map<String, dynamic> _paused() => {
  'id': 'o6',
  'work_id': 'MP-20261106-0006',
  'status': 'waiting_payment',
  'payment_status': 'paid',
  'service_title': 'Talabnoma',
  'lawyer': {'id': 'u-6', 'name': 'Bekzod Toshmatov'},
  'can_start_chat': true,
  'contact_unlocked': true,
  'secure_chat_room_id': 'room-6',
  'additional_payment_request': {'id': 'ap-6', 'status': 'pending'},
  'created_at': '2026-11-06T09:00:00Z',
};

/// Rasmiylashtirilgan, mutaxassis javobi kutilmoqda (muddat [deadline]).
Map<String, dynamic> _awaiting(DateTime deadline) => {
  'id': 'o7',
  'work_id': 'MP-20261107-0007',
  'status': 'sent_to_seller',
  'payment_status': 'paid',
  'service_title': 'Maslahat',
  'lawyer': {'id': 'u-7', 'name': 'Malika Tursunova'},
  'details': {
    'assignment_status': 'waiting_seller_acceptance',
    'acceptance_deadline_at': deadline.toIso8601String(),
    'seller_response_minutes': 30,
  },
};

void main() {
  testWidgets('list: role_view=client page, stage tabs, chat shortcut and detail navigation', (tester) async {
    final api = FakeOrdersApi({
      'GET /marketplace/me/orders': (_, _) => {
        'items': [_pending(), _working(), _done()],
        'count': 3,
      },
    });
    _tall(tester);
    await tester.pumpWidget(orderTestApp(api, const OrdersScreen()));
    await tester.pumpAndSettle();

    expect(api.queries['GET /marketplace/me/orders'], {'role_view': 'client', 'limit': 20, 'offset': 0});
    // Saytda rasmiylashtirilishi kutilayotgan buyurtma ro'yxatda yo'q.
    expect(find.byType(OrderTile), findsNWidgets(2));
    expect(find.text('Shartnoma tekshiruvi'), findsNothing);
    // Tasdiqlangan ish kartasi: "Mutaxassis" yozuvi va ism (avvalgi "Mutaxassis: X" prefiksi yo'q).
    expect(find.text('Dilshod Rahimov'), findsOneWidget);
    expect(find.text('#MP-20261102-0002'), findsOneWidget);

    // "Faol" — ishdagi; yakunlangan ko'rinmaydi.
    await tester.tap(find.text(l.ordersTabActive));
    await tester.pumpAndSettle();
    expect(find.byType(OrderTile), findsOneWidget);
    expect(find.text('Da\'vo arizasi'), findsOneWidget);
    expect(find.text('Maslahat'), findsNothing);

    // "Yakunlangan" — faqat yakunlangan (bekor qilinganlar ham shu yerda).
    await tester.tap(find.text(l.ordersTabCompleted));
    await tester.pumpAndSettle();
    expect(find.byType(OrderTile), findsOneWidget);
    expect(find.text('Maslahat'), findsOneWidget);

    await tester.tap(find.text(l.ordersTabActive));
    await tester.pumpAndSettle();

    // Chat — kartaning pastidagi to'liq enli "Chatni ochish".
    await _tapIn(tester, find.text(l.ordersOpenChat));
    await tester.pumpAndSettle();
    expect(find.text('route:/c/chats/room-2'), findsOneWidget);
    await _close(tester);
  });

  // Navbat mijozda bo'lgan buyurtmalar (tanlash, baholash) filtr ichida birinchi; rasmiylashtirilmagani — yo'q.
  testWidgets('list: an order still being settled never shows; no pay action anywhere', (tester) async {
    final api = FakeOrdersApi({
      'GET /marketplace/me/orders': (_, _) => {
        'items': [_working(), _done(), _pending()],
        'count': 3,
      },
    });
    _tall(tester);
    await tester.pumpWidget(orderTestApp(api, const OrdersScreen()));
    await tester.pumpAndSettle();
    final titles = [for (final e in find.byType(OrderTile).evaluate()) (e.widget as OrderTile).order.title];
    expect(titles, ["Da'vo arizasi", 'Maslahat']);
    await _close(tester);
  });

  testWidgets('detail of an order still being settled: "not found"; nothing is posted', (tester) async {
    final api = FakeOrdersApi({
      'GET /marketplace/me/orders/o1': (_, _) => {'order': _pending()},
    });
    await tester.pumpWidget(orderTestApp(api, const OrderDetailScreen(orderId: 'o1')));
    await tester.pumpAndSettle();
    expect(find.text(l.ordersMissingTitle), findsOneWidget);
    expect(api.calls.where((c) => c.startsWith('POST')), isEmpty);
    await _close(tester);
  });

  testWidgets('detail, a new request: cancel posts the reason to cancel_url', (tester) async {
    var order = _request();
    final api = FakeOrdersApi({
      'GET /marketplace/me/orders/o8': (_, _) => {'order': order},
      'POST /marketplace/me/orders/o8/cancel': (_, _) {
        order = {...order, 'status': 'cancelled', 'can_cancel': false};
        return {'order': order};
      },
    });
    await tester.pumpWidget(orderTestApp(api, const OrderDetailScreen(orderId: 'o8')));
    await tester.pumpAndSettle();

    // "Muammo bormi?" kapsulasi ochiladi, ichida — qizil chegarali "Bekor qilish" (pastki oyna).
    await _tapIn(tester, find.text(l.ordersReviewProblemTitle));
    await tester.pumpAndSettle();
    await _tapIn(tester, find.widgetWithText(OutlinedButton, l.ordersCancel));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing, reason: 'our bottom sheet, not a Material dialog');
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text(l.ordersCancelLead), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '  Rejam o\'zgardi ');
    await tester.tap(find.text(l.ordersCancelConfirm));
    await tester.pumpAndSettle();

    expect(api.bodies['POST /marketplace/me/orders/o8/cancel'], {'reason': 'Rejam o\'zgardi'});
    expect(api.count('GET /marketplace/me/orders/o8'), 2);
    expect(find.text(l.ordersCancelledTitle), findsOneWidget);
    expect(find.text(l.ordersCancel), findsNothing);
    await _close(tester);
  });

  testWidgets('detail, in progress: chat opens the room; cancellation review needs 3+ characters', (tester) async {
    final api = FakeOrdersApi({
      'GET /marketplace/me/orders/o2': (_, _) => _working(),
      'POST /marketplace/orders/o2/cancellation-review': (_, _) => {'id': 'rev-1', 'status': 'pending'},
    });
    await tester.pumpWidget(orderTestApp(api, const OrderDetailScreen(orderId: 'o2')));
    await tester.pumpAndSettle();

    // Mijoz o'zi bekor qila olmaydi (can_cancel: false) — faqat so'rov ("Muammo bormi?" kapsulasida).
    expect(find.text(l.ordersCancel), findsNothing);
    await _tapIn(tester, find.text(l.ordersReviewProblemTitle));
    await tester.pumpAndSettle();
    await _tapIn(tester, find.widgetWithText(OutlinedButton, l.ordersReviewRequest));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'ab');
    await tester.tap(find.text(l.ordersReviewSubmit));
    await tester.pump();
    expect(find.text(l.ordersReviewReasonShort(3)), findsOneWidget);
    expect(api.count('POST /marketplace/orders/o2/cancellation-review'), 0);

    await tester.enterText(find.byType(TextField).last, 'Ish boshlanmadi');
    await tester.tap(find.text(l.ordersReviewSubmit));
    await tester.pumpAndSettle();
    expect(api.bodies['POST /marketplace/orders/o2/cancellation-review'], {'reason': 'Ish boshlanmadi'});

    // Chat — ish kartasining asosiy amali, "Muammo bormi?" dan yuqorida.
    await _tapIn(tester, find.text(l.ordersOpenChat), delta: -150);
    await tester.pumpAndSettle();
    expect(find.text('route:/c/chats/room-2'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('detail, completed: result, rating inside the window and a complaint', (tester) async {
    var rated = 0;
    final api = FakeOrdersApi({
      'GET /marketplace/me/orders/o3': (_, _) => _done(rated: rated),
      'POST /marketplace/me/orders/o3/rating': (_, _) {
        rated = 5;
        return null;
      },
      'POST /marketplace/me/orders/o3/complaint': (_, _) => null,
    });
    await tester.pumpWidget(orderTestApp(api, const OrderDetailScreen(orderId: 'o3')));
    await tester.pumpAndSettle();

    expect(find.text(l.ordersResultTitle), findsOneWidget);
    expect(find.text('xulosa.pdf'), findsOneWidget);

    final star5 = find.byTooltip('${l.ordersRatingStar(5)} — ${l.ordersRatingLabel5}');
    await _tapIn(tester, star5);
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextFormField, l.ordersRatingCommentLabel), 'Rahmat ');
    await _tapIn(tester, find.text(l.ordersRatingSubmit));
    await tester.pumpAndSettle();
    expect(api.bodies['POST /marketplace/me/orders/o3/rating'], {'rating': 5, 'comment': 'Rahmat'});
    expect(find.text(l.ordersRatingThanks), findsOneWidget);

    await _tapIn(tester, find.text(l.ordersComplaintOpen));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'Javob juda kech berildi');
    await _tapIn(tester, find.text(l.ordersComplaintSend));
    await tester.pumpAndSettle();
    expect(api.bodies['POST /marketplace/me/orders/o3/complaint'], {'reason': 'Javob juda kech berildi'});
    expect(find.text(l.ordersComplaintPending), findsOneWidget);

    // Yakunlangan buyurtma chati faqat o'qish uchun ochiladi.
    await tester.scrollUntilVisible(find.text(l.ordersViewChat), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text(l.ordersOpenChat), findsNothing);
    await _close(tester);
  });

  testWidgets('detail, cancellation review: the operator\'s discussion chat opens; once closed it is history', (
    tester,
  ) async {
    var api = FakeOrdersApi({'GET /marketplace/me/orders/o4': (_, _) => _inReview()});
    await tester.pumpWidget(orderTestApp(api, const OrderDetailScreen(orderId: 'o4')));
    await tester.pumpAndSettle();

    expect(find.text(l.ordersReviewTitle), findsOneWidget);
    // Holat bir marta: so'rov bo'limida; ish kartasida "Bekor qilish ko'rib chiqilmoqda" qatori yo'q.
    expect(find.text(l.ordersPhaseReview), findsNothing);
    expect(find.text(l.ordersReviewDiscussionText), findsOneWidget);
    await _tapIn(tester, find.text(l.ordersReviewDiscussionOpen));
    await tester.pumpAndSettle();
    expect(find.text('route:/c/chats/disc-4'), findsOneWidget);
    await _close(tester);

    // Qaror chiqdi, muhokama yopildi: qaror kartasida faqat tarix.
    api = FakeOrdersApi({'GET /marketplace/me/orders/o4': (_, _) => _inReview(resolved: true)});
    await tester.pumpWidget(orderTestApp(api, const OrderDetailScreen(orderId: 'o4')));
    await tester.pumpAndSettle();
    final history = find.text(l.ordersReviewDiscussionHistory);
    await tester.scrollUntilVisible(history, 150, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text(l.ordersReviewResolvedTitle), findsOneWidget);
    expect(find.text(l.ordersReviewDiscussionClosed), findsOneWidget);
    expect(find.text(l.ordersReviewDiscussionOpen), findsNothing);
    await _tapIn(tester, history);
    await tester.pumpAndSettle();
    expect(find.text('route:/c/chats/disc-4'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('detail: a coded 404 is "order not found"', (tester) async {
    final api = FakeOrdersApi({
      'GET /marketplace/me/orders/gone': (_, _) =>
          throw ApiError(404, message: 'Buyurtma topilmadi', code: 'order_not_found'),
    });
    await tester.pumpWidget(orderTestApp(api, const OrderDetailScreen(orderId: 'gone')));
    await tester.pumpAndSettle();
    expect(find.textContaining(l.ordersMissingTitle), findsOneWidget);
    expect(api.count('GET /marketplace/me/orders'), 0);
    // "Xizmat buyurtmalarim" — buyurtmalar tabining o'zi (qayerdan ochilgan bo'lsa ham; to'liq oqim —
    // test/features/shell/navigation_flows_test.dart).
    await tester.tap(find.text(l.ordersBackToList));
    await tester.pumpAndSettle();
    expect(find.text('route:/c/orders'), findsOneWidget);
    await _close(tester);
  });

  // Navigatsiya tekshiruvi (2026-11-18): "mutaxassis topish" tugmalari Xizmatlar tabini parametrsiz
  // ochardi — tab avval kategoriya yoki qidiruvda qolgan bo'lsa, o'sha eski holat chiqardi.
  testWidgets('empty list: "Browse services" opens the Services tab cards', (tester) async {
    final api = FakeOrdersApi({
      'GET /marketplace/me/orders': (_, _) => {'items': const <Object>[], 'count': 0},
    });
    await tester.pumpWidget(orderTestApp(api, const OrdersScreen()));
    await tester.pumpAndSettle();
    expect(find.text(l.ordersEmptyTitle), findsOneWidget);
    await tester.tap(find.text(l.ordersEmptyCta));
    await tester.pumpAndSettle();
    expect(find.text('route:/c/lawyers?view=areas'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('cancelled order: "Find another specialist" opens the list of all specialists', (tester) async {
    final api = FakeOrdersApi({
      'GET /marketplace/me/orders/o9': (_, _) => {
        'id': 'o9',
        'work_id': 'MP-20261109-0009',
        'status': 'cancelled',
        'payment_status': 'refunded',
        'service_title': 'Maslahat',
        'created_at': '2026-11-09T10:00:00Z',
      },
    });
    await tester.pumpWidget(orderTestApp(api, const OrderDetailScreen(orderId: 'o9')));
    await tester.pumpAndSettle();
    await _tapIn(tester, find.text(l.ordersCancelledFind));
    await tester.pumpAndSettle();
    expect(find.text('route:/c/lawyers?view=all'), findsOneWidget);
    await _close(tester);
  });
  testWidgets('detail, work paused on an extra agreement: one neutral "paused" line, the chat stays', (tester) async {
    final api = FakeOrdersApi({'GET /marketplace/me/orders/o6': (_, _) => _paused()});
    await tester.pumpWidget(orderTestApp(api, const OrderDetailScreen(orderId: 'o6')));
    await tester.pumpAndSettle();

    expect(find.text(l.ordersPaused), findsOneWidget);
    expect(find.text(l.ordersPausedShort), findsOneWidget);
    // Qizil yo'q (mijozning ilovadagi amali yo'q).
    final bars = tester.widgetList<StateBar>(find.byType(StateBar));
    expect(bars.where((b) => b.tone == StateBarTone.danger), isEmpty);
    expect(find.text(l.ordersOpenChat), findsOneWidget);
    await _close(tester);
  });

  testWidgets('detail, awaiting the specialist: when the response deadline passes the order is read again', (
    tester,
  ) async {
    // Muddat 1 s dan keyin; qayta o'qilgan buyurtma o'sha (o'tgan) muddat bilan keladi — yana chaqirilmaydi.
    final deadline = DateTime.now().toUtc().add(const Duration(seconds: 1));
    final api = FakeOrdersApi({'GET /marketplace/me/orders/o7': (_, _) => _awaiting(deadline)});
    await tester.pumpWidget(orderTestApp(api, const OrderDetailScreen(orderId: 'o7')));
    await tester.pump();
    await tester.pump();
    expect(api.count('GET /marketplace/me/orders/o7'), 1);
    // Haqiqiy vaqt muddatdan o'tadi, keyin soniyalik tekshiruv.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1200)));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(api.count('GET /marketplace/me/orders/o7'), 2);
    await tester.pump(const Duration(seconds: 3));
    expect(api.count('GET /marketplace/me/orders/o7'), 2, reason: 'once per deadline');
    await _close(tester);
  });

  testWidgets('detail: the bottom bar always keeps "Open chat" (2026-11-28) — also after scrolling to the end', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393 * 3, 560 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final api = FakeOrdersApi({'GET /marketplace/me/orders/o2': (_, _) => _working()});
    await tester.pumpWidget(orderTestApp(api, const OrderDetailScreen(orderId: 'o2')));
    await tester.pumpAndSettle();
    final bar = find.byType(OrderBottomBar);
    expect(find.descendant(of: bar, matching: find.text(l.ordersOpenChat)), findsOneWidget);
    expect(find.text(l.ordersOpenChat), findsOneWidget, reason: 'one chat button, in the bar only');
    await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.descendant(of: bar, matching: find.text(l.ordersOpenChat)), findsOneWidget);
    await tester.tap(find.descendant(of: bar, matching: find.text(l.ordersOpenChat)));
    await tester.pumpAndSettle();
    expect(find.text('route:/c/chats/room-2'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('detail: tapping the order number copies it', (tester) async {
    final copied = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied.add((call.arguments as Map)['text']);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final api = FakeOrdersApi({'GET /marketplace/me/orders/o2': (_, _) => _working()});
    await tester.pumpWidget(orderTestApp(api, const OrderDetailScreen(orderId: 'o2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('#MP-20261102-0002'));
    await tester.pump();
    expect(copied, ['MP-20261102-0002']);
    expect(find.text(l.commonCopied), findsOneWidget);
    await tester.pumpAndSettle();
    await _close(tester);
  });

  testWidgets('detail, opened from "Rate": the result comes first and the page scrolls to the rating', (tester) async {
    tester.view.physicalSize = const Size(393 * 3, 700 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final api = FakeOrdersApi({'GET /marketplace/me/orders/o3': (_, _) => _done()});

    await tester.pumpWidget(orderTestApp(api, const OrderDetailScreen(orderId: 'o3')));
    await tester.pumpAndSettle();
    // Natija baholashdan oldin.
    expect(
      tester.getTopLeft(find.text(l.ordersResultTitle)).dy,
      lessThan(tester.getTopLeft(find.text(l.ordersRatingTitle)).dy),
    );
    final plain = tester.state<ScrollableState>(find.byType(Scrollable).first).position.pixels;
    expect(plain, 0, reason: 'opened from the card: no scrolling');
    await _close(tester);

    await tester.pumpWidget(orderTestApp(api, const OrderDetailScreen(orderId: 'o3', focusRating: true)));
    await tester.pumpAndSettle();
    final pixels = tester.state<ScrollableState>(find.byType(Scrollable).first).position.pixels;
    expect(pixels, greaterThan(0));
    final star = find.byTooltip('${l.ordersRatingStar(5)} — ${l.ordersRatingLabel5}');
    expect(tester.getRect(star).bottom, lessThanOrEqualTo(700), reason: 'the stars are on screen');
    await _close(tester);
  });

  testWidgets('list: "Rate" opens the order focused on the rating', (tester) async {
    final api = FakeOrdersApi({
      'GET /marketplace/me/orders': (_, _) => {
        'items': [
          {
            ..._done(),
            'rating': {'available': true, 'remaining_seconds': 600},
          },
        ],
        'count': 1,
      },
    });
    _tall(tester);
    await tester.pumpWidget(orderTestApp(api, const OrdersScreen()));
    await tester.pumpAndSettle();
    // Ixcham kartadagi yagona to'liq ko'k tugma — "Baholash · 10:00 qoldi".
    final rate = find.descendant(of: find.byType(OrderTile), matching: find.byType(FilledButton));
    expect(rate, findsOneWidget);
    await tester.tap(rate);
    await tester.pumpAndSettle();
    expect(find.text('route:/c/orders/o3?focus=rate'), findsOneWidget);
    await _close(tester);
  });

  // iOS "Reduce Motion" `disableAnimations` ni yoqmaydi — faqat `reduceMotion` (Flutter 3.50).
  testWidgets('iOS Reduce Motion (reduceMotion only): cards and capsules appear and open at once', (tester) async {
    final api = FakeOrdersApi({
      'GET /marketplace/me/orders': (_, _) => {
        'items': [_working()],
        'count': 1,
      },
      'GET /marketplace/me/orders/o2': (_, _) => _working(),
    });
    Widget reduced(Widget child) => Builder(
      builder: (context) =>
          MediaQuery(data: MediaQuery.of(context).copyWith(reduceMotion: true, disableAnimations: false), child: child),
    );
    await tester.pumpWidget(orderTestApp(api, reduced(const OrdersScreen())));
    await tester.pump();
    await tester.pump();
    for (final fade in tester.widgetList<FadeTransition>(
      find.descendant(of: find.byType(FadeSlideIn), matching: find.byType(FadeTransition)),
    )) {
      expect(fade.opacity.value, 1, reason: 'no fade/slide-in');
    }
    await _close(tester);

    await tester.pumpWidget(orderTestApp(api, reduced(const OrderDetailScreen(orderId: 'o2'))));
    await tester.pump();
    await tester.pump();
    for (final fade in tester.widgetList<FadeTransition>(
      find.descendant(of: find.byType(FadeSlideIn), matching: find.byType(FadeTransition)),
    )) {
      expect(fade.opacity.value, 1, reason: 'no fade/slide-in');
    }
    final details = find.descendant(of: find.byType(InfoCapsule), matching: find.text(l.ordersRowDetails));
    await tester.scrollUntilVisible(details, 150, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    final capsule = find.ancestor(of: details, matching: find.byType(InfoCapsule));
    await tester.tap(details);
    await tester.pump();
    // Bitta kadrda to'liq ochiq (animatsiyasiz): keyingi kadrlarda o'lchami o'zgarmaydi.
    final opened = tester.getSize(capsule);
    expect(find.text(l.ordersFactSellerPhone), findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.getSize(capsule), opened);
    await _close(tester);
  });
  testWidgets('detail: the copyable order number is read; no sum anywhere', (tester) async {
    final handle = tester.ensureSemantics();
    final api = FakeOrdersApi({
      'GET /marketplace/me/orders/o2': (_, _) => {..._working(), 'price': 300000},
    });
    await tester.pumpWidget(orderTestApp(api, const OrderDetailScreen(orderId: 'o2')));
    await tester.pumpAndSettle();
    // 2026-11-28: raqam odam kartasida (alohida); backend summa yuborsa ham u ko'rsatilmaydi.
    expect(find.bySemanticsLabel(RegExp(r'#MP-20261102-0002')), findsWidgets);
    expect(find.textContaining('300 000'), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'300 000')), findsNothing);
    await _close(tester);
    handle.dispose();
  });
}
