import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/ai/data/ai_repository.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_chat.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/sand_budget.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/sand_field.dart';
import 'package:tezkor_himoya_app/features/ai/ui/ai_chat_screen.dart';
import 'package:tezkor_himoya_app/features/ai/ui/ai_home_screen.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_particle_orb.dart';

import 'ai_test_app.dart';

/// AI sahifasidagi qum halqasi (vidjet): [AiParticleOrb.onAssembled] har
/// yig'ilishda bir marta, "Harakatni kamaytirish" (Android va iOS), bosish va
/// surish, chatdan qaytish (qayta yig'ilmaydi) va tab almashish (yig'iladi),
/// past ekran, ekrandan chiqqanda va uzoq tegilmaganda soat to'xtashi (dam),
/// kam xotirali qurilmadagi 5 000 zarra.

const _center = Offset(195, 300);
const _radius = 120.0;

/// [reduce] — Android "Animatsiyalarni o'chirish", [iosReduce] — iOS
/// "Reduce Motion" (u `disableAnimations` ni yoqmaydi).
Widget _orbApp({required VoidCallback onAssembled, bool reduce = false, bool iosReduce = false, int? grains}) =>
    MaterialApp(
      theme: AppTheme.aiNight(),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduce, reduceMotion: iosReduce),
          child: Scaffold(
            body: AiParticleOrb(center: _center, radius: _radius, onAssembled: onAssembled, grains: grains),
          ),
        ),
      ),
    );

/// Halqa soatini [t] soniyagacha 50 ms li kadrlar bilan suradi (soat dam
/// olib qolsa — xato, aks holda sikl tugamasdi).
Future<void> _runTo(WidgetTester tester, double t) async {
  final orb = tester.state<AiParticleOrbState>(find.byType(AiParticleOrb));
  while (orb.now < t) {
    expect(orb.ticking, isTrue, reason: 'the halo rested at ${orb.now} s, before $t s');
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Soat dam olguncha (to'xtaguncha) 50 ms li kadrlar.
Future<void> _runToRest(WidgetTester tester) async {
  final orb = tester.state<AiParticleOrbState>(find.byType(AiParticleOrb));
  for (var i = 0; i < 2000 && orb.ticking; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(orb.ticking, isFalse, reason: 'the halo never rested');
}

/// Chizish buferlari (joy, atlas to'rtburchagi, rang) — ekrandagi kadr.
(Float32List, Float32List, Int32List) _frame(AiParticleOrbState orb) => (
  Float32List.fromList(orb.field.transforms.sublist(0, orb.field.spriteCount * 4)),
  Float32List.fromList(orb.field.rects.sublist(0, orb.field.spriteCount * 4)),
  Int32List.fromList(orb.field.colors.sublist(0, orb.field.spriteCount)),
);

/// Sahifani yopadi (ticker va taymerlar to'xtaydi).
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Chatlar ro'yxati so'rovlarini sanaydi ("tortib yangilash" uchun).
class _CountingRepository extends FakeAiRepository {
  int chatsCalls = 0;

  @override
  Future<List<AiChat>> chats(String clientId, {required bool guest}) {
    chatsCalls++;
    return super.chats(clientId, guest: guest);
  }
}

/// Uzun tarix — ro'yxat halqa ekrandan chiqib ketguncha suriladi.
class _ManyChats extends FakeAiRepository {
  @override
  Future<List<AiChat>> chats(String clientId, {required bool guest}) async => [
    for (var i = 0; i < 40; i++) AiChat(id: 'c$i', title: 'Suhbat $i', lastMessage: 'Oxirgi xabar $i'),
  ];
}

ScrollableState _list(WidgetTester tester) => tester.state<ScrollableState>(
  find
      .descendant(
        of: find.byType(RefreshIndicator),
        matching: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down),
      )
      .first,
);

/// Ilovadagidek tuzilma: AI bo'limi pastki menyu qobig'ida, chat — qobiq
/// ustidagi (ildiz) navigatorda (`app_router.dart`).
GoRouter _shellRouter() {
  final rootKey = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: Routes.ai,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => Scaffold(body: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.ai,
                builder: (_, _) => const AiHomeScreen(),
                routes: [
                  GoRoute(
                    path: ':chatId',
                    parentNavigatorKey: rootKey,
                    builder: (_, s) => AiChatScreen(chatId: s.pathParameters['chatId']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/c/other', builder: (_, _) => const Text('other'))],
          ),
        ],
      ),
    ],
  );
}

Widget _shellApp(GoRouter router) => ProviderScope(
  retry: (_, _) => null,
  overrides: [
    aiRepositoryProvider.overrideWithValue(FakeAiRepository()),
    sessionProvider.overrideWith(SignedInClient.new),
  ],
  child: MaterialApp.router(
    routerConfig: router,
    theme: AppTheme.light(),
    locale: const Locale('uz'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
  ),
);

void main() {
  testWidgets('the entry assembles in assembleDuration and reports it exactly once', (tester) async {
    usePhoneSize(tester);
    var calls = 0;
    await tester.pumpWidget(_orbApp(onAssembled: () => calls++));
    final end = AiParticleOrb.assembleDuration.inMicroseconds / 1e6;
    expect(end, SandField.assembleSeconds);

    await _runTo(tester, end - 0.1);
    expect(calls, 0);
    expect(tester.state<AiParticleOrbState>(find.byType(AiParticleOrb)).assembled, isFalse);
    await _runTo(tester, end + 0.06);
    expect(calls, 1);
    await _runTo(tester, 9);
    expect(calls, 1);
    await _close(tester);
  });

  testWidgets('a tap during the entry scatters the sand; onAssembled waits for that return, once', (tester) async {
    usePhoneSize(tester);
    var calls = 0;
    await tester.pumpWidget(_orbApp(onAssembled: () => calls++));
    final orb = tester.state<AiParticleOrbState>(find.byType(AiParticleOrb));
    await _runTo(tester, 1.0);

    await tester.tapAt(_center + const Offset(_radius, 0));
    expect(orb.bursts, 1);
    final settled = orb.field.settledAt;
    expect(settled, greaterThan(SandField.assembleSeconds + 0.5));

    await _runTo(tester, SandField.assembleSeconds + 0.2);
    expect(calls, 0, reason: 'the original entry end no longer counts');
    await _runTo(tester, settled - 0.1);
    expect(calls, 0);
    await _runTo(tester, settled + 0.1);
    expect(calls, 1);
    // Keyingi portlashlar qayta xabar bermaydi.
    await tester.tapAt(_center);
    expect(orb.bursts, 2);
    await _runTo(tester, orb.field.settledAt + 1);
    expect(calls, 1);
    await _close(tester);
  });

  testWidgets('Reduce Motion: assembled at once and static; a tap does not scatter', (tester) async {
    usePhoneSize(tester);
    var calls = 0;
    await tester.pumpWidget(_orbApp(onAssembled: () => calls++, reduce: true));
    await tester.pump();
    final orb = tester.state<AiParticleOrbState>(find.byType(AiParticleOrb));
    expect(orb.assembled, isTrue);
    expect(calls, 1);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(orb.field.igniteAt(orb.now), 0, reason: 'no permanent glow flash');

    final x = Float64List.fromList(orb.field.x);
    final y = Float64List.fromList(orb.field.y);
    await tester.tapAt(_center + const Offset(_radius, 0));
    await tester.pumpAndSettle();
    expect(orb.bursts, 0);
    expect(orb.field.burstT, double.negativeInfinity);
    expect(orb.field.x, x);
    expect(orb.field.y, y);
    expect(calls, 1);
  });

  testWidgets('AI page: a drag on the ring scrolls / refreshes and never bursts; taps burst only on the ring', (
    tester,
  ) async {
    // Ro'yxat surilsin: ekran pastroq (390 × 700).
    tester.view.physicalSize = const Size(1170, 2100);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final repo = _CountingRepository();
    final router = aiTestRouter(Routes.ai);
    addTearDown(router.dispose);
    await tester.pumpWidget(aiTestApp(router, repo, reduceMotion: false));
    final orbFinder = find.byType(AiParticleOrb);
    final orb = tester.state<AiParticleOrbState>(orbFinder);
    final widget = tester.widget<AiParticleOrb>(orbFinder);
    await _runTo(tester, 4.5);
    expect(orb.assembled, isTrue);
    // "Tortib yangilash" belgisi qum ustida chiziladi (qum uning ichida).
    expect(find.ancestor(of: orbFinder, matching: find.byType(RefreshIndicator)), findsOneWidget);

    final list = _list(tester);
    final ring = tester.getTopLeft(orbFinder) + widget.center;

    // Halqa ustidan tepaga surish — ro'yxat suriladi, qum sochilmaydi.
    await tester.dragFrom(ring + Offset(widget.radius, 0), const Offset(0, -140));
    await tester.pump(const Duration(milliseconds: 50));
    expect(list.position.pixels, greaterThan(20));
    expect(orb.bursts, 0);
    list.position.jumpTo(0);
    await tester.pump(const Duration(milliseconds: 50));

    // Pastga tortish — "tortib yangilash" ishlaydi, qum sochilmaydi.
    final before = repo.chatsCalls;
    await tester.dragFrom(ring, const Offset(0, 320));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(repo.chatsCalls, greaterThan(before));
    expect(orb.bursts, 0);

    // Halqa maydonidan tashqarida bosish — hech narsa.
    await tester.tapAt(Offset(8, ring.dy));
    expect(orb.bursts, 0);

    // Halqa ustida va markazda (salom ustida) bosish — portlash.
    await tester.tapAt(ring + Offset(widget.radius, 0));
    expect(orb.bursts, 1);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(ring);
    expect(orb.bursts, 2);

    await _close(tester);
  });

  testWidgets('a tap that stops a fling does not burst (like list items); a normal tap does', (tester) async {
    usePhoneSize(tester);
    final router = aiTestRouter(Routes.ai);
    addTearDown(router.dispose);
    await tester.pumpWidget(aiTestApp(router, _ManyChats(), reduceMotion: false));
    final orbFinder = find.byType(AiParticleOrb);
    final orb = tester.state<AiParticleOrbState>(orbFinder);
    final widget = tester.widget<AiParticleOrb>(orbFinder);
    await _runTo(tester, 4.5);
    final list = _list(tester);
    final origin = tester.getTopLeft(orbFinder);

    await tester.flingFrom(origin + widget.center + Offset(0, widget.radius * 1.2), const Offset(0, -60), 900);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    expect(list.position.isScrollingNotifier.value, isTrue);
    final ring = origin + widget.center - Offset(0, list.position.pixels);
    await tester.tapAt(ring + Offset(widget.radius, 0));
    expect(orb.bursts, 0);

    // Halqa doim harakatda — `pumpAndSettle` emas, surish to'xtaguncha kadrlar.
    for (var i = 0; i < 200 && list.position.isScrollingNotifier.value; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(list.position.isScrollingNotifier.value, isFalse);
    final still = origin + widget.center - Offset(0, list.position.pixels);
    await tester.tapAt(still + Offset(widget.radius, 0));
    expect(orb.bursts, 1);
    await _close(tester);
  });

  testWidgets('scrolled far away and quiet: the clock stops; it resumes without a jump when the ring is back', (
    tester,
  ) async {
    usePhoneSize(tester);
    final router = aiTestRouter(Routes.ai);
    addTearDown(router.dispose);
    await tester.pumpWidget(aiTestApp(router, _ManyChats(), reduceMotion: false));
    final orb = tester.state<AiParticleOrbState>(find.byType(AiParticleOrb));
    await _runTo(tester, 4.5);
    expect(orb.ticking, isTrue);
    final list = _list(tester);

    list.position.jumpTo(1500);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    expect(orb.ticking, isFalse);
    final stopped = orb.now;
    await tester.pump(const Duration(seconds: 1));
    expect(orb.now, stopped);

    list.position.jumpTo(0);
    expect(orb.ticking, isTrue);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    expect(orb.now - stopped, inInclusiveRange(0, 0.05));
    await _close(tester);
  });

  testWidgets('a quiet halo rests after idleAfter on the very frame it shows; a scroll, a tap and a replay wake it '
      'without a jump', (tester) async {
    usePhoneSize(tester);
    final router = aiTestRouter(Routes.ai);
    addTearDown(router.dispose);
    await tester.pumpWidget(aiTestApp(router, _ManyChats(), reduceMotion: false));
    final orb = tester.state<AiParticleOrbState>(find.byType(AiParticleOrb));
    const idle = 7.0;
    expect(AiParticleOrb.idleAfter, const Duration(seconds: 7));
    // Yig'ilish (3 s) va "yonish" (0,7 s) tugagach yana 7 s.
    expect(orb.restAt, closeTo(SandField.assembleSeconds + 0.7 + idle, 1e-9));
    await _runTo(tester, orb.restAt - 0.3);
    expect(orb.ticking, isTrue, reason: 'alive while the 7 s pass');

    await _runToRest(tester);
    final stopped = orb.now;
    expect(stopped, inInclusiveRange(orb.restAt, orb.restAt + 0.051));
    final shown = _frame(orb);
    // Dam: kadr so'ralmaydi (savol maydonining nuri ham allaqachon tingan),
    // soat yurmaydi, ekrandagi kadr o'zgarmaydi.
    await tester.pump(const Duration(seconds: 3));
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'an idle AI page asks for no frames');
    expect(orb.now, stopped);
    final still = _frame(orb);
    expect(still.$1, shown.$1);
    expect(still.$2, shown.$2);
    expect(still.$3, shown.$3);

    // Surish — shu kadrdan davom etadi (birinchi kadr aynan o'sha).
    final list = _list(tester);
    list.position.jumpTo(40);
    expect(orb.ticking, isTrue);
    await tester.pump(const Duration(milliseconds: 16));
    expect(orb.now, stopped, reason: 'the first frame after waking is the shown one');
    await tester.pump(const Duration(milliseconds: 16));
    expect(orb.now - stopped, inInclusiveRange(0.001, 0.02));
    expect(orb.restAt, closeTo(stopped + idle, 0.02), reason: 'rests again 7 s after the scroll');
    await _runToRest(tester);
    list.position.jumpTo(0);
    await tester.pump(const Duration(milliseconds: 16));
    await _runToRest(tester);

    // Bosish — portlash shu joydan, keyin yana dam.
    final rested = orb.now;
    final widget = tester.widget<AiParticleOrb>(find.byType(AiParticleOrb));
    await tester.tapAt(tester.getTopLeft(find.byType(AiParticleOrb)) + widget.center + Offset(widget.radius, 0));
    expect(orb.bursts, 1);
    expect(orb.ticking, isTrue);
    expect(orb.field.burstT, rested);
    expect(orb.restAt, closeTo(orb.field.quietAt + idle, 1e-9));
    await _runToRest(tester);
    expect(orb.now, greaterThan(orb.field.settledAt));

    // Bo'limga qaytish (qayta yig'ilish) ham uyg'otadi.
    orb.replay();
    expect(orb.ticking, isTrue);
    expect(orb.assembled, isFalse);
    await _runTo(tester, orb.field.settledAt + 0.1);
    expect(orb.assembled, isTrue);
    await _close(tester);
  });

  testWidgets('iOS Reduce Motion (reduceMotion only): assembled at once, still, no frames; a tap does not scatter', (
    tester,
  ) async {
    usePhoneSize(tester);
    var calls = 0;
    await tester.pumpWidget(_orbApp(onAssembled: () => calls++, iosReduce: true));
    await tester.pump();
    final orb = tester.state<AiParticleOrbState>(find.byType(AiParticleOrb));
    expect(orb.assembled, isTrue);
    expect(calls, 1);
    expect(orb.ticking, isFalse);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(orb.field.igniteAt(orb.now), 0);

    await tester.tapAt(_center + const Offset(_radius, 0));
    await tester.pump(const Duration(seconds: 1));
    expect(orb.bursts, 0);
    expect(orb.field.burstT, double.negativeInfinity);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('AI page with iOS Reduce Motion: the halo and the prompt bar light stay still — no frames at rest', (
    tester,
  ) async {
    usePhoneSize(tester);
    final router = aiTestRouter(Routes.ai);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          aiRepositoryProvider.overrideWithValue(_ManyChats()),
          sessionProvider.overrideWith(SignedInClient.new),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          builder: (context, child) =>
              MediaQuery(data: MediaQuery.of(context).copyWith(reduceMotion: true), child: child!),
          theme: AppTheme.light(),
          locale: const Locale('uz'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    final orb = tester.state<AiParticleOrbState>(find.byType(AiParticleOrb));
    expect(orb.assembled, isTrue);
    expect(orb.ticking, isFalse);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);
    await _close(tester);
  });

  testWidgets('a ≤4 GB phone: 5 000 grains assemble the same way and report once', (tester) async {
    usePhoneSize(tester);
    var calls = 0;
    await tester.pumpWidget(_orbApp(onAssembled: () => calls++, grains: SandBudget.lightGrains));
    final orb = tester.state<AiParticleOrbState>(find.byType(AiParticleOrb));
    expect(orb.field.count, SandBudget.lightGrains);
    await _runTo(tester, SandField.assembleSeconds + 0.1);
    expect(calls, 1);
    await tester.tapAt(_center + const Offset(_radius, 0));
    expect(orb.bursts, 1);
    await _runTo(tester, orb.field.settledAt + 0.1);
    expect(calls, 1);
    await _close(tester);
  });

  testWidgets('the grain count follows the device budget unless given', (tester) async {
    usePhoneSize(tester);
    SandBudget.debugGrains = 3000;
    addTearDown(() => SandBudget.debugGrains = null);
    await tester.pumpWidget(_orbApp(onAssembled: () {}));
    expect(tester.state<AiParticleOrbState>(find.byType(AiParticleOrb)).field.count, 3000);
    await _close(tester);
  });

  testWidgets('real shell: back from a chat (root navigator) keeps the ring; back from another tab replays it', (
    tester,
  ) async {
    usePhoneSize(tester);
    final router = _shellRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(_shellApp(router));
    final orb = tester.state<AiParticleOrbState>(find.byType(AiParticleOrb));
    await _runTo(tester, 4.5);
    expect(orb.assembled, isTrue);

    router.push('${Routes.ai}/chat-1');
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    router.pop();
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(orb.assembled, isTrue, reason: 'no replay after a chat');
    expect(orb.field.settledAt, lessThan(orb.now));

    router.go('/c/other');
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    router.go(Routes.ai);
    await tester.pump(const Duration(milliseconds: 16));
    expect(orb.assembled, isFalse, reason: 'the sand gathers again after a tab switch');
    await _runTo(tester, orb.field.settledAt + 0.1);
    expect(orb.assembled, isTrue);
    await _close(tester);
  });

  for (final size in const [Size(844, 390), Size(320, 568)]) {
    testWidgets('AI page builds on a short screen (${size.width.toInt()} × ${size.height.toInt()})', (tester) async {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final router = aiTestRouter(Routes.ai);
      addTearDown(router.dispose);
      await tester.pumpWidget(aiTestApp(router, FakeAiRepository()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final orb = tester.widget<AiParticleOrb>(find.byType(AiParticleOrb));
      expect(orb.radius, greaterThan(50));
      expect(orb.center.dx + orb.radius, lessThanOrEqualTo(size.width));
    });
  }

  testWidgets('atlas: each row is as bright as SandField.rowEnergy says (trails stay energy-continuous)', (
    tester,
  ) async {
    final sums = <double>[];
    await tester.runAsync(() async {
      final atlas = AiParticleOrbState.makeAtlas(const Color(0xFFFFFFFF));
      final bytes = (await atlas.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      for (var k = 0; k < SandField.spriteAspects.length; k++) {
        final top = (k * (SandField.sprite + SandField.spriteGap)).round();
        final width = (SandField.sprite * SandField.spriteAspects[k]).round();
        var sum = 0.0;
        for (var y = top; y < top + SandField.sprite; y++) {
          for (var x = 0; x < width; x++) {
            sum += bytes.getUint8((y * atlas.width + x) * 4 + 3) / 255;
          }
        }
        sums.add(sum);
      }
      atlas.dispose();
    });
    for (var k = 0; k < sums.length; k++) {
      expect(sums[k] / sums[0], closeTo(SandField.rowEnergy[k], SandField.rowEnergy[k] * 0.08), reason: 'row $k');
    }
  });
}
