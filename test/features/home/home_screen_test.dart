import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/hint_fit.dart';
import 'package:tezkor_himoya_app/core/widgets/service_grid.dart';
import 'package:tezkor_himoya_app/features/home/data/home_repository.dart';
import 'package:tezkor_himoya_app/features/home/data/models/home_order.dart';
import 'package:tezkor_himoya_app/features/home/logic/home_order_events.dart';
import 'package:tezkor_himoya_app/features/home/ui/home_labels.dart';
import 'package:tezkor_himoya_app/features/home/ui/home_screen.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/home_ai_input.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/home_banner_carousel.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/home_services_grid.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/legal_areas_row.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;

class _FakeHomeRepo implements HomeRepository {
  int orderReads = 0;

  @override
  Future<List<HomeOrder>> activeOrders() async {
    orderReads++;
    return [
      HomeOrder.fromJson({
        'id': 'o-1',
        'work_id': 'MP-TEST1',
        'status': 'in_progress',
        'service_title': 'Test xizmat',
        'created_at': '2026-10-20T10:00:00Z',
        'lawyer_name': 'Test Advokat',
        'secure_chat_room_id': 'room-1',
        'can_start_chat': true,
      }),
    ];
  }
}

class _ClientSession extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u-client', 'role': 'client', 'name': 'Ali Valiyev', 'lexgo_id': 'TH-100777'}),
  );
}

class _NoBadges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts();
}

class _Socket implements UserSocket {
  final frames = StreamController<Map<String, dynamic>>.broadcast();
  final reconnects = StreamController<void>.broadcast();

  @override
  Stream<Map<String, dynamic>> get events => frames.stream;

  @override
  Stream<void> get reconnected => reconnects.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Bosh sahifa GoRouter ichida: boshqa yo'l ochilsa `route:<yo'l>` matni ko'rinadi.
Future<({_FakeHomeRepo repo, _Socket socket, Prefs prefs})> _pump(
  WidgetTester tester, {
  Map<String, Object> prefs = const {},
  Widget Function(Widget home)? wrap,
  Locale locale = const Locale('uz'),
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final p = Prefs(await SharedPreferences.getInstance());
  final repo = _FakeHomeRepo();
  final socket = _Socket();
  Widget target(GoRouterState s) => Scaffold(body: Text('route:${s.uri}'));
  final router = GoRouter(
    initialLocation: Routes.clientHome,
    routes: [
      GoRoute(path: Routes.clientHome, builder: (_, _) => wrap?.call(const HomeScreen()) ?? const HomeScreen()),
      GoRoute(path: '/:a', builder: (_, s) => target(s)),
      GoRoute(path: '/:a/:b', builder: (_, s) => target(s)),
      GoRoute(path: '/:a/:b/:c', builder: (_, s) => target(s)),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        homeRepositoryProvider.overrideWithValue(repo),
        sessionProvider.overrideWith(_ClientSession.new),
        badgesProvider.overrideWith(_NoBadges.new),
        userSocketProvider.overrideWithValue(socket),
        prefsProvider.overrideWithValue(p),
      ],
      child: MaterialApp.router(
        // Ilova temasi (Inter/Onest) — kartalar haqiqiy matn o'lchami bilan joylashadi.
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (repo: repo, socket: socket, prefs: p);
}

Future<void> _scrollTo(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(f, 300, scrollable: find.byType(Scrollable).first);
  await tester.pump();
}

void main() {
  late AppLocalizations l;

  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));
  // Haqiqiy shriftlar (2026-11-28): bosh sahifa kartalari matn o'lchamiga qarab ustun tanlaydi — test shriftida har
  // harf kvadrat bo'lib, "Mutaxassislar" haqiqiysidan ancha keng chiqardi.
  setUpAll(loadPreviewFonts);

  testWidgets('the header burger opens the side menu with the client sections', (tester) async {
    tester.view.physicalSize = const Size(1080, 4200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(tester);
    await tester.tap(find.byWidgetPredicate((w) => w is Semantics && w.properties.label == l.commonMenu));
    await tester.pumpAndSettle();
    // Ism (katta harflarda) va ID endi yon menyuning tepasida; rol yozilmaydi.
    expect(find.text('ALI VALIYEV'), findsOneWidget);
    expect(find.text(l.commonUserId('TH-100777')), findsOneWidget);
    expect(find.text('Mijoz'), findsNothing);
    // Yon menyu bo'limlari (bosh sahifaning "Xizmatlar" kartalarida ham shu nomlar bor).
    Finder inMenu(String text) => find.descendant(of: find.byType(ListView).last, matching: find.text(text));
    expect(inMenu(l.profileMenuOrders), findsOneWidget);
    expect(inMenu(l.commonMenuDocuments), findsOneWidget);
    expect(inMenu(l.commonSupport), findsOneWidget);
    // «Huquqiy hujjatlar» 2026-11-24 dan «Sozlamalar» ichida.
    expect(inMenu(l.settingsHubTitle), findsOneWidget);
    expect(inMenu(l.profileMenuLegal), findsNothing);
    expect(find.text(l.profileSignOut), findsOneWidget);
    // Yon menyuning yopish tugmasi.
    await tester.tap(
      find.byTooltip(MaterialLocalizations.of(tester.element(find.text(l.profileSignOut))).closeButtonTooltip).last,
    );
    await tester.pumpAndSettle();
    expect(find.text(l.profileSignOut), findsNothing);
  });

  testWidgets('HomeScreen renders all sections', (tester) async {
    await _pump(tester);
    // Sarlavha (hamma rol uchun bir xil): menyu tugmasi, yordam va
    // bildirishnomalar. Ism, ID va rol sarlavhada yo'q (foydalanuvchi qarori).
    expect(find.text('ALI VALIYEV'), findsNothing);
    expect(find.text('Ali Valiyev'), findsNothing);
    expect(find.textContaining('TH-100777'), findsNothing);
    expect(find.text('Mijoz'), findsNothing);
    expect(find.byWidgetPredicate((w) => w is Semantics && w.properties.label == l.commonMenu), findsOneWidget);
    expect(find.byTooltip(l.commonSupport), findsOneWidget);
    expect(find.byTooltip(l.notificationsTitle), findsOneWidget);

    await _scrollTo(tester, find.textContaining('#MP-TEST1', findRichText: true));
    // Jarayondagi ish: chapda ish raqami, o'ngda mutaxassis, pastda tugmalar.
    expect(find.text('Test Advokat'), findsOneWidget);
    expect(find.text(l.homeWorksChat), findsOneWidget);
    // "Mutaxassislar" bo'limi yo'q (foydalanuvchi talabi, 2026-11-16); do'stni taklif kartasi ham yo'q.
    expect(find.text('Maslahat olish', skipOffstage: false), findsNothing);
    expect(find.textContaining('Referal', skipOffstage: false), findsNothing);
  });

  testWidgets('cases in progress are re-read on order events and when Home is shown again', (tester) async {
    // Baland ekran: "Jarayondagi ishlar" bo'limi boshidanoq quriladi.
    tester.view.physicalSize = const Size(1179, 4200);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final shown = ValueNotifier(true);
    addTearDown(shown.dispose);
    final h = await _pump(
      tester,
      wrap: (home) => ValueListenableBuilder<bool>(
        valueListenable: shown,
        builder: (_, v, child) => TickerMode(enabled: v, child: child!),
        child: home,
      ),
    );
    expect(h.repo.orderReads, 1);

    // Buyurtma hodisasi (bir to'plam — bitta o'qish), boshqa hodisa — yo'q.
    h.socket.frames.add({'event': 'marketplace.order_updated', 'order_id': 'o-1'});
    h.socket.frames.add({
      'event': 'notification.created',
      'notification': {
        'data': {'event': 'order_status_updated', 'order_id': 'o-1'},
      },
    });
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(h.repo.orderReads, 2);
    h.socket.frames.add({'event': 'secure_chat.message_created'});
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(h.repo.orderReads, 2);

    // Boshqa tabga o'tib qaytildi.
    shown.value = false;
    await tester.pumpAndSettle();
    expect(h.repo.orderReads, 2);
    shown.value = true;
    await tester.pumpAndSettle();
    expect(h.repo.orderReads, 3);
  });

  Finder aiInput() => find.byType(HomeAiInput);
  Finder inAi(Finder f) => find.descendant(of: aiInput(), matching: f);
  // Yo'riqnoma: variantlardan sig'adigan eng uzuni (eni bo'yicha alohida test).
  Finder hint() => find.byWidgetPredicate((w) => w is Text && HintFit.variants(l.homeAiHints).contains(w.data));

  testWidgets('the AI input is one clean, compact field with nothing around it', (tester) async {
    await _pump(tester);
    expect(aiInput(), findsOneWidget);
    expect(tester.getSize(aiInput()).height, HomeAiInput.height);
    expect(inAi(find.byType(EditableText)), findsOneWidget);
    expect(inAi(hint()), findsOneWidget);
    // Faqat bitta belgi-tugma, boshqa hech narsa (sarlavha, tayyor savollar, havola) yo'q.
    expect(inAi(find.byType(IconButton)), findsOneWidget);
    expect(find.byType(ActionChip), findsNothing);
    expect(inAi(find.byType(TextButton)), findsNothing);
    // Kartada emas — sahifa fonida turadi.
    expect(find.ancestor(of: aiInput(), matching: find.byType(AppCard)), findsNothing);
    // Atrofida ham hech narsa yo'q: ro'yxatdagi o'rni faqat maydonning o'zi,
    // qo'shnilari — bannerlar va "Xizmatlar", oralarida faqat bo'shliq.
    final slot = find.ancestor(of: aiInput(), matching: find.byType(FadeSlideIn)).first;
    expect(tester.getSize(slot).height, HomeAiInput.height);
    expect(tester.getSize(aiInput()).width, tester.getSize(find.byType(HomeServicesGrid)).width);
    final above = tester.getTopLeft(aiInput()).dy - tester.getBottomLeft(find.byType(HomeBannerCarousel)).dy;
    final below = tester.getTopLeft(find.byType(HomeServicesGrid)).dy - tester.getBottomLeft(aiInput()).dy;
    expect(above, inInclusiveRange(8, 28));
    expect(below, inInclusiveRange(8, 28));
    // Bosish uchun to'liq 48 pt (Android 48 dp).
    expect(tester.getSize(inAi(find.byType(IconButton))).height, greaterThanOrEqualTo(48));
  });

  testWidgets('empty: the AI icon opens the AI chat', (tester) async {
    await _pump(tester);
    await tester.tap(find.byTooltip(l.homeAiOpen));
    await tester.pumpAndSettle();
    expect(find.text('route:${Routes.ai}'), findsOneWidget);
  });

  testWidgets('spaces only count as empty', (tester) async {
    await _pump(tester);
    await tester.enterText(inAi(find.byType(EditableText)), '   ');
    await tester.pumpAndSettle();
    expect(find.byTooltip(l.homeAiSend), findsNothing);
    await tester.tap(find.byTooltip(l.homeAiOpen));
    await tester.pumpAndSettle();
    expect(find.text('route:${Routes.ai}'), findsOneWidget);
  });

  testWidgets('typing turns the icon into send; send opens AI with the question', (tester) async {
    await _pump(tester);
    // Avval fokus (qurilmadagidek): belgi fokusdan emas, yozilgan matndan almashadi.
    await tester.tap(inAi(find.byType(EditableText)));
    await tester.pumpAndSettle();
    expect(find.byTooltip(l.homeAiOpen), findsOneWidget);
    await tester.enterText(inAi(find.byType(EditableText)), "  Ishdan bo'shatildim  ");
    await tester.pumpAndSettle();
    expect(find.byTooltip(l.homeAiOpen), findsNothing);
    expect(inAi(find.byIcon(AppIcons.sendFill)), findsOneWidget);
    // Ilovada bosh sahifa tabi tirik qoladi — maydon yuborilgan zahoti tozalanadi.
    final field = tester.widget<EditableText>(inAi(find.byType(EditableText)));
    await tester.tap(find.byTooltip(l.homeAiSend));
    expect(field.controller.text, isEmpty);
    await tester.pumpAndSettle();
    final q = Uri.encodeQueryComponent("Ishdan bo'shatildim");
    expect(find.textContaining('route:${Routes.ai}?q=$q&t='), findsOneWidget);
  });

  testWidgets('the keyboard "send" key sends too', (tester) async {
    await _pump(tester);
    await tester.showKeyboard(inAi(find.byType(EditableText)));
    await tester.enterText(inAi(find.byType(EditableText)), 'Aliment');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(find.textContaining('route:${Routes.ai}?q=Aliment&t='), findsOneWidget);
  });

  testWidgets('the keyboard "send" key on an empty field only closes the keyboard', (tester) async {
    await _pump(tester);
    for (final text in ['', '   ']) {
      await tester.showKeyboard(inAi(find.byType(EditableText)));
      await tester.enterText(inAi(find.byType(EditableText)), text);
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.textContaining('route:'), findsNothing);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(inAi(hint()), findsOneWidget);
    }
  });

  testWidgets('the services grid and the areas row are built once: scrolling far down and back keeps them '
      '(no rebuild in the middle of a scroll — iPhone 11 Pro, 2026-11-21)', (tester) async {
    // Past ekran: to'r ro'yxatning tirik saqlash hududidan (cache extent) chiqib ketadi.
    tester.view.physicalSize = const Size(1170, 1500);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await _pump(tester);
    final grid = tester.element(find.byType(HomeServicesGrid));
    await _scrollTo(tester, find.byType(LegalAreasRow));
    await tester.pumpAndSettle();
    final areas = tester.element(find.byType(LegalAreasRow));
    await tester.dragFrom(const Offset(195, 400), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(find.byType(HomeServicesGrid), findsNothing, reason: 'scrolled far away');
    expect(find.byType(HomeServicesGrid, skipOffstage: false), findsOneWidget, reason: 'kept alive');
    await tester.dragFrom(const Offset(195, 150), const Offset(0, 4000));
    await tester.pumpAndSettle();
    expect(identical(tester.element(find.byType(HomeServicesGrid)), grid), isTrue);
    expect(identical(tester.element(find.byType(LegalAreasRow, skipOffstage: false)), areas), isTrue);
    // Qaytib kelgan bo'limlar to'liq ko'rinadi (qayta "so'nib chiqmaydi").
    for (final fade in tester.widgetList<FadeTransition>(
      find.descendant(of: find.byType(FadeSlideIn), matching: find.byType(FadeTransition)),
    )) {
      expect(fade.opacity.value, 1);
    }
  });

  testWidgets('a typed question survives scrolling the page down and back', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await _pump(tester);
    final f = inAi(find.byType(EditableText));
    await tester.showKeyboard(f);
    await tester.enterText(f, 'Ijara shartnomasi');
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(195, 600), const Offset(0, -2000));
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(195, 400), const Offset(0, 3000));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(inAi(find.byType(EditableText))).controller.text, 'Ijara shartnomasi');
  });

  testWidgets('several lines: the send button stays at the bottom-right, like messengers', (tester) async {
    await _pump(tester);
    final f = inAi(find.byType(EditableText));
    await tester.enterText(f, 'Birinchi qator\nIkkinchi qator\nUchinchi qator');
    await tester.pumpAndSettle();
    final box = tester.getRect(aiInput());
    final button = tester.getRect(inAi(find.byType(IconButton)));
    expect(box.height, greaterThan(HomeAiInput.height));
    expect(button.bottom, closeTo(box.bottom, 0.5));
    expect(button.right, closeTo(box.right, 0.5));
  });

  Finder banner(String label) => find.byWidgetPredicate((w) => w is Semantics && w.properties.label == label);
  PageController bannerPages(WidgetTester tester) => tester.widget<PageView>(find.byType(PageView)).controller!;
  const frame = Duration(milliseconds: 16);

  /// Qurilmadagidek 16 ms kadrlar bilan [d] vaqt o'tkazadi.
  Future<void> frames(WidgetTester tester, Duration d) async {
    for (var t = Duration.zero; t < d; t += frame) {
      await tester.pump(frame);
    }
  }

  testWidgets('banners slide forward by themselves: one page every 5.2 s, each slide ~0.9 s, endlessly', (
    tester,
  ) async {
    await _pump(tester);
    final pages = bannerPages(tester);
    final start = pages.page!.round();
    expect(start % 2, 0, reason: 'the lawyers banner comes first');

    // Har kadrda: surilish qachon boshlanib, qachon tugaganini yozamiz.
    var t = Duration.zero;
    final begins = <Duration>[];
    final ends = <Duration>[];
    var moving = false;
    while (ends.length < 4) {
      await tester.pump(frame);
      t += frame;
      if (t > const Duration(seconds: 30)) fail('the banners stopped');
      final p = pages.page!;
      final now = p != p.roundToDouble();
      if (now && !moving) begins.add(t);
      if (!now && moving) ends.add(t);
      moving = now;
    }
    expect(pages.page, start + 4, reason: 'always forward, one page per slide (wraps after 2 banners)');
    for (var i = 1; i < begins.length; i++) {
      final gap = begins[i] - begins[i - 1];
      expect(gap.inMilliseconds, closeTo(5200, 40), reason: 'slide $i starts 5.2 s after the previous one');
    }
    for (var i = 0; i < ends.length; i++) {
      expect((ends[i] - begins[i]).inMilliseconds, closeTo(900, 40), reason: 'slide $i is slow and smooth');
    }
  });

  testWidgets('a resting finger pauses the banners; they resume a full interval after it lifts', (tester) async {
    await _pump(tester);
    final pages = bannerPages(tester);
    final start = pages.page!.round();

    final finger = await tester.startGesture(tester.getCenter(find.byType(PageView)));
    await frames(tester, HomeBannerCarousel.defaultInterval * 3);
    expect(pages.page, start);
    await finger.cancel(); // ko'tarildi (bosish emas — sahifa ochilmaydi)
    await frames(tester, HomeBannerCarousel.defaultInterval - const Duration(milliseconds: 100));
    expect(pages.page, start, reason: 'a full interval after the finger lifts');
    await frames(tester, const Duration(milliseconds: 100) + HomeBannerCarousel.slide + frame * 2);
    expect(pages.page, start + 1);
  });

  testWidgets('a dragging finger pauses the banners and the page snaps back', (tester) async {
    await _pump(tester);
    final pages = bannerPages(tester);
    final start = pages.page!.round();
    final finger = await tester.startGesture(tester.getCenter(find.byType(PageView)));
    await finger.moveBy(const Offset(-30, 0));
    await frames(tester, HomeBannerCarousel.defaultInterval * 2);
    expect(pages.page!.round(), start);
    await finger.up();
    await frames(tester, const Duration(milliseconds: 600));
    expect(pages.page, start);
  });

  testWidgets('lifting one of two fingers keeps the banners paused', (tester) async {
    await _pump(tester);
    final pages = bannerPages(tester);
    final start = pages.page!.round();
    final center = tester.getCenter(find.byType(PageView));
    final a = await tester.startGesture(center, pointer: 1);
    final b = await tester.startGesture(center + const Offset(40, 0), pointer: 2);
    await a.cancel();
    await frames(tester, HomeBannerCarousel.defaultInterval * 2);
    expect(pages.page, start, reason: 'the second finger still rests on the banner');
    await b.cancel();
    await frames(tester, HomeBannerCarousel.defaultInterval + HomeBannerCarousel.slide + frame * 2);
    expect(pages.page, start + 1);
  });

  testWidgets('a tap during a slide still opens the banner under the finger', (tester) async {
    await _pump(tester);
    // Surilish oxiriga yaqin (ko'zga tinch ko'rinadi, lekin hali harakatda).
    await tester.pump(HomeBannerCarousel.defaultInterval);
    await tester.pump(const Duration(milliseconds: 820));
    final pages = bannerPages(tester);
    expect(pages.page! % 1, isNot(0), reason: 'still sliding');
    await tester.tap(find.byType(PageView), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('route:${Routes.ai}'), findsOneWidget);
  });

  testWidgets('banners stand still while Home is hidden and slide again when it is shown', (tester) async {
    final shown = ValueNotifier(true);
    addTearDown(shown.dispose);
    await _pump(
      tester,
      wrap: (home) => ValueListenableBuilder<bool>(
        valueListenable: shown,
        builder: (_, v, child) => TickerMode(enabled: v, child: child!),
        child: home,
      ),
    );
    final pages = bannerPages(tester);
    final start = pages.page!.round();

    shown.value = false;
    await frames(tester, HomeBannerCarousel.defaultInterval * 3);
    expect(pages.page, start);

    shown.value = true;
    await frames(tester, HomeBannerCarousel.defaultInterval + HomeBannerCarousel.slide + frame * 2);
    expect(pages.page, start + 1);
  });

  testWidgets('hidden in the middle of a slide: the slide is finished out of sight, no jump on return', (tester) async {
    final shown = ValueNotifier(true);
    addTearDown(shown.dispose);
    await _pump(
      tester,
      wrap: (home) => ValueListenableBuilder<bool>(
        valueListenable: shown,
        builder: (_, v, child) => Offstage(
          offstage: !v,
          child: TickerMode(enabled: v, child: child!),
        ),
        child: home,
      ),
    );
    final pages = bannerPages(tester);
    final start = pages.page!.round();
    await tester.pump(HomeBannerCarousel.defaultInterval);
    await tester.pump(const Duration(milliseconds: 400));
    expect(pages.page! % 1, isNot(0), reason: 'mid-slide');

    shown.value = false;
    await tester.pump();
    await tester.pump();
    expect(pages.page, start + 1, reason: 'finished while hidden');

    shown.value = true;
    await tester.pump();
    expect(pages.page, start + 1, reason: 'a whole page on the first visible frame');
  });

  testWidgets('banners stand still under a dialog on the root navigator (Home in a nested one, like a shell tab) '
      'and slide again a full interval after it closes', (tester) async {
    await _pump(
      tester,
      wrap: (home) => Navigator(onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => home)),
    );
    final pages = bannerPages(tester);
    final start = pages.page!.round();
    unawaited(
      showDialog<void>(
        context: tester.element(find.byType(HomeScreen)),
        builder: (_) => const AlertDialog(content: Text('busy')),
      ),
    );
    await frames(tester, HomeBannerCarousel.defaultInterval * 3);
    expect(find.text('busy'), findsOneWidget);
    expect(pages.page, start, reason: 'no slides under the dialog');

    Navigator.of(tester.element(find.text('busy'))).pop();
    await frames(tester, HomeBannerCarousel.defaultInterval - const Duration(milliseconds: 200));
    expect(pages.page, start, reason: 'a full interval after it closes');
    await frames(tester, const Duration(milliseconds: 200) + HomeBannerCarousel.slide + frame * 3);
    expect(pages.page, start + 1);
  });

  testWidgets('banners stand still with reduced motion (iOS and Android) or a screen reader', (tester) async {
    for (final data in [
      (MediaQueryData d) => d.copyWith(reduceMotion: true),
      (MediaQueryData d) => d.copyWith(disableAnimations: true),
      (MediaQueryData d) => d.copyWith(accessibleNavigation: true),
    ]) {
      await _pump(
        tester,
        wrap: (home) => Builder(
          builder: (context) => MediaQuery(data: data(MediaQuery.of(context)), child: home),
        ),
      );
      final pages = bannerPages(tester);
      final start = pages.page!.round();
      await frames(tester, HomeBannerCarousel.defaultInterval * 2);
      expect(pages.page, start);
    }
  });

  testWidgets('banners stand still while scrolled out of view', (tester) async {
    await _pump(tester);
    final pages = bannerPages(tester);
    final start = pages.page!.round();
    final list = find.byType(Scrollable).first;
    await tester.drag(list, const Offset(0, -420));
    await tester.pumpAndSettle();
    expect(find.byType(PageView, skipOffstage: false), findsOneWidget, reason: 'still built in the cache area');
    await frames(tester, HomeBannerCarousel.defaultInterval * 2);
    expect(pages.page, start);

    await tester.drag(list, const Offset(0, 420));
    await tester.pumpAndSettle();
    await frames(tester, HomeBannerCarousel.defaultInterval + HomeBannerCarousel.slide + frame * 2);
    expect(pages.page!.round(), start + 1);
  });

  testWidgets('each banner is one button for screen readers; only the centred one takes keyboard focus', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    expect(
      tester.getSemantics(banner(l.homeBannerLawyers)),
      matchesSemantics(
        label: l.homeBannerLawyers,
        isButton: true,
        hasTapAction: true,
        hasFocusAction: true,
        isFocusable: true,
      ),
    );
    expect(find.byWidgetPredicate((w) => w is ExcludeFocus && !w.excluding), findsOneWidget);
    handle.dispose();
  });

  testWidgets('each banner opens its page', (tester) async {
    await _pump(tester);
    await tester.tap(banner(l.homeBannerLawyers));
    await tester.pumpAndSettle();
    // "Ishonchli advokat va yuristlarni toping" — barcha mutaxassislar ro'yxati (Xizmatlar tabi
    // avval boshqa holatda qolgan bo'lsa ham; navigatsiya tekshiruvi, 2026-11-18).
    expect(find.text('route:${Routes.lawyers}?view=all'), findsOneWidget);

    await _pump(tester);
    await tester.pump(HomeBannerCarousel.defaultInterval);
    // Surilish to'liq tugadi (harakat paytida bosish o'tkazib yuboriladi).
    await tester.pump(HomeBannerCarousel.slide + const Duration(milliseconds: 16));
    await tester.tap(banner(l.homeBannerAi));
    await tester.pumpAndSettle();
    expect(find.text('route:${Routes.ai}'), findsOneWidget);
  });

  testWidgets('"Xizmatlar": nine cards in three columns, each opens its page; no "See all" in the header', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1179, 4200);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await _pump(tester);
    // Sarlavha va birinchi karta ikkalasi "Xizmatlar" — bo'limni turi bo'yicha topamiz.
    await _scrollTo(tester, find.byType(HomeServicesGrid));
    // "Xizmatlar" birinchi; "Biznes va soliq", "Jinoyat ishlari" yo'q;
    // "Yuridik hujjatlarim", "Shoshilinch yordam" bor;
    // 2026-11-19 (foydalanuvchi): "Tezkor navbatchi advokat" — uchinchi (avvalgi "Hujjat
    // tayyorlash" o'rnida), "Hujjat tayyorlash" — eng oxirida.
    // 2026-11-21 (egasi): "Avtoavariya (YTH)" — ikkinchi, "Mutaxassislar" — oltinchi.
    final labels = [
      l.homeServiceAll,
      l.homeLegalTraffic,
      l.homeServiceUrgent,
      l.recordingsMenu,
      l.homeSvcAiTitle,
      l.homeQuickLawyers,
    ];
    // Faqat kartalar ichidan (sarlavha ham "Xizmatlar").
    Finder card(String t) => find.descendant(of: find.byType(ServiceGrid), matching: find.text(t));
    final centers = [for (final t in labels) tester.getCenter(card(t))];
    // 3 ustun, 2 qator: birinchi uchtasi bir qatorda, keyingi uchtasi pastda, ustunlar bir xil.
    expect(centers[0].dy, closeTo(centers[1].dy, 12));
    expect(centers[1].dy, closeTo(centers[2].dy, 12));
    expect(centers[3].dy, greaterThan(centers[0].dy + 60));
    for (var c = 0; c < 3; c++) {
      expect(centers[c].dx, closeTo(centers[c + 3].dx, 0.5));
    }
    expect(centers[0].dx < centers[1].dx && centers[1].dx < centers[2].dx, isTrue);

    final routes = {
      // Xizmatlar — tabdagi yo'nalish kartalari; Mutaxassislar — darhol barcha mutaxassislar.
      l.homeServiceAll: '${Routes.lawyers}?view=areas',
      l.homeServiceUrgent: Routes.urgent,
      l.homeQuickLawyers: '${Routes.lawyers}?view=all',
      l.homeServiceDocs: Routes.documents,
      // "Buyurtmalar" pastki menyuda — o'rnida "Uchrashuv yozuvlari" (2026-11-21).
      l.recordingsMenu: Routes.recordings,
      l.homeSvcAiTitle: Routes.ai,
      // Avtoavariya (YTH) — 2026-11-21 dan darhol "YTH bo'yicha konsultatsiya" xizmati sahifasi.
      l.homeLegalTraffic: Routes.urgentNew('traffic_accident_consultation'),
      // "Yuridik hujjatlarim" — pastki menyuda yo'q bo'lim.
      l.homeServiceMyDocs: Routes.documentRequests,
      l.homeServiceSos: Routes.sos,
    };
    for (final gone in [l.homeLegalBusiness, l.homeLegalCriminal, 'Shaxsiy advokatim tariflari', 'Tariflar']) {
      expect(card(gone), findsNothing, reason: gone);
    }
    for (final MapEntry(key: label, value: route) in routes.entries) {
      await _pump(tester);
      await _scrollTo(tester, card(label));
      await tester.tap(card(label));
      await tester.pumpAndSettle();
      final page = find.text('route:$route');
      expect(page, findsOneWidget, reason: label);
      // Tab (`go`) bosh sahifani almashtiradi; qolganlari ustiga ochiladi (`push`) — orqaga yo'l bor.
      final tab = route.startsWith(Routes.lawyers) || route == Routes.ai;
      expect(GoRouter.of(tester.element(page)).canPop(), !tab, reason: label);
    }

    await _pump(tester);
    await _scrollTo(tester, find.byType(HomeServicesGrid));
    // Sarlavha ham, birinchi karta ham "Xizmatlar" (foydalanuvchi talabi).
    expect(
      find.descendant(of: find.byType(HomeServicesGrid), matching: find.text(l.homeServicesTitle)),
      findsNWidgets(l.homeServicesTitle == l.homeServiceAll ? 2 : 1),
    );
    // "Barchasi" olib tashlangan (2026-11-18): Xizmatlar tabini birinchi karta ochadi.
    expect(find.descendant(of: find.byType(HomeServicesGrid), matching: find.text(l.homeSeeAll)), findsNothing);
    expect(find.descendant(of: find.byType(HomeServicesGrid), matching: find.byType(InkWell)), findsNWidgets(9));
  });

  testWidgets('"Avtoavariya (YTH)" — second in the first row, opens the "YTH bo\'yicha konsultatsiya" duty service '
      'page right away (2026-11-21) — the same page as the YTH card on the Xizmatlar tab; back returns to Home', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1179, 4200);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    expect(l.homeLegalTraffic, 'Avtoavariya (YTH)');
    await _pump(tester);
    Finder card(String t) => find.descendant(of: find.byType(ServiceGrid), matching: find.text(t));
    final first = [l.homeServiceAll, l.homeLegalTraffic, l.homeServiceUrgent].map((t) => tester.getCenter(card(t)));
    expect(first.map((c) => c.dy.round()).toSet(), hasLength(1), reason: 'one row');
    expect(first.map((c) => c.dx).toList(), orderedEquals([...first.map((c) => c.dx)]..sort()));
    // Its own glyph stays (the car), not the duty card's.
    final glyph = tester.widget<Image>(
      find.descendant(
        of: find.ancestor(of: card(l.homeLegalTraffic), matching: find.byType(AppCard)),
        matching: find.byType(Image),
      ),
    );
    expect((glyph.image as AssetImage).assetName, 'assets/images/services/traffic.png');
    expect(HomeServicesGrid.trafficKind, 'traffic_accident_consultation');

    await tester.tap(card(l.homeLegalTraffic));
    await tester.pumpAndSettle();
    final page = find.text('route:/c/urgent/new?kind=traffic_accident_consultation');
    expect(page, findsOneWidget);
    expect(Routes.urgentNew(HomeServicesGrid.trafficKind), '/c/urgent/new?kind=traffic_accident_consultation');
    // Pushed over Home: back returns.
    expect(GoRouter.of(tester.element(page)).canPop(), isTrue);
    GoRouter.of(tester.element(page)).pop();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    // "Mutaxassislar" — now sixth (under "Tezkor navbatchi advokat") — still opens every specialist.
    await _scrollTo(tester, card(l.homeQuickLawyers));
    expect(
      tester.getCenter(card(l.homeQuickLawyers)).dx,
      moreOrLessEquals(tester.getCenter(card(l.homeServiceUrgent)).dx, epsilon: 0.5),
    );
    await tester.tap(card(l.homeQuickLawyers));
    await tester.pumpAndSettle();
    expect(find.text('route:${Routes.lawyers}?view=all'), findsOneWidget);
  });

  testWidgets('"Xizmatlar": renamed cards — "Tezkor navbatchi advokat" opens the urgent page, '
      '"Yuridik hujjatlarim" the legal documents list', (tester) async {
    tester.view.physicalSize = const Size(1179, 4200);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    expect(l.homeServiceUrgent, 'Tezkor navbatchi advokat');
    expect(l.homeServiceMyDocs, 'Yuridik hujjatlarim');
    await _pump(tester);
    Finder card(String t) => find.descendant(of: find.byType(ServiceGrid), matching: find.text(t));
    for (final gone in ['Tezkor advokat', 'Tariflar']) {
      expect(card(gone), findsNothing, reason: gone);
    }
    // Uzun nomlarning joylashuvi (uch qator, haqiqiy shriftlar bilan) — home_services_grid_test.dart.
    for (final (label, route) in [
      (l.homeServiceUrgent, Routes.urgent),
      (l.homeServiceMyDocs, Routes.documentRequests),
    ]) {
      await _pump(tester);
      await _scrollTo(tester, card(label));
      await tester.tap(card(label));
      await tester.pumpAndSettle();
      expect(find.text('route:$route'), findsOneWidget, reason: label);
    }
  });

  test('isHomeOrderEvent', () {
    expect(isHomeOrderEvent({'event': 'marketplace.order_created'}), isTrue);
    expect(isHomeOrderEvent({'event': 'order_updated'}), isTrue);
    expect(
      isHomeOrderEvent({
        'event': 'notification.created',
        'notification': {
          'data': {'event': 'marketplace_order_completed'},
        },
      }),
      isTrue,
    );
    expect(
      isHomeOrderEvent({
        'event': 'notification.created',
        'notification': {
          'data': {'event': 'chat_message'},
        },
      }),
      isFalse,
    );
    expect(isHomeOrderEvent({'event': 'call.incoming'}), isFalse);
  });

  test('home labels use the home part', () {
    expect(homeRegionName(l, 'samarkand'), 'Samarqand');
    expect(homeRegionLabel(l, 'Toshkent'), 'Toshkent shahri');
    expect(homeAreaTitle(l, 'labor'), 'Mehnat huquqi');
    expect(homeSellerType(l, 'yurist'), 'Yurist');
    expect(homeSpecLabel(l, 'labor-disputes'), 'Mehnat nizolari');
    expect(homeSpecLabel(l, 'mehnat-qonunchiligi'), 'Mehnat qonunchiligi');
  });
}
