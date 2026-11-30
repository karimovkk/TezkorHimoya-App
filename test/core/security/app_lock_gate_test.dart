import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/launch/launch_hold.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_controller.dart';
import 'package:tezkor_himoya_app/core/security/biometric_authenticator.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/app_lock_gate.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/incoming_call_pill.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/intro_replica.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_screen.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_panel.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/privacy_cover.dart';

import '../../../test_preview/fakes/app_lock_fakes.dart';

class _Intro extends IntroDoneController {
  _Intro(this.initial);

  final bool initial;

  @override
  bool build() => initial;
}

/// Kontent sahifasi: hisoblagich (holat saqlanishini tekshirish uchun) va matn maydoni.
class _Page extends StatefulWidget {
  const _Page(this.name);

  final String name;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        Text('page ${widget.name}'),
        TextButton(onPressed: () => setState(() => taps++), child: Text('tap ${widget.name} $taps')),
        const TextField(key: ValueKey('field')),
      ],
    ),
  );
}

class _Harness {
  _Harness({MemoryLockStore? store, this.introDone = true, this.session, this.bio})
    : store = store ?? MemoryLockStore(config: fakeLockConfig());

  final bool introDone;
  final SessionState? session;
  final MemoryLockStore store;
  final FakeBio? bio;
  final shield = FakeShield();
  final clock = FakeClock();

  /// Qulf ustidagi qo'ng'iroq qatlami va panel tepasidagi qo'ng'iroq yozuvi.
  Widget? callLayer;
  Widget? callBanner;
  void Function(VoidCallback fn)? rebuild;
  late final GoRouter router = GoRouter(
    initialLocation: '/a/b',
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const _Page('splash')),
      GoRoute(
        path: '/a',
        builder: (_, _) => const _Page('a'),
        routes: [GoRoute(path: 'b', builder: (_, _) => const _Page('b'))],
      ),
    ],
  );
  int revealed = 0;
  bool incomingCall = false;

  Future<ProviderContainer> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          sessionProvider.overrideWith(() => RecordingSession(initial: session)),
          introDoneProvider.overrideWith(() => _Intro(introDone)),
          ...appLockTestOverrides(store: store, shield: shield, clock: clock, fakeBio: bio),
        ],
        child: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return MaterialApp.router(
              theme: AppTheme.light(),
              locale: const Locale('uz'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
              ],
              routerConfig: router,
              builder: (context, child) => AppLockGate(
                incomingCall: incomingCall,
                callLayer: callLayer,
                callBanner: callBanner,
                onRevealed: () => revealed++,
                child: child!,
              ),
            );
          },
        ),
      ),
    );
    return ProviderScope.containerOf(tester.element(find.byType(AppLockGate)));
  }
}

Future<void> _settle(WidgetTester tester, [Duration d = const Duration(seconds: 2)]) async {
  for (var t = Duration.zero; t < d; t += const Duration(milliseconds: 100)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _type(WidgetTester tester, List<int> digits) async {
  for (final d in digits) {
    await tester.tap(find.bySemanticsLabel('$d'));
    await tester.pump(const Duration(milliseconds: 30));
  }
}

/// Kontent (qulf ostida chizilmaydi — oddiy qidiruv uni o'tkazib yuboradi).
Finder _page(String text) => find.text(text, skipOffstage: false);

bool _offstage(WidgetTester tester) => tester
    .widgetList<Offstage>(find.ancestor(of: _page('page b'), matching: find.byType(Offstage, skipOffstage: false)))
    .any((o) => o.offstage);

void main() {
  testWidgets('no lock: no overlay, taps reach the content', (tester) async {
    final h = _Harness(store: MemoryLockStore());
    await h.pump(tester);
    await _settle(tester);
    expect(find.byType(LockScreen), findsNothing);
    expect(find.byType(IntroReplica), findsNothing);
    await tester.tap(find.text('tap b 0'));
    await tester.pump();
    expect(find.text('tap b 1'), findsOneWidget);
  });

  testWidgets('cold start: a slow store keeps the replica, then the lock panel', (tester) async {
    final gate = Completer<void>();
    final h = _Harness(store: MemoryLockStore(config: fakeLockConfig())..readGate = gate);
    final c = await h.pump(tester);
    await tester.pump();
    expect(c.read(appLockProvider).phase, AppLockPhase.checking);
    expect(find.byType(IntroReplica), findsOneWidget, reason: 'slow store → the intro replica');
    expect(_offstage(tester), isTrue);
    expect(c.read(launchHoldProvider), containsAll([appLockHold, appLockLayerHold]));
    gate.complete();
    await _settle(tester);
    expect(find.byType(LockScreen), findsOneWidget);
    expect(find.byType(IntroReplica), findsNothing);
  });

  testWidgets('session restore and intro end in one pump: that very frame is covered', (tester) async {
    // Splash'dan keyingi birinchi kadr: sessiya tiklanishi va kirish animatsiyasi
    // tugashi bir kadrda — kontent o'sha kadrdayoq ko'rinmasligi shart.
    final h = _Harness(introDone: false, session: const SessionState());
    final c = await h.pump(tester);
    await tester.pump();
    expect(_offstage(tester), isFalse, reason: 'no session yet — nothing to lock');
    (c.read(sessionProvider.notifier) as RecordingSession).debugSignIn('u1');
    c.read(introDoneProvider.notifier).done();
    await tester.pump();
    expect(_offstage(tester), isTrue, reason: 'the first frame after the flip hides the content');
    expect(find.byType(IntroReplica).evaluate().isNotEmpty || find.byType(LockScreen).evaluate().isNotEmpty, isTrue);
    await _settle(tester);
    expect(find.byType(LockScreen), findsOneWidget);
  });

  testWidgets('no record at start: the replica fades and the content shows', (tester) async {
    final gate = Completer<void>();
    final h = _Harness(store: MemoryLockStore()..readGate = gate);
    await h.pump(tester);
    await tester.pump();
    expect(find.byType(IntroReplica), findsOneWidget);
    gate.complete();
    await _settle(tester);
    expect(find.byType(IntroReplica), findsNothing);
    expect(_offstage(tester), isFalse);
    expect(h.revealed, 1);
  });

  testWidgets('while locked: no taps, no semantics, no focus; tickers stop after 600 ms', (tester) async {
    final h = _Harness();
    await h.pump(tester);
    await tester.pump();
    await _settle(tester);
    expect(find.byType(LockScreen), findsOneWidget);
    expect(
      tester
          .widget<IgnorePointer>(
            find.ancestor(of: _page('page b'), matching: find.byType(IgnorePointer, skipOffstage: false)).last,
          )
          .ignoring,
      isTrue,
    );
    expect(find.bySemanticsLabel(RegExp('page b')), findsNothing);
    final ticker = tester.widget<TickerMode>(
      find.ancestor(of: _page('page b'), matching: find.byType(TickerMode, skipOffstage: false)).last,
    );
    expect(ticker.enabled, isFalse);
    final ctx = tester.element(_page('page b'));
    expect(AppLockScope.coveringOf(ctx), isTrue);
  });

  testWidgets('unlock: the page, its state and text survive; revealed once', (tester) async {
    final h = _Harness(store: MemoryLockStore());
    final c = await h.pump(tester);
    await _settle(tester);
    await tester.tap(find.text('tap b 0'));
    await tester.enterText(find.byKey(const ValueKey('field')), 'matn');
    await tester.pump();
    final state = tester.state(find.byType(_Page).last);
    // Qulf yoqiladi va ilova fonga o'tib qaytadi.
    await c.read(appLockProvider.notifier).enable(Uint8List.fromList([1, 3, 5, 7]));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _settle(tester);
    expect(c.read(appLockProvider).phase, AppLockPhase.locked);
    expect(find.byType(LockScreen), findsOneWidget);
    expect(find.byType(EditableText, skipOffstage: false), findsWidgets);
    expect(FocusManager.instance.primaryFocus?.context?.widget is EditableText, isFalse, reason: 'focus dropped');

    final revealed = h.revealed;
    await _type(tester, [1, 3, 5, 7]);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(LockScreen), findsOneWidget, reason: 'mid-exit');
    expect(_offstage(tester), isFalse, reason: 'the content is painted under the fading panel');
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LockScreen), findsNothing);
    await tester.pump(const Duration(milliseconds: 120));
    expect(h.revealed, revealed + 1);
    expect(find.text('tap b 1'), findsOneWidget);
    expect(find.text('matn'), findsOneWidget);
    expect(identical(tester.state(find.byType(_Page).last), state), isTrue);
    expect(h.router.state.uri.toString(), '/a/b');
  });

  testWidgets('unlock: the native tab bar comes back with the content (not after the panel)', (tester) async {
    final h = _Harness();
    await h.pump(tester);
    await _settle(tester);
    bool covering() => AppLockScope.coveringOf(tester.element(_page('page b')));
    expect(covering(), isTrue);
    await _type(tester, [1, 3, 5, 7]);
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.byType(LockScreen), findsOneWidget, reason: 'the unlock exit is running');
    expect(covering(), isFalse);
  });

  testWidgets('a cover during the unlock exit still releases the hold and reveals once', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      final h = _Harness();
      final c = await h.pump(tester);
      await _settle(tester);
      expect(c.read(launchHoldProvider), contains(appLockLayerHold));
      final revealed = h.revealed;
      await _type(tester, [1, 3, 5, 7]);
      expect(c.read(appLockProvider).phase, AppLockPhase.open);
      // Qulf ochilayotganda (540 ms) boshqaruv markazi tortildi (iOS: inactive).
      await tester.pump(const Duration(milliseconds: 200));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await _settle(tester, const Duration(milliseconds: 600));
      expect(find.byType(PrivacyCover), findsOneWidget);
      // Fonga o'tmasdan qaytdi.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _settle(tester);
      expect(find.byType(PrivacyCover), findsNothing);
      expect(c.read(launchHoldProvider), isNot(contains(appLockLayerHold)), reason: 'the hold is released');
      expect(h.revealed, revealed + 1, reason: 'onRevealed once');
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('Android: the cover is built on inactive, while frames still run', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      final h = _Harness(store: MemoryLockStore());
      final c = await h.pump(tester);
      await _settle(tester);
      await c.read(appLockProvider.notifier).enable(Uint8List.fromList([1, 3, 5, 7]));
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      expect(SchedulerBinding.instance.framesEnabled, isTrue);
      await tester.pump();
      expect(find.byType(PrivacyCover), findsOneWidget, reason: 'painted before onStop hides the app');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _settle(tester, const Duration(milliseconds: 400));
      expect(find.byType(PrivacyCover), findsNothing);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('iOS resume: the entrance waits until the native cover is gone', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      final h = _Harness(store: MemoryLockStore());
      final c = await h.pump(tester);
      await _settle(tester);
      await c.read(appLockProvider.notifier).enable(Uint8List.fromList([1, 3, 5, 7]));
      await tester.pump();
      for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      double titleOpacity() => tester
          .widget<Opacity>(
            find.ancestor(of: find.text(keepHyphenated('PIN-kodni kiriting')), matching: find.byType(Opacity)).first,
          )
          .opacity;
      expect(find.byType(LockScreen), findsOneWidget);
      expect(titleOpacity(), 0, reason: 'still the cover look under the native cover');
      await _settle(tester, const Duration(seconds: 1));
      expect(titleOpacity(), 1);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('back while locked changes nothing; after unlock it pops', (tester) async {
    final h = _Harness();
    final c = await h.pump(tester);
    await _settle(tester);
    expect(find.byType(LockScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(h.router.state.uri.toString(), '/a/b');
    await _type(tester, [1, 3, 5, 7]);
    await _settle(tester, const Duration(seconds: 1));
    expect(c.read(appLockProvider).phase, AppLockPhase.open);
    await tester.binding.handlePopRoute();
    await _settle(tester, const Duration(seconds: 1));
    expect(h.router.state.uri.toString(), '/a');
  });

  testWidgets('predictive back: system on the keypad, ours on "forgot", the router after unlock', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final calls = <bool>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.setFrameworkHandlesBack') calls.add(call.arguments as bool);
      return null;
    });
    try {
      final h = _Harness();
      await h.pump(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _settle(tester);
      expect(calls.last, isFalse, reason: 'keypad → the system handles back');
      await tester.tap(find.text(keepHyphenated('PIN-kodni unutdingizmi?')));
      await _settle(tester, const Duration(milliseconds: 600));
      expect(calls.last, isTrue);
      await tester.binding.handlePopRoute();
      await _settle(tester, const Duration(milliseconds: 600));
      expect(calls.last, isFalse, reason: 'back closed "forgot"');
      await _type(tester, [1, 3, 5, 7]);
      await _settle(tester, const Duration(seconds: 1));
      expect(calls.last, isTrue, reason: '/a/b can pop');
    } finally {
      debugDefaultTargetPlatformOverride = null;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null);
    }
  });

  testWidgets('iOS: inactive → privacy cover; resumed without hiding → it fades, no lock', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      final h = _Harness(store: MemoryLockStore());
      final c = await h.pump(tester);
      await _settle(tester);
      await c.read(appLockProvider.notifier).enable(Uint8List.fromList([1, 3, 5, 7]));
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.byType(PrivacyCover), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _settle(tester, const Duration(milliseconds: 400));
      expect(find.byType(PrivacyCover), findsNothing);
      expect(c.read(appLockProvider).phase, AppLockPhase.open);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('sign-out under the panel: it stays ≥ 600 ms, then fades', (tester) async {
    final h = _Harness();
    final c = await h.pump(tester);
    await _settle(tester);
    await (c.read(sessionProvider.notifier) as RecordingSession).signOut();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(LockScreen), findsOneWidget);
    await _settle(tester, const Duration(seconds: 1));
    expect(find.byType(LockScreen), findsNothing);
  });

  testWidgets('the terminal panel survives the sign-out until "Tushunarli"', (tester) async {
    final h = _Harness(store: MemoryLockStore(config: fakeLockConfig(), attempts: null));
    final c = await h.pump(tester);
    await _settle(tester);
    for (var i = 0; i < 4; i++) {
      await _type(tester, [2, 4, 6, 9]);
      await _settle(tester, const Duration(seconds: 1));
    }
    // 5–9: kutishlarni soat bilan o'tkazib yuboramiz.
    for (var i = 0; i < 6; i++) {
      final left = c.read(appLockProvider.notifier).cooldownRemaining();
      h.clock.advance(left);
      await _settle(tester, left + const Duration(milliseconds: 100));
      await _type(tester, [2, 4, 6, 9]);
      await _settle(tester, const Duration(seconds: 1));
      if (c.read(appLockProvider).terminal) break;
    }
    expect(c.read(appLockProvider).terminal, isTrue);
    await _settle(tester, const Duration(seconds: 2));
    expect(find.text(keepHyphenated('Tushunarli')), findsOneWidget);
    await tester.tap(find.text('Tushunarli'));
    await _settle(tester);
    expect(find.byType(LockScreen), findsNothing);
  });

  testWidgets('a call layer covers the panel: the PIN pad cannot be tapped and is out of semantics', (tester) async {
    var taps = 0;
    final h = _Harness()
      ..callLayer = ColoredBox(
        color: const Color(0xFF000000),
        child: Center(
          child: TextButton(onPressed: () => taps++, child: const Text('call layer')),
        ),
      );
    await h.pump(tester);
    await _settle(tester);
    expect(find.text('call layer'), findsOneWidget);
    expect(find.byType(LockScreen), findsOneWidget, reason: 'the panel stays under the call (state kept)');
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('5'), findsNothing, reason: 'the keypad is hidden from screen readers');
    semantics.dispose();
    await tester.tap(find.text('call layer'));
    expect(taps, 1);

    // Qatlam yig'ildi ("Qulfni ochish") — klaviatura ishlaydi.
    h.rebuild!(() => h.callLayer = null);
    await _settle(tester);
    expect(find.text('call layer'), findsNothing);
    await _type(tester, [1, 3, 5, 7]);
    await _settle(tester);
    expect(find.byType(LockScreen), findsNothing, reason: 'unlocked');
  });

  testWidgets('the call banner takes the incoming pill\'s place on the panel', (tester) async {
    final h = _Harness()
      ..incomingCall = true
      ..callBanner = const Text('back to call');
    await h.pump(tester);
    await _settle(tester);
    expect(find.text('back to call'), findsOneWidget);
    expect(find.byType(IncomingCallPill), findsNothing);
  });

  testWidgets('no automatic Face ID prompt over the call; it comes when the call layer is folded away', (tester) async {
    final bio = FakeBio(support: const BiometricSupport(BioKind.face, BioStatus.ready));
    final h = _Harness(
      store: MemoryLockStore(config: fakeLockConfig(biometric: true)),
      bio: bio,
    )..callLayer = const ColoredBox(color: Color(0xFF000000));
    await h.pump(tester);
    await _settle(tester, const Duration(seconds: 3));
    expect(bio.prompts, 0, reason: 'answer/decline must not be covered by the system prompt');

    h.rebuild!(() => h.callLayer = null);
    await _settle(tester, const Duration(seconds: 2));
    expect(bio.prompts, 1);
  });

  testWidgets('incoming call pill only while locked', (tester) async {
    final h = _Harness()..incomingCall = true;
    await h.pump(tester);
    await _settle(tester);
    expect(find.byType(IncomingCallPill), findsOneWidget);
    await _type(tester, [1, 3, 5, 7]);
    await _settle(tester);
    expect(find.byType(IncomingCallPill), findsNothing);
  });
}
