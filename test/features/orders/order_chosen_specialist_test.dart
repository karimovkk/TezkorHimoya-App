import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/data/orders_repository.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_case.dart';
import 'package:tezkor_himoya_app/features/orders/ui/order_detail_screen.dart';
import 'package:tezkor_himoya_app/features/orders/ui/orders_screen.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_labels.dart';
import 'package:tezkor_himoya_app/core/widgets/order_view/order_view.dart';

import '../../../test_preview/fakes/base_fakes.dart';
import '../../../test_preview/fakes/orders_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

// GM A1 (2026-11-23, skrinshotlar 27168–27170, 27228): mijoz Bekzod Yusupovni
// o'zi tanlagan, rasmiylashtirilgan buyurtma "Mutaxassis: Tayinlanmoqda" va
// "Buyurtmangiz boshqa mutaxassisga topshirildi" deb ko'rsatilardi. Backend
// `waiting_replacement_acceptance: true` qo'ygan, almashtirish tarixi esa bo'sh.
// Endi: tanlangan mutaxassis ismi va "Mutaxassis qabul qilishi kutilmoqda";
// "boshqa mutaxassisga topshirildi" — faqat tarixda haqiqiy almashtirish bo'lsa.

const _chosenId = 'ord-chosen';
const _handoverId = 'ord-handover';

Map<String, dynamic> _order({required bool handover}) {
  final now = DateTime.now().toUtc();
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
          'reassigned_at': at(const Duration(minutes: -2)),
        },
    ],
    'client_status_message': 'Mutaxassisga qabul qilish so‘rovi yuborildi.',
    'created_at': at(const Duration(minutes: -3)),
    'payment': {'id': 'pay-1', 'status': 'paid', 'provider': 'click', 'amount': 2500000},
    'details': {
      'assignment_status': 'waiting_seller_response',
      'acceptance_deadline_at': at(const Duration(minutes: 27, seconds: 58)),
      'seller_response_minutes': 30,
      'preferred_channel': 'audio',
      'contact_speed': 'today',
    },
  };
}

class _Repo extends PreviewOrdersRepository {
  @override
  Future<OrdersPage> list({required int offset, int limit = OrdersRepository.pageSize}) async {
    final items = offset > 0
        ? <MarketOrder>[]
        : [MarketOrder.fromJson(_order(handover: false)), MarketOrder.fromJson(_order(handover: true))];
    return (items: items, total: items.length, hasMore: false);
  }

  @override
  Future<MarketOrder?> detail(String id) async => switch (id) {
    _chosenId => MarketOrder.fromJson(_order(handover: false)),
    _handoverId => MarketOrder.fromJson(_order(handover: true)),
    _ => null,
  };
}

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  double width = 375,
  double height = 812,
  String lang = 'uz',
  double scale = 1,
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final locale = previewLocale(lang);
  if (locale.scriptCode != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = locale.toString();
  } else {
    Intl.defaultLocale = null;
  }
  addTearDown(() => Intl.defaultLocale = null);
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({'locale': lang});
  FlutterSecureStorage.setMockInitialValues({});
  final prefs = Prefs(await SharedPreferences.getInstance());
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        ...basePreviewOverrides(),
        prefsProvider.overrideWithValue(prefs),
        ordersRepositoryProvider.overrideWithValue(_Repo()),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan, hech narsa toshmagan.
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  for (final e in find.byType(RichText).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}

void main() {
  final l = lookupAppLocalizations(const Locale('uz'));

  group('model', () {
    test('the chosen specialist awaiting acceptance: name kept, not a handover', () {
      final o = MarketOrder.fromJson(_order(handover: false));
      expect(o.waitingReplacement, isTrue);
      expect(o.reassigned, isFalse);
      expect(o.lawyerName, 'Bekzod Yusupov');
      expect(o.lawyerUserId, 'u-bekzod');
      expect(orderReplacing(o), isFalse);
      final c = OrderCase.of(o);
      expect(c.kind, OrderCaseKind.awaiting);
      expect(c.seller, 'Bekzod Yusupov');
      final line = orderStateLine(l, c, DateTime.now().toUtc());
      expect(line.title, l.ordersPhaseAccepting);
      expect(line.text, l.ordersAwaitingShort);
    });

    test('a real handover: the candidate stays hidden and the handover line shows', () {
      final o = MarketOrder.fromJson(_order(handover: true));
      expect(o.reassigned, isTrue);
      expect(o.lawyerName, '');
      expect(o.lawyerUserId, '');
      expect(o.lawyerPhone, '');
      expect(orderReplacing(o), isTrue);
      expect(orderStateLine(l, OrderCase.of(o), DateTime.now().toUtc()).title, l.ordersReplacementTitle);
    });

    test('texts are plain: no long dash on the awaiting and handover lines', () {
      for (final lang in ['uz', 'ru', 'en']) {
        final t = lookupAppLocalizations(Locale(lang));
        for (final s in [
          t.ordersPhaseAccepting,
          t.ordersAwaitingShort,
          t.ordersAwaitingOver,
          t.ordersReplacementTitle,
          t.ordersReplacementKept,
          t.ordersReplacementPrivacy,
          t.ordersReplacementChatLater,
        ]) {
          expect(s.contains('—'), isFalse, reason: '$lang: "$s"');
        }
      }
    });
  });

  group('screens', () {
    setUpAll(loadPreviewFonts);

    testWidgets('detail: the chosen specialist and "waiting for them to accept", no handover lines', (tester) async {
      await _pump(tester, const OrderDetailScreen(orderId: _chosenId));
      // 2026-11-28: mutaxassis — sahifa boshidagi odam kartasida.
      final header = find.byType(OrderPersonCard);
      expect(find.descendant(of: header, matching: find.text('Bekzod Yusupov')), findsOneWidget);
      expect(find.descendant(of: header, matching: find.text(l.ordersCaseAssigning)), findsNothing);
      expect(find.text(l.ordersPhaseAccepting), findsOneWidget);
      expect(find.text(l.ordersReplacementTitle), findsNothing);
      expect(find.text(l.ordersReplacementPrivacy), findsNothing);
      expect(find.text(l.ordersReplacementKept), findsNothing);
      expect(find.text(l.ordersReplacementChatLater), findsNothing);
      await _close(tester);
    });

    testWidgets('detail: a real handover keeps "went to another specialist" and hides the candidate', (tester) async {
      await _pump(tester, const OrderDetailScreen(orderId: _handoverId));
      final header = find.byType(OrderPersonCard);
      expect(find.descendant(of: header, matching: find.text(l.ordersCaseAssigning)), findsOneWidget);
      expect(find.text('Bekzod Yusupov'), findsNothing);
      expect(find.text(l.ordersReplacementTitle), findsOneWidget);
      expect(find.text(l.ordersReplacementKept), findsOneWidget);
      expect(find.text(l.ordersReplacementPrivacy), findsOneWidget);
      expect(find.text(l.ordersReplacementChatLater), findsOneWidget);
      await _close(tester);
    });

    testWidgets('list: the chosen specialist card names them; the handover card does not', (tester) async {
      await _pump(tester, const OrdersScreen(), height: 1800);
      expect(find.text('Bekzod Yusupov'), findsOneWidget);
      expect(find.text(l.ordersPhaseAccepting), findsOneWidget);
      expect(find.text(l.ordersReplacementTitle), findsOneWidget);
      await _close(tester);
    });

    // iPhone 11 Pro (375 × 812) asosiy, keyin 320–430 pt; 4 yozuv (+ yangi lotin) × matn ×1 / ×1,3 / ×2.
    for (final width in [320.0, 375.0, 430.0]) {
      for (final lang in ['uz', 'uz_Cyrl', 'uz_Latn', 'ru', 'en']) {
        for (final scale in [1.0, 1.3, 2.0]) {
          testWidgets('nothing cut: chosen and handover ($width pt, $lang, text ×$scale)', (tester) async {
            for (final id in [_chosenId, _handoverId]) {
              await _pump(
                tester,
                OrderDetailScreen(orderId: id),
                width: width,
                height: 1600 * scale + 400,
                lang: lang,
                scale: scale,
              );
              _expectWhole(tester, id);
              await _close(tester);
            }
          });
        }
      }
    }
  });
}
