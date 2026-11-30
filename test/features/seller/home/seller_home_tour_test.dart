// Advokat/yurist bosh sahifasi tanishtiruvi (2026-11-24, egasi: "mijoz
// rolidagi AI instruktori advokat va yurist rollariga ham"): robotli oyna,
// keyin ko'rsatkichlar sahifa tartibida — TH AI maydoni, pastki menyu va
// "Bo'limlar"; tasdiqlanmagan hisobda — tasdiqdan
// o'tish kartasi, tayyorgarlik bo'limlari va pastki menyu; sahifada yo'q
// blok qadami o'tkaziladi; ilovaning har ochilishida bir marta; testlarda
// o'chiq; ekran o'quvchida yo'q; surish va tizim "orqaga"si; faqat oq
// tugma; tanishtiruv paytida sahifa bosilmaydi. Haqiqiy shriftlar bilan
// 320–430 pt × uz / uz_Cyrl / ru / en × matn ×1 / ×1,3 / ×2. Tarmoq yo'q.
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/app_tab_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/coach_mark.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/robot/robot_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/robot/tour_robot.dart';
import 'package:tezkor_himoya_app/core/widgets/service_grid.dart';
import 'package:tezkor_himoya_app/features/seller/ui/cabinet_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_home_tour.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/tour/seller_tour_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/tour/seller_tour_state.dart';

import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import '../work/work_fakes.dart';
import 'seller_home_fixtures.dart';

const _frame = Duration(milliseconds: 50);

/// [d] davomida 50 ms li kadrlar (taymerlar tartib bilan ishlaydi).
Future<void> _run(WidgetTester tester, Duration d) async {
  for (var t = Duration.zero; t < d; t += _frame) {
    await tester.pump(_frame);
  }
}

/// [f] topilguncha kadrlar; [timeout] dan keyin — xato. Qancha kutilgani qaytadi.
Future<Duration> _until(WidgetTester tester, Finder f, {Duration timeout = const Duration(seconds: 10)}) async {
  var t = Duration.zero;
  while (f.evaluate().isEmpty) {
    if (t >= timeout) fail('Not shown within ${timeout.inMilliseconds} ms: $f');
    await tester.pump(_frame);
    t += _frame;
  }
  return t;
}

/// Daraxt yopiladi: taymerlar qolmasin.
Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// Advokat qobig'i o'rnida: sahifa va haqiqiy pastki menyu ([AppTabBar] — testda Material `NavigationBar`).
class _Shell extends StatelessWidget {
  const _Shell({required this.l});

  final AppLocalizations l;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: const CabinetScreen(),
    bottomNavigationBar: AppTabBar(
      currentIndex: 0,
      onTap: (_) {},
      items: [
        AppTabItem(label: l.shellCabinet, icon: AppIcons.homeNav, activeIcon: AppIcons.homeNavActive),
        AppTabItem(label: l.shellRequests, icon: AppIcons.ordersNav, activeIcon: AppIcons.ordersNavActive),
        AppTabItem(label: l.shellAiTab, icon: AppIcons.aiNav, activeIcon: AppIcons.aiNavActive),
        AppTabItem(label: l.sellerV3KitTabServices, icon: AppIcons.store, activeIcon: AppIcons.storeFill),
        AppTabItem(label: l.shellProfile, icon: AppIcons.profileNav, activeIcon: AppIcons.profileNavActive),
      ],
    ),
  );
}

/// Tasdiqlangan advokat (javob kutayotgan buyurtmasiz — sanoq yo'q).
HomeSession Function() _approved({String role = 'advokat', List<String>? hidden}) =>
    () => HomeSession(
      homeSessionState(
        role: role,
        hidden: hidden,
        cabinet: homeCabinetJson(role: role),
        lexgoId: 'TH-200118',
      ),
    );

HomeSession Function() _limited({String role = 'advokat'}) =>
    () => HomeSession(homeSessionState(role: role, limited: true));

/// Tasdiqlangan advokat, rol siyosati kalendarni yopgan (`hidden_routes` — web yo'li).
HomeSession Function() _noCalendar() => () {
  final s = homeSessionState(cabinet: homeCabinetJson(), lexgoId: 'TH-200118');
  return HomeSession(
    s.copyWith(
      policy: RolePolicyState(
        PolicyStatus.ready,
        RolePolicy.fromJson({
          'hidden_page_ids': homePlainAdvocateHidden,
          'hidden_routes': ['/portal/advocate/calendar'],
        }),
      ),
    ),
  );
};

/// TH AI ruxsati rad etildi (`GET /api/ai/capabilities` 403).
final _aiDenied = <String, WorkRoute>{
  'GET /api/ai/capabilities': (_, _) => throw ApiError(403, code: 'lawyer_copilot_role_required'),
};

/// Bosh sahifa (qobiq bilan — [shell]); tanishtiruv [enabled]. Ekran — iPhone 16 Pro (59 / 34).
Future<ProviderContainer> _pump(
  WidgetTester tester, {
  HomeSession Function()? session,
  Map<String, WorkRoute> extra = const {},
  bool shell = true,
  bool enabled = true,
  Size size = const Size(393, 852),
  double top = 59,
  double bottom = 34,
  String lang = 'uz',
  double text = 1,
  bool reduce = false,
  bool screenReader = false,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = FakeViewPadding(top: top * 3, bottom: bottom * 3);
  tester.view.viewPadding = FakeViewPadding(top: top * 3, bottom: bottom * 3);
  addTearDown(tester.view.reset);
  if (reduce || screenReader) {
    tester.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
      disableAnimations: reduce,
      accessibleNavigation: screenReader,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  if (text != 1) {
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  final locale = previewLocale(lang);
  if (locale.scriptCode != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = locale.toString();
  } else {
    Intl.defaultLocale = null;
  }
  addTearDown(() => Intl.defaultLocale = null);
  final l = await AppLocalizations.delegate.load(locale);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        ...homeOverrides(homeApi(extra: extra), session ?? _approved()),
        sellerTourEnabledProvider.overrideWithValue(enabled),
        ...overrides,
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
        home: shell ? _Shell(l: l) : const CabinetScreen(),
      ),
    ),
  );
  return ProviderScope.containerOf(tester.element(find.byType(CabinetScreen)));
}

Finder get _sheet => find.byType(SellerTourSheet);
Finder get _coach => find.byType(CoachMarkView);
CoachMarkView _shown(WidgetTester tester) => tester.widget<CoachMarkView>(_coach);
Finder get _list => find.descendant(of: find.byType(CabinetScreen), matching: find.byType(Scrollable)).first;
ScrollPosition _scroll(WidgetTester tester) => tester.state<ScrollableState>(_list).position;

/// Tanishtiruv kaliti bilan o'ralgan blok (`GlobalKey(debugLabel: label)`).
Finder _keyed(String label) => find.byWidgetPredicate((w) => w.key is GlobalKey && '${w.key}'.endsWith(' $label]'));

/// Oyna to'liq ochilguncha.
Future<void> _openSheet(WidgetTester tester) async {
  await _until(tester, _sheet, timeout: const Duration(milliseconds: 1400));
  await _run(tester, const Duration(milliseconds: 1600));
}

/// "Qani, ko'rsating" → birinchi ko'rsatkich to'liq chiqdi.
Future<void> _startPointers(WidgetTester tester, AppLocalizations l) async {
  await tester.tap(find.text(l.sellerTourStart));
  await _until(tester, _coach);
  await _run(tester, const Duration(milliseconds: 1600));
  expect(_sheet, findsNothing);
}

/// Oq tugma ("Keyingisi" / "Tushunarli") → keyingi ko'rsatkich to'liq chiqdi (yoki tanishtiruv tugadi).
Future<void> _next(WidgetTester tester, String action, {String? expectText}) async {
  await tester.tap(find.descendant(of: _coach, matching: find.text(action)));
  if (expectText == null) {
    await _run(tester, const Duration(milliseconds: 1500));
    return;
  }
  await _until(tester, find.descendant(of: _coach, matching: find.text(expectText)));
  await _run(tester, const Duration(milliseconds: 1600));
}

/// Ko'rsatkichda faqat oq tugma ("Orqaga" va "Keyin ko'raman" yo'q — mijozdagidek).
void _expectOnlyAction(WidgetTester tester, String why) {
  final coach = _shown(tester);
  expect(coach.skip, isNull, reason: why);
  expect(coach.backButton, isFalse, reason: why);
  final buttons = find.descendant(of: _coach, matching: find.byWidgetPredicate((w) => w is ButtonStyleButton));
  expect(buttons, findsOneWidget, reason: '$why: the white button alone');
  expect(tester.widget(buttons), isA<FilledButton>(), reason: why);
}

/// Teshik [expected] atrofida (ikki tomondan 1 pt gacha farq).
void _expectTarget(WidgetTester tester, Rect expected, String why) {
  final t = _shown(tester).target;
  for (final (a, b, side) in [
    (t.left, expected.left, 'left'),
    (t.top, expected.top, 'top'),
    (t.right, expected.right, 'right'),
    (t.bottom, expected.bottom, 'bottom'),
  ]) {
    expect(a, moreOrLessEquals(b, epsilon: 1), reason: '$why: $side');
  }
}

/// Ko'rsatkich matnlari kesilmagan, so'z o'rtasidan bo'linmagan.
void _expectWholeText(WidgetTester tester, String why, {Finder? within}) {
  expect(tester.takeException(), isNull, reason: '$why: layout error');
  for (final e in find.descendant(of: within ?? _coach, matching: find.byType(RichText)).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final s = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$why: "$s" is cut');
    expect(s.contains('…'), isFalse, reason: '$why: "$s"');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$why: "$s" splits a word',
    );
  }
}

void main() {
  late AppLocalizations l;

  setUpAll(() async {
    await loadPreviewFonts();
    l = await AppLocalizations.delegate.load(const Locale('uz'));
  });
  setUp(() => IconBadge.debugPhaseOverride = 0.3);
  tearDown(() => IconBadge.debugPhaseOverride = null);

  test('the provider is off under flutter test by design', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(sellerTourEnabledProvider), isFalse);
    expect(container.read(sellerTourSeenProvider), isFalse);
  });

  group('steps (pure)', () {
    // 2026-11-24 (egasi): eng muhim joylar — avval TH AI, keyin pastki menyudan bitta («Buyurtmalar»).
    test('verified: TH AI, the Orders tab, sections — three steps; absent blocks are not steps', () {
      final keys = SellerTourKeys()..present = {SellerTourSpot.ai, SellerTourSpot.sections, SellerTourSpot.calendar};
      Rect tab(int i) => Rect.fromLTWH(i * 78.6, 700, 78.6, 80);
      final steps = sellerTourSteps(l, keys, limited: false, tab: tab);
      expect([for (final s in steps) s.spot], [SellerTourSpot.ai, SellerTourSpot.ordersTab, SellerTourSpot.sections]);
      expect(
        [for (final s in steps) s.text],
        [l.sellerTourAiText, l.sellerTourOrdersTabText, l.sellerTourSectionsText],
      );
      expect([for (final s in steps) s.body], [false, false, true]);
      expect(steps[1].measure(), tab(sellerTabIndexOrders), reason: 'only the Orders item, not the whole bar');

      keys.present = {SellerTourSpot.sections};
      expect(
        [for (final s in sellerTourSteps(l, keys, limited: false, tab: (_) => null)) s.spot],
        [SellerTourSpot.sections],
        reason: 'no TH AI, no tab bar (not drawn)',
      );
    });

    test('limited: the verify card, the My services tab, the preparation sections', () {
      final keys = SellerTourKeys()..present = {SellerTourSpot.verify, SellerTourSpot.sections};
      Rect tab(int i) => Rect.fromLTWH(i * 78.6, 700, 78.6, 80);
      final steps = sellerTourSteps(l, keys, limited: true, tab: tab);
      expect(
        [for (final s in steps) (s.spot, s.text)],
        [
          (SellerTourSpot.verify, l.sellerTourVerifyText),
          (SellerTourSpot.servicesTab, l.sellerTourServicesTabText),
          (SellerTourSpot.sections, l.sellerTourPrepText),
        ],
      );
      expect(steps[1].measure(), tab(sellerTabIndexServices));
    });

    test('texts: one idea per sentence, no artificial dash, natural Uzbek', () {
      for (final t in [
        l.sellerTourTitle,
        l.sellerTourText,
        l.sellerTourTextLimited,
        l.sellerTourAiText,
        l.sellerTourSectionsText,
        l.sellerTourOrdersTabText,
        l.sellerTourServicesTabText,
        l.sellerTourVerifyText,
        l.sellerTourPrepText,
      ]) {
        expect(t.contains('—'), isFalse, reason: t);
        expect(t.contains(' - '), isFalse, reason: t);
        expect(t.toLowerCase().contains('staj'), isFalse, reason: t);
      }
    });
  });

  group('when it opens', () {
    testWidgets('enabled: the robot sheet 1.2 s after the cabinet appears; marked only once answered', (tester) async {
      final c = await _pump(tester);
      await _run(tester, const Duration(milliseconds: 1100));
      expect(_sheet, findsNothing);
      await _until(tester, _sheet, timeout: const Duration(milliseconds: 400));
      expect(find.text(l.sellerTourTitle), findsOneWidget);
      expect(find.text(l.sellerTourText), findsOneWidget);
      expect(find.byType(RobotSheet), findsOneWidget);
      expect(find.byType(TourRobot), findsOneWidget, reason: 'the same robot as the client');
      expect(c.read(sellerTourSeenProvider), isFalse, reason: 'not answered yet');
      expect(_coach, findsNothing);
      await _run(tester, const Duration(milliseconds: 1600));
      await tester.tap(find.text(l.sellerTourStart));
      await tester.pump();
      expect(c.read(sellerTourSeenProvider), isTrue);
      await _run(tester, const Duration(seconds: 3));
      await _end(tester);
    });

    testWidgets('disabled (widget tests, design tours): nothing opens', (tester) async {
      final c = await _pump(tester, enabled: false);
      await _run(tester, const Duration(seconds: 5));
      expect(_sheet, findsNothing);
      expect(c.read(sellerTourSeenProvider), isFalse);
      await _end(tester);
    });

    testWidgets('already shown in this launch: never again', (tester) async {
      await _pump(tester, overrides: [sellerTourSeenProvider.overrideWith(_Seen.new)]);
      await _run(tester, const Duration(seconds: 5));
      expect(_sheet, findsNothing);
      await _end(tester);
    });

    testWidgets('screen reader: not shown, but not offered again either', (tester) async {
      final c = await _pump(tester, screenReader: true);
      await _run(tester, const Duration(seconds: 3));
      expect(_sheet, findsNothing);
      expect(c.read(sellerTourSeenProvider), isTrue);
      await _end(tester);
    });

    testWidgets('closing the sheet (×) is an answer: no pointers, not offered again', (tester) async {
      final c = await _pump(tester);
      await _openSheet(tester);
      await tester.tap(find.byIcon(AppIcons.close));
      await _run(tester, const Duration(seconds: 2));
      expect(_sheet, findsNothing);
      expect(_coach, findsNothing);
      expect(c.read(sellerTourSeenProvider), isTrue);
      await _run(tester, const Duration(seconds: 5));
      expect(_sheet, findsNothing);
      await _end(tester);
    });
  });

  testWidgets('verified advocate: TH AI → Orders tab → sections; robot, one white button, '
      'back to the top at the end', (tester) async {
    await _pump(tester);
    await _openSheet(tester);
    await _startPointers(tester, l);

    // 1. TH AI maydoni — eng muhimi, birinchi.
    expect(_shown(tester).text, l.sellerTourAiText);
    expect(_shown(tester).steps, 3);
    expect(_shown(tester).step, 0);
    _expectTarget(tester, tester.getRect(_keyed('seller-tour-ai')), 'ai');
    expect(
      find.descendant(of: _coach, matching: find.byType(TourRobot)),
      findsOneWidget,
      reason: 'the robot points',
    );
    _expectOnlyAction(tester, 'ai');
    expect(_shown(tester).action, l.sellerTourNext);
    _expectWholeText(tester, 'ai');

    // 2. Pastki menyudan bitta band — «Buyurtmalar» (butun menyu emas); uy chizig'i joyi teshikka kirmaydi.
    await _next(tester, l.sellerTourNext, expectText: l.sellerTourOrdersTabText);
    final bar = tester.getRect(find.byType(AppTabBar));
    final w = bar.width / 5;
    _expectTarget(
      tester,
      Rect.fromLTRB(bar.left + w * sellerTabIndexOrders, bar.top, bar.left + w * 2, bar.bottom - 34),
      'orders tab',
    );
    _expectOnlyAction(tester, 'orders tab');
    _expectWholeText(tester, 'orders tab');

    // 3. "Bo'limlar" — sarlavha ostidagi to'r (kartalarning o'zi); oxirgi qadam — "Tushunarli".
    await _next(tester, l.sellerTourNext, expectText: l.sellerTourSectionsText);
    final grid = tester.getRect(
      find.descendant(of: _keyed('seller-tour-sections'), matching: find.byType(ServiceGrid)),
    );
    final hole = _shown(tester).target;
    expect(hole.top, lessThanOrEqualTo(grid.top + 1), reason: 'the hole holds the cards');
    expect(hole.top, greaterThan(grid.top - 16), reason: 'the "Bo\'limlar" header is not in the hole');
    expect(_shown(tester).action, l.sellerTourDone);
    expect(_shown(tester).step, 2);
    _expectOnlyAction(tester, 'sections');

    await _next(tester, l.sellerTourDone);
    expect(_coach, findsNothing);
    expect(_scroll(tester).pixels, 0, reason: 'back to the top');
    await _end(tester);
  });

  testWidgets('TH AI denied (403): its step is skipped; the calendar is not a step any more', (tester) async {
    await _pump(tester, extra: _aiDenied, session: _noCalendar());
    await _openSheet(tester);
    await _startPointers(tester, l);
    final seen = <String>[_shown(tester).text];
    while (_shown(tester).action == l.sellerTourNext) {
      final before = _shown(tester).text;
      await tester.tap(find.descendant(of: _coach, matching: find.text(l.sellerTourNext)));
      await _until(tester, find.byWidgetPredicate((w) => w is CoachMarkView && w.text != before));
      await _run(tester, const Duration(milliseconds: 1600));
      seen.add(_shown(tester).text);
    }
    expect(seen, [l.sellerTourOrdersTabText, l.sellerTourSectionsText]);
    expect(_shown(tester).steps, 2, reason: 'no TH AI (403)');
    await _next(tester, l.sellerTourDone);
    await _end(tester);
  });

  testWidgets('not verified: the verify card, the My services tab and the preparation sections', (tester) async {
    await _pump(tester, session: _limited());
    await _openSheet(tester);
    expect(find.text(l.sellerTourTextLimited), findsOneWidget, reason: 'the sheet says to start with verification');
    await _startPointers(tester, l);
    expect(_shown(tester).text, l.sellerTourVerifyText);
    expect(_shown(tester).steps, 3);
    // Karta baland (qadamlar ro'yxati): ostiga robot va matn sig'ishi uchun uning tepa qismi ko'rsatiladi.
    final card = tester.getRect(_keyed('seller-tour-verify'));
    final hole = _shown(tester).target;
    expect(hole.top, moreOrLessEquals(card.top, epsilon: 1));
    expect(hole.bottom, lessThanOrEqualTo(card.bottom + 1));
    expect(hole.height, greaterThanOrEqualTo(96));
    expect(
      find.descendant(of: _coach, matching: find.byType(TourRobot)),
      findsOneWidget,
      reason: 'the robot points',
    );
    await _next(tester, l.sellerTourNext, expectText: l.sellerTourServicesTabText);
    await _next(tester, l.sellerTourNext, expectText: l.sellerTourPrepText);
    expect(_shown(tester).action, l.sellerTourDone);
    await _next(tester, l.sellerTourDone);
    expect(_coach, findsNothing);
    await _end(tester);
  });

  testWidgets('without the shell (no tab bar): the tab step is skipped', (tester) async {
    await _pump(tester, shell: false);
    await _openSheet(tester);
    await _startPointers(tester, l);
    expect(_shown(tester).steps, 2);
    await _end(tester);
  });

  testWidgets('swipe right — the previous step; swipe left — the next; system back on the first step ends it', (
    tester,
  ) async {
    await _pump(tester);
    await _openSheet(tester);
    await _startPointers(tester, l);
    await _next(tester, l.sellerTourNext, expectText: l.sellerTourOrdersTabText);
    await _next(tester, l.sellerTourNext, expectText: l.sellerTourSectionsText);

    await tester.drag(_coach, const Offset(170, 0));
    await _until(tester, find.descendant(of: _coach, matching: find.text(l.sellerTourOrdersTabText)));
    await _run(tester, const Duration(milliseconds: 1600));

    // Chapga — yana keyingisi.
    await tester.drag(_coach, const Offset(-170, 0));
    await _until(tester, find.descendant(of: _coach, matching: find.text(l.sellerTourSectionsText)));
    await _run(tester, const Duration(milliseconds: 1600));

    // Tizim "orqaga"si — bir qadam ortga; birinchi qadamda — tanishtiruv tugaydi.
    for (final text in [l.sellerTourOrdersTabText, l.sellerTourAiText]) {
      await tester.binding.handlePopRoute();
      await _until(tester, find.descendant(of: _coach, matching: find.text(text)));
      await _run(tester, const Duration(milliseconds: 1600));
    }
    await tester.binding.handlePopRoute();
    await _run(tester, const Duration(seconds: 2));
    expect(_coach, findsNothing);
    expect(_scroll(tester).pixels, 0);
    await _end(tester);
  });

  testWidgets('during the tour the page takes no taps (between pointers too); taps come back after it', (tester) async {
    await _pump(tester);
    bool ignoring() => tester
        .widgetList<IgnorePointer>(find.ancestor(of: _list, matching: find.byType(IgnorePointer)))
        .any((w) => w.ignoring);
    expect(ignoring(), isFalse);
    await _openSheet(tester);
    expect(ignoring(), isTrue, reason: 'from the sheet on');
    await _startPointers(tester, l);
    await tester.tap(find.descendant(of: _coach, matching: find.text(l.sellerTourNext)));
    // Ko'rsatkichlar orasidagi lahza: eskisi so'ndi, sahifa keyingisiga surilmoqda.
    await _run(tester, const Duration(milliseconds: 300));
    expect(ignoring(), isTrue, reason: 'between pointers');
    await _until(tester, find.descendant(of: _coach, matching: find.text(l.sellerTourOrdersTabText)));
    await _run(tester, const Duration(milliseconds: 1600));
    // Qolganlari — oxirigacha.
    while (_coach.evaluate().isNotEmpty) {
      final action = _shown(tester).action;
      await tester.tap(find.descendant(of: _coach, matching: find.text(action)));
      await _run(tester, const Duration(milliseconds: 2500));
    }
    expect(ignoring(), isFalse, reason: 'taps back after the tour');
    await _end(tester);
  });

  testWidgets('reduce motion: everything at once, the same steps', (tester) async {
    await _pump(tester, reduce: true);
    await _openSheet(tester);
    await tester.tap(find.text(l.sellerTourStart));
    await _until(tester, _coach);
    expect(_shown(tester).text, l.sellerTourAiText);
    await _next(tester, l.sellerTourNext, expectText: l.sellerTourOrdersTabText);
    await _end(tester);
  });

  group('layout: 320–430 pt × uz / uz_Cyrl / ru / en × text ×1 / ×1.3 / ×2', () {
    const phones = [
      (Size(320, 568), 20.0, 0.0),
      (Size(375, 812), 44.0, 34.0),
      (Size(393, 852), 59.0, 34.0),
      (Size(430, 932), 59.0, 34.0),
    ];
    for (final (size, top, bottom) in phones) {
      for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
        testWidgets('${size.width.toInt()}×${size.height.toInt()} $lang: every pointer whole, nothing cut', (
          tester,
        ) async {
          final ll = await AppLocalizations.delegate.load(previewLocale(lang));
          for (final text in [1.0, 1.3, 2.0]) {
            final why = '${size.width.toInt()} $lang ×$text';
            await _pump(tester, size: size, top: top, bottom: bottom, lang: lang, text: text, reduce: true);
            await _openSheet(tester);
            // Robotli oyna: sarlavha va izoh kesilmagan, so'z bo'linmagan.
            _expectWholeText(tester, '$why: sheet', within: _sheet);
            final start = find.text(ll.sellerTourStart);
            await tester.ensureVisible(start);
            await _run(tester, const Duration(milliseconds: 200));
            await tester.tap(start);
            await _until(tester, _coach);
            await _run(tester, const Duration(milliseconds: 300));
            var n = 0;
            while (_coach.evaluate().isNotEmpty && n < 5) {
              final shown = _shown(tester);
              _expectWholeText(tester, '$why: ${shown.text}');
              final button = find.descendant(of: _coach, matching: find.text(shown.action));
              // Tugma doim ekranda (baland to'r ekrandan katta bo'lsa ham — uning tepa qismi ko'rsatiladi).
              final rect = tester.getRect(button);
              expect(rect.top, greaterThanOrEqualTo(top), reason: '$why: the button under the status bar');
              expect(rect.bottom, lessThanOrEqualTo(size.height - bottom), reason: '$why: the button on screen');
              expect(shown.target.top, greaterThanOrEqualTo(top), reason: '$why: the hole under the status bar');
              await tester.tap(button);
              await _run(tester, const Duration(milliseconds: 700));
              n++;
            }
            expect(n, 3, reason: '$why: all three steps');
            await _end(tester);
          }
        });
      }
    }
  });
}

/// Shu ochilishda ko'rsatilgan.
class _Seen extends SellerTourSeen {
  @override
  bool build() => true;
}
