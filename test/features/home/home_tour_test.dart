import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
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
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/coach_mark.dart';
import 'package:tezkor_himoya_app/core/widgets/hand_drawn_arrow.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';
import 'package:tezkor_himoya_app/core/widgets/service_grid.dart';
import 'package:tezkor_himoya_app/features/home/data/home_repository.dart';
import 'package:tezkor_himoya_app/features/home/data/models/home_order.dart';
import 'package:tezkor_himoya_app/features/home/logic/home_tour.dart';
import 'package:tezkor_himoya_app/features/home/ui/home_screen.dart';
import 'package:tezkor_himoya_app/features/home/ui/tour/home_tour.dart';
import 'package:tezkor_himoya_app/features/home/ui/tour/robot_companion.dart';
import 'package:tezkor_himoya_app/core/widgets/robot/tour_art.dart';
import 'package:tezkor_himoya_app/features/home/ui/tour/tour_intro_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/robot/tour_robot.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/home_ai_input.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/home_banner_carousel.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import '../../helpers/app_harness.dart';

class _FakeHomeRepo implements HomeRepository {
  @override
  Future<List<HomeOrder>> activeOrders() async => [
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

class _ClientSession extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u-client', 'role': 'client', 'name': 'Ali Valiyev', 'lexgo_id': 'TH-100777'}),
  );
}

/// An advocate: the role policy closes every client page — every "Xizmatlar" card among them.
class _AdvocateSession extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({
      'id': 'u-adv',
      'role': 'advokat',
      'name': 'Test Advokat',
      'lexgo_id': 'TH-200001',
      'account_status': 'active',
    }),
  );
}

/// Staff (call centre): every app page leads to "use the web" — no "Xizmatlar" card at all.
class _StaffSession extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u-staff', 'role': 'call_center', 'name': 'Operator', 'lexgo_id': 'TH-300001'}),
  );
}

class _NoBadges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts();
}

class _Socket implements UserSocket {
  @override
  Stream<Map<String, dynamic>> get events => const Stream.empty();

  @override
  Stream<void> get reconnected => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// iPhone 15/16 Pro: 393 × 852 pt, 59 pt status bar, 34 pt home indicator.
const _screen = Size(393, 852);
const _statusBar = 59.0;
const _homeBar = 34.0;

const _frame = Duration(milliseconds: 50);

/// Pumps 50 ms frames for [d] (timers fire in order, every awaited frame arrives).
Future<void> _run(WidgetTester tester, Duration d) async {
  for (var t = Duration.zero; t < d; t += _frame) {
    await tester.pump(_frame);
  }
}

/// Pumps frames until [f] is found; fails after [timeout]. Returns how long it took.
Future<Duration> _until(WidgetTester tester, Finder f, {Duration timeout = const Duration(seconds: 10)}) async {
  var t = Duration.zero;
  while (f.evaluate().isEmpty) {
    if (t >= timeout) fail('Not shown within ${timeout.inMilliseconds} ms: $f');
    await tester.pump(_frame);
    t += _frame;
  }
  return t;
}

/// Unmounts everything: the binding then checks that no timer is left behind.
Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Home inside GoRouter (any other route shows `route:<uri>`), the tour switched [enabled].
Future<Prefs> _pump(
  WidgetTester tester, {
  Map<String, Object> prefs = const {},
  bool shownThisLaunch = false,
  bool enabled = true,
  SessionController Function() session = _ClientSession.new,
  Widget Function(Widget home)? wrap,
  Size screen = _screen,
  double statusBar = _statusBar,
  double homeBar = _homeBar,
  Locale locale = const Locale('uz'),
  GoRouterRedirect? redirect,
  Listenable? refresh,
  bool reduce = false,
}) async {
  if (reduce) {
    // "Harakatni kamaytirish" (Android "Animatsiyalarni o'chirish"): ekran o'quvchi emas — tanishtiruv ochiladi.
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  tester.view.physicalSize = screen * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = FakeViewPadding(top: statusBar * 3, bottom: homeBar * 3);
  tester.view.viewPadding = FakeViewPadding(top: statusBar * 3, bottom: homeBar * 3);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(prefs);
  final p = Prefs(await SharedPreferences.getInstance());
  if (shownThisLaunch) await p.setHomeTourDone();
  Widget target(GoRouterState s) => Scaffold(body: Text('route:${s.uri}'));
  final router = GoRouter(
    initialLocation: Routes.clientHome,
    redirect: redirect,
    refreshListenable: refresh,
    routes: [
      GoRoute(path: Routes.clientHome, builder: (_, _) => wrap?.call(const HomeScreen()) ?? const HomeScreen()),
      GoRoute(path: '/:a', builder: (_, s) => target(s)),
      GoRoute(path: '/:a/:b', builder: (_, s) => target(s)),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        homeRepositoryProvider.overrideWithValue(_FakeHomeRepo()),
        sessionProvider.overrideWith(session),
        badgesProvider.overrideWith(_NoBadges.new),
        userSocketProvider.overrideWithValue(_Socket()),
        prefsProvider.overrideWithValue(p),
        homeTourEnabledProvider.overrideWithValue(enabled),
      ],
      child: MaterialApp.router(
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
  return p;
}

Finder get _sheet => find.byType(TourIntroSheet);
Finder get _coach => find.byType(CoachMarkView);
Finder get _list => find.descendant(of: find.byType(HomeScreen), matching: find.byType(Scrollable)).first;

/// The widget keyed with the tour's `GlobalKey(debugLabel: label)` (`[GlobalKey#1a2b3 label]`).
Finder _keyed(String label) => find.byWidgetPredicate((w) => w.key is GlobalKey && '${w.key}'.endsWith(' $label]'));

/// The tour's cards in "Xizmatlar" (each pointer holds one card only, 2026-11-21): "Xizmatlar", "Avtoavariya (YTH)",
/// "Tezkor navbatchi advokat" and "Shoshilinch yordam" (SOS).
Finder get _servicesCard => _keyed('home-tour-services');
Finder get _trafficCard => _keyed('home-tour-traffic');
Finder get _urgentCard => _keyed('home-tour-urgent');
Finder get _sosCard => _keyed('home-tour-sos');
Finder get _dots => find.descendant(of: _coach, matching: find.byType(AnimatedContainer));

ScrollPosition _scroll(WidgetTester tester) => tester.state<ScrollableState>(_list).position;
CoachMarkView _shown(WidgetTester tester) => tester.widget<CoachMarkView>(_coach);

HandDrawnArrowPainter _arrow(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.descendant(of: _coach, matching: find.byType(CustomPaint)))
    .map((c) => c.painter)
    .whereType<HandDrawnArrowPainter>()
    .single;

String _assetOf(Image i) {
  final image = i.image;
  return ((image is ResizeImage ? image.imageProvider : image) as AssetImage).assetName;
}

/// The AI input's running light on Home (0 — none, 0..1 — running a lap).
Animation<double> _aiLight(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(of: find.byType(HomeAiInput), matching: find.byType(CustomPaint)).first,
  );
  // ignore: avoid_dynamic_calls
  return (paint.foregroundPainter! as dynamic).progress as Animation<double>;
}

/// The banners' page controller on Home.
PageController _banners(WidgetTester tester) => tester.widget<PageView>(find.byType(PageView)).controller!;

/// The robot standing under the target in the pointer.
Finder get _pointerRobot => find.descendant(of: _coach, matching: find.byType(TourRobot));

/// The robot's pointing hand: its fingertip and the way the finger points, on screen.
({Offset tip, Offset dir}) _finger(WidgetTester tester) {
  final hand = find.descendant(
    of: _pointerRobot,
    matching: find.byWidgetPredicate((w) => w is Image && _assetOf(w) == TourArt.robotPoint),
  );
  final box = tester.renderObject<RenderBox>(hand);
  final s = box.size;
  final tip = box.localToGlobal(Offset(s.width * TourArt.robotPointTip.dx, s.height * TourArt.robotPointTip.dy));
  final along = box.localToGlobal(const Offset(1, 0)) - box.localToGlobal(Offset.zero);
  return (tip: tip, dir: along / along.distance);
}

/// On-screen bounds of what [f] finds (rotations and scales included).
List<Rect> _bounds(WidgetTester tester, Finder f) => [
  for (final e in f.evaluate())
    MatrixUtils.transformRect((e.renderObject! as RenderBox).getTransformTo(null), Offset.zero & e.size!),
];

/// The pointer's robot never points back over its own head (2026-11-21: the first card, "Xizmatlar", is up-left of
/// it — the hand used to turn over the visor and the earpiece, the arrow seemed to come out of the head): the hand
/// leans right at least [RobotLayout.minLean], the fingertip and the arrow's start are clear of the head.
void _expectClearOfHead(WidgetTester tester, String why) {
  final finger = _finger(tester);
  final head = _bounds(
    tester,
    find.descendant(
      of: _pointerRobot,
      matching: find.byWidgetPredicate((w) => w is Image && _assetOf(w) == TourArt.robotHead),
    ),
  ).single;
  expect(finger.dir.dx, greaterThanOrEqualTo(RobotLayout.minLean - 0.02), reason: '$why: the hand leans right');
  expect(head.contains(finger.tip), isFalse, reason: '$why: the fingertip is on the head');
  expect(head.contains(_arrow(tester).from), isFalse, reason: '$why: the arrow starts on the head');
}

/// Layout runs whose pointer text had to scroll in its place (printed at the end — the fallback is rare).
final _scrolledTexts = <String>[];

/// The pointer has one button only — the white "Keyingisi" / "Tushunarli" (2026-11-21, the owner: "Orqaga" and
/// "Keyin ko'raman" under it — "kerak emas, dizaynni buzyapti"). Going back stays: a swipe to the right, system back.
void _expectOnlyAction(WidgetTester tester, AppLocalizations l, String why) {
  final coach = _shown(tester);
  expect(coach.skip, isNull, reason: '$why: no "Keyin ko\'raman"');
  expect(coach.backButton, isFalse, reason: '$why: no "Orqaga" button');
  for (final gone in [l.homeTourLater, l.commonBack]) {
    expect(
      find.descendant(of: _coach, matching: find.text(gone)),
      findsNothing,
      reason: '$why: "$gone"',
    );
  }
  final buttons = find.descendant(of: _coach, matching: find.byWidgetPredicate((w) => w is ButtonStyleButton));
  expect(buttons, findsOneWidget, reason: '$why: the white button alone');
  expect(tester.widget(buttons), isA<FilledButton>(), reason: why);
  expect(
    find.descendant(of: buttons, matching: find.text(coach.action)),
    findsOneWidget,
    reason: why,
  );
}

/// The pointer bubble's sideways offset over [text] (text, buttons and robot follow a swiping finger).
double _sideways(WidgetTester tester, String text) => tester
    .widgetList<Transform>(
      find.ancestor(
        of: find.descendant(of: _coach, matching: find.text(text)),
        matching: find.byType(Transform),
      ),
    )
    .fold(0.0, (x, t) => x + t.transform.getTranslation().x);

/// A slow horizontal swipe across the pointer (right — back, left — next).
Future<void> _swipe(WidgetTester tester, double dx) => tester.drag(_coach, Offset(dx, 0));

/// Waits for the sheet (it is due 1.2 s after Home appears) and lets it finish coming in.
Future<void> _openSheet(WidgetTester tester) async {
  await _until(tester, _sheet, timeout: const Duration(milliseconds: 1300));
  await _run(tester, const Duration(milliseconds: 1600));
}

/// Records the haptics sent to the platform.
List<String> _haptics(WidgetTester tester) {
  final calls = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') calls.add('${call.arguments}');
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return calls;
}

/// Never split mid-word: the longest word of [f]'s text fits the width it was given.
void _expectWholeWords(WidgetTester tester, Finder f, String why) {
  final p = tester.renderObject<RenderParagraph>(f);
  expect(p.getMinIntrinsicWidth(double.infinity), lessThanOrEqualTo(p.constraints.maxWidth + 0.5), reason: why);
}

typedef _Phone = ({String name, Size size, double top, double bottom});

/// The project's layout range: 320–430 pt (status bar `top`, home indicator `bottom`).
const _phones = <_Phone>[
  (name: '320x568 (iPhone SE 1)', size: Size(320, 568), top: 20, bottom: 0),
  (name: '375x667 (iPhone SE 3)', size: Size(375, 667), top: 20, bottom: 0),
  (name: '393x852 (iPhone 16 Pro)', size: Size(393, 852), top: 59, bottom: 34),
  (name: '430x932 (iPhone 16 Pro Max)', size: Size(430, 932), top: 59, bottom: 34),
];

void _textScale(WidgetTester tester, double scale) {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// The intro sheet on [phone]: no overflow, the robot below the status bar, "Show me" on screen and working.
Future<void> _expectSheetWorks(WidgetTester tester, _Phone phone, String lang, double scale) async {
  final why = '${phone.name}, $lang, text x$scale';
  tester.view.physicalSize = phone.size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = FakeViewPadding(top: phone.top * 3, bottom: phone.bottom * 3);
  addTearDown(tester.view.reset);
  _textScale(tester, scale);
  final l = await AppLocalizations.delegate.load(Locale(lang));
  bool? result;
  await tester.pumpWidget(
    appHarness(
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async => result = await showTourIntroSheet(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
      locale: Locale(lang),
    ),
  );
  await tester.tap(find.text('open'));
  await _run(tester, const Duration(milliseconds: 1800));
  expect(tester.takeException(), isNull, reason: '$why: the sheet overflows');
  for (final t in [l.homeTourTitle, l.homeTourText]) {
    _expectWholeWords(tester, find.text(t), '$why: $t');
  }
  final start = find.text(l.homeTourStart);
  await tester.ensureVisible(start); // a scrolling sheet may bring it up
  await _run(tester, const Duration(milliseconds: 300));
  expect(tester.getRect(start).bottom, lessThanOrEqualTo(phone.size.height - phone.bottom), reason: '$why: "Show me"');
  final head = find.descendant(
    of: find.byType(TourRobot),
    matching: find.byWidgetPredicate((w) => w is Image && _assetOf(w) == TourArt.robotHead),
  );
  expect(
    _bounds(tester, head).single.top,
    greaterThanOrEqualTo(phone.top),
    reason: '$why: the robot under the status bar',
  );
  await tester.tap(start);
  await _run(tester, const Duration(milliseconds: 700));
  expect(result, isTrue, reason: why);
  await _end(tester);
}

void main() {
  late AppLocalizations l;

  // Real fonts: the pointer text and the sheet have their real size (layout checks).
  setUpAll(() async {
    await loadPreviewFonts();
    l = await AppLocalizations.delegate.load(const Locale('uz'));
  });

  /// "Show me" on the sheet → the first pointer has finished coming in.
  Future<void> startPointers(WidgetTester tester) async {
    await tester.tap(find.text(l.homeTourStart));
    await _until(tester, _coach);
    await _run(tester, const Duration(milliseconds: 1600));
    expect(_sheet, findsNothing);
  }

  /// The pointer's robot: under the target and left of the text; it looks and points where the arrow
  /// ends, and the arrow is drawn from its fingertip, carrying on the finger's line.
  void expectRobotPoints(WidgetTester tester, {required Rect at, required String text}) {
    final robot = tester.widget<TourRobot>(_pointerRobot);
    final box = tester.getRect(_pointerRobot);
    final arrow = _arrow(tester);
    expect(robot.gesture, RobotGesture.point);
    expect(robot.appear, 1);
    expect(box.top, greaterThan(at.bottom), reason: 'the robot stands under the target');
    expect(tester.getRect(find.text(text)).left, greaterThanOrEqualTo(box.right), reason: 'the text is on its right');
    expect(robot.aim, offsetMoreOrLessEquals(arrow.to - box.topLeft, epsilon: 0.01));
    final finger = _finger(tester);
    expect((arrow.from - finger.tip).distance, lessThan(12), reason: 'the arrow starts at the fingertip');
    expect(arrow.leave!.dx * finger.dir.dx + arrow.leave!.dy * finger.dir.dy, greaterThan(0.99));
    expect(finger.dir.dy, lessThan(0), reason: 'the finger points up, at the target');
    _expectClearOfHead(tester, text);
  }

  group('when the tour opens', () {
    testWidgets('enabled and not shown yet: the sheet opens 1.2 s after Home appears; marked only once answered', (
      tester,
    ) async {
      final prefs = await _pump(tester);
      await _run(tester, const Duration(milliseconds: 1150));
      expect(_sheet, findsNothing);
      expect(prefs.homeTourDone, isFalse);

      await _run(tester, const Duration(milliseconds: 100));
      expect(_sheet, findsOneWidget);
      expect(find.text(l.homeTourTitle), findsOneWidget);
      // Saved only when the user answers the sheet, not when it merely appears.
      expect(prefs.homeTourDone, isFalse);
      expect(_coach, findsNothing, reason: 'the pointers come only after "Show me"');
      await _run(tester, const Duration(milliseconds: 1600));
      await tester.tap(find.text(l.homeTourStart));
      await tester.pump();
      expect(prefs.homeTourDone, isTrue, reason: '"Show me" is an answer');
      await _run(tester, const Duration(seconds: 3));
      await _end(tester);
    });

    testWidgets('already shown in this launch: it never opens again', (tester) async {
      final prefs = await _pump(tester, shownThisLaunch: true);
      await _run(tester, const Duration(seconds: 10));
      expect(_sheet, findsNothing);
      expect(_coach, findsNothing);
      expect(prefs.homeTourDone, isTrue);
      await _end(tester);
    });

    // Foydalanuvchi talabi (2026-11-17): ilova to'liq yopilib qayta ochilganda yana chiqsin.
    testWidgets('a new launch shows it again (a flag saved by an older version is ignored)', (tester) async {
      final prefs = await _pump(tester, prefs: {'home_tour_done': true});
      expect(prefs.homeTourDone, isFalse, reason: 'not persisted: every launch starts fresh');
      await _run(tester, const Duration(seconds: 3));
      expect(_sheet, findsOneWidget);
      await _end(tester);
    });

    testWidgets('disabled (widget tests, design tours): nothing opens and nothing is marked', (tester) async {
      final prefs = await _pump(tester, enabled: false);
      await _run(tester, const Duration(seconds: 10));
      expect(_sheet, findsNothing);
      expect(prefs.homeTourDone, isFalse);
      await _end(tester);
    });

    test('the provider is off under flutter test by design', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(homeTourEnabledProvider), isFalse);
    });

    testWidgets('a dialog on top: no sheet while it stays (checked again every 3 s), then within 3 s after it closes', (
      tester,
    ) async {
      final prefs = await _pump(tester);
      await _run(tester, const Duration(milliseconds: 500));
      unawaited(
        showDialog<void>(
          context: tester.element(find.byType(HomeScreen)),
          builder: (_) => const AlertDialog(content: Text('busy')),
        ),
      );
      // Due at 1.2 s, checked again at 4.2 s — the dialog is still there both times.
      await _run(tester, const Duration(milliseconds: 4500));
      expect(find.text('busy'), findsOneWidget);
      expect(_sheet, findsNothing);
      expect(prefs.homeTourDone, isFalse);

      Navigator.of(tester.element(find.text('busy'))).pop();
      final waited = await _until(tester, _sheet, timeout: const Duration(seconds: 3));
      expect(waited, lessThanOrEqualTo(const Duration(seconds: 3)));
      expect(prefs.homeTourDone, isFalse, reason: 'not answered yet');
      await _end(tester);
    });

    testWidgets('the keyboard open (inside the shell, whose Scaffold hides it from the page): no sheet until it '
        'closes, then within 3 s', (tester) async {
      // Like the app's shell: its Scaffold removes the keyboard from the page's MediaQuery.
      final prefs = await _pump(
        tester,
        wrap: (home) => Scaffold(body: home, bottomNavigationBar: const SizedBox(height: 80)),
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
      await tester.pump();
      expect(MediaQuery.viewInsetsOf(tester.element(find.byType(HomeScreen))).bottom, 0);
      await _run(tester, const Duration(milliseconds: 4500));
      expect(_sheet, findsNothing);
      expect(prefs.homeTourDone, isFalse);

      tester.view.resetViewInsets();
      final waited = await _until(tester, _sheet, timeout: const Duration(seconds: 3));
      expect(waited, lessThanOrEqualTo(const Duration(seconds: 3)));
      await _end(tester);
    });

    testWidgets('typing in the AI input (focused, no keyboard insets): no sheet until it loses focus', (tester) async {
      final prefs = await _pump(tester);
      await _run(tester, const Duration(milliseconds: 300));
      final field = find.descendant(of: find.byType(HomeAiInput), matching: find.byType(EditableText));
      await tester.tap(field);
      await _run(tester, const Duration(milliseconds: 4500));
      expect(tester.widget<EditableText>(field).focusNode.hasFocus, isTrue);
      expect(_sheet, findsNothing);
      expect(prefs.homeTourDone, isFalse);

      FocusManager.instance.primaryFocus?.unfocus();
      await _until(tester, _sheet, timeout: const Duration(seconds: 3));
      await _end(tester);
    });

    testWidgets('a screen reader on: no tour, but it is marked shown', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        accessibleNavigation: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final prefs = await _pump(tester);
      await _run(tester, const Duration(seconds: 3));
      expect(_sheet, findsNothing);
      expect(_coach, findsNothing);
      expect(prefs.homeTourDone, isTrue);
      await _end(tester);
    });

    testWidgets('a redirect (consent gate) removes the sheet unanswered: not marked, offered again on return', (
      tester,
    ) async {
      final gate = ValueNotifier(false);
      addTearDown(gate.dispose);
      final prefs = await _pump(
        tester,
        refresh: gate,
        redirect: (_, s) {
          if (gate.value) return s.uri.path == '/consents' ? null : '/consents';
          return s.uri.path == '/consents' ? Routes.clientHome : null;
        },
      );
      await _openSheet(tester);
      gate.value = true;
      await _run(tester, const Duration(seconds: 2));
      expect(_sheet, findsNothing);
      expect(find.text('route:/consents'), findsOneWidget);
      expect(prefs.homeTourDone, isFalse, reason: 'removed without an answer: not seen');

      gate.value = false;
      await _until(tester, find.byType(HomeScreen), timeout: const Duration(seconds: 2));
      await _until(tester, _sheet, timeout: const Duration(seconds: 3));
      await _run(tester, const Duration(milliseconds: 1600));
      expect(prefs.homeTourDone, isFalse);
      await tester.tap(find.byTooltip(MaterialLocalizations.of(tester.element(_sheet)).closeButtonTooltip));
      await tester.pump();
      expect(prefs.homeTourDone, isTrue);
      await _run(tester, const Duration(seconds: 1));
      await _end(tester);
    });

    testWidgets('Home hidden (another tab) when it is due: no sheet until it is shown again, then 1.2 s later', (
      tester,
    ) async {
      final shown = ValueNotifier(true);
      addTearDown(shown.dispose);
      final prefs = await _pump(
        tester,
        wrap: (home) => ValueListenableBuilder<bool>(
          valueListenable: shown,
          builder: (_, v, child) => TickerMode(enabled: v, child: child!),
          child: home,
        ),
      );
      await _run(tester, const Duration(milliseconds: 500));
      shown.value = false;
      await _run(tester, const Duration(seconds: 6));
      expect(_sheet, findsNothing);
      expect(prefs.homeTourDone, isFalse);

      shown.value = true;
      await _run(tester, const Duration(milliseconds: 1100));
      expect(_sheet, findsNothing, reason: 'the page settles first, like on the first visit');
      await _until(tester, _sheet, timeout: const Duration(milliseconds: 300));
      expect(prefs.homeTourDone, isFalse, reason: 'not answered yet');
      await _end(tester);
    });
  });

  group('the intro sheet', () {
    testWidgets('the × closes it: no pointers follow and it is not offered again', (tester) async {
      final prefs = await _pump(tester);
      await _openSheet(tester);
      await tester.tap(find.descendant(of: _sheet, matching: find.byType(IconButton)));
      await _run(tester, const Duration(seconds: 2));
      expect(_sheet, findsNothing);
      expect(_coach, findsNothing);
      expect(prefs.homeTourDone, isTrue);
      await _run(tester, const Duration(seconds: 8));
      expect(_sheet, findsNothing);
      expect(_coach, findsNothing);
      await _end(tester);
    });

    testWidgets('a tap outside closes it the same way', (tester) async {
      await _pump(tester);
      await _openSheet(tester);
      // On the dimmed page, above the sheet and the robot standing on it.
      const outside = Offset(196, _statusBar + 40);
      expect(
        tester.getRect(find.descendant(of: _sheet, matching: find.byType(TourRobot))).top,
        greaterThan(outside.dy),
      );
      await tester.tapAt(outside);
      await _run(tester, const Duration(seconds: 2));
      expect(_sheet, findsNothing);
      expect(_coach, findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      await _end(tester);
    });

    testWidgets('showTourIntroSheet: "Show me" gives true; the ×, a tap outside and back give false; removal null', (
      tester,
    ) async {
      tester.view.physicalSize = _screen * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final results = <bool?>[];
      await tester.pumpWidget(
        appHarness(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async => results.add(await showTourIntroSheet(context)),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      Future<void> open() async {
        await tester.tap(find.text('open'));
        await _until(tester, _sheet);
        await _run(tester, const Duration(milliseconds: 1600));
      }

      Future<void> closed() async {
        await _run(tester, const Duration(milliseconds: 700));
        expect(_sheet, findsNothing);
      }

      await open();
      await tester.tap(find.text(l.homeTourStart));
      await closed();
      await open();
      await tester.tap(find.byTooltip(MaterialLocalizations.of(tester.element(_sheet)).closeButtonTooltip));
      await closed();
      await open();
      await tester.tapAt(const Offset(30, 60));
      await closed();
      await open();
      expect(await tester.binding.handlePopRoute(), isTrue);
      await closed();
      // Removed by code (not by the user): no answer.
      await open();
      final route = ModalRoute.of(tester.element(_sheet))!;
      route.navigator!.removeRoute(route);
      await closed();
      expect(results, [true, false, false, false, null]);
      await _end(tester);
    });

    double opacityOf(WidgetTester tester, Finder f) =>
        tester.widget<Opacity>(find.ancestor(of: f, matching: find.byType(Opacity)).first).opacity;
    Finder robot() => find.descendant(of: _sheet, matching: find.byType(TourRobot));
    Finder robotParts() => find.descendant(of: robot(), matching: find.byType(Image));
    Finder panel() => find.descendant(
      of: _sheet,
      matching: find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).gradient is LinearGradient,
      ),
    );
    Finder holo() => find.descendant(
      of: _sheet,
      matching: find.byWidgetPredicate((w) => w is CustomPaint && '${w.painter.runtimeType}' == '_HoloPainter'),
    );
    List<Finder> texts() => [find.text(l.homeTourTitle), find.text(l.homeTourText), find.text(l.homeTourStart)];

    Future<void> pumpSheet(WidgetTester tester, {required bool reduce}) async {
      tester.view.physicalSize = _screen * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        appHarness(
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
              child: const Scaffold(body: TourIntroSheet()),
            ),
          ),
        ),
      );
    }

    testWidgets('the robot stands on the panel\'s top edge; under it the title, the text, "Show me"; a close button', (
      tester,
    ) async {
      await pumpSheet(tester, reduce: true);
      expect(robot(), findsOneWidget);
      expect(tester.widget<TourRobot>(robot()).gesture, RobotGesture.hello);
      expect(find.text(l.homeTourTitle), findsOneWidget);
      expect(find.text(l.homeTourText), findsOneWidget);
      expect(find.widgetWithText(FilledButton, l.homeTourStart), findsOneWidget);
      expect(find.descendant(of: _sheet, matching: find.byType(IconButton)), findsOneWidget);
      final p = tester.getRect(panel());
      final r = tester.getRect(robot());
      expect(r.top, lessThan(p.top), reason: 'the robot stands out above the panel');
      expect(r.bottom, greaterThan(p.top));
      expect(r.center.dx, moreOrLessEquals(_screen.width / 2, epsilon: 0.5));
      expect(tester.getRect(find.text(l.homeTourTitle)).top, greaterThanOrEqualTo(r.bottom));
      expect(p.bottom, moreOrLessEquals(_screen.height, epsilon: 0.5), reason: 'a bottom sheet');
      // The holographic ring behind the robot is drawn by code, not an image.
      expect(tester.renderObject(holo()), paintsExactlyCountTimes(#drawOval, 2));
      expect(tester.renderObject(holo()), paints..arc());
      await _end(tester);
    });

    testWidgets('with reduce motion everything is there on the first frame and nothing moves', (tester) async {
      await pumpSheet(tester, reduce: true);
      for (final f in texts()) {
        expect(opacityOf(tester, f), 1, reason: '$f');
      }
      expect(tester.widget<TourRobot>(robot()).appear, 1);
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse, reason: 'no floating, waving or particles');
      final before = _bounds(tester, robotParts());
      await _run(tester, const Duration(seconds: 2));
      expect(_bounds(tester, robotParts()), before);
      await _end(tester);
    });

    testWidgets(
      'normally the robot assembles and lights up with one light haptic, then the rest comes in and it floats',
      (tester) async {
        final haptics = _haptics(tester);
        await pumpSheet(tester, reduce: false);
        // First frame: nothing visible yet.
        for (final f in texts()) {
          expect(opacityOf(tester, f), 0, reason: '$f');
        }
        expect(tester.widget<TourRobot>(robot()).appear, 0);
        expect(tester.renderObject(holo()), paintsNothing);

        await _run(tester, const Duration(milliseconds: 600));
        expect(tester.widget<TourRobot>(robot()).appear, inExclusiveRange(0, 1), reason: 'assembling');
        expect(haptics, isEmpty);
        await _run(tester, const Duration(milliseconds: 400));
        expect(haptics, ['HapticFeedbackType.lightImpact'], reason: 'the robot lit up');

        await _run(tester, const Duration(milliseconds: 600));
        expect(tester.widget<TourRobot>(robot()).appear, 1);
        for (final f in texts()) {
          expect(opacityOf(tester, f), 1, reason: '$f');
        }

        // Then it keeps moving (waves, floats); the haptic is not repeated.
        final a = _bounds(tester, robotParts());
        await _run(tester, const Duration(milliseconds: 900));
        expect(_bounds(tester, robotParts()), isNot(a));
        expect(tester.binding.hasScheduledFrame, isTrue);
        expect(haptics, hasLength(1));
        await _end(tester);
      },
    );
    testWidgets('Home stands still under the sheet (no banner slides, no AI light); the robot calms after '
        'TourRobot.liveFor and nothing asks for frames; closing it brings Home back to life', (tester) async {
      await _pump(tester);
      await _openSheet(tester);
      final pages = _banners(tester);
      final page = pages.page;
      final light = _aiLight(tester);
      expect(light.isAnimating, isFalse, reason: 'the AI light stops under the sheet');
      await _run(tester, TourRobot.liveFor);
      expect(pages.page, page, reason: 'no banner slides under the sheet');
      expect(light.value, 0);
      expect(tester.binding.hasScheduledFrame, isFalse, reason: 'the robot has come to rest; Home is paused');
      await _run(tester, HomeBannerCarousel.defaultInterval);
      expect(pages.page, page);
      expect(tester.binding.hasScheduledFrame, isFalse);

      await tester.tap(find.byTooltip(MaterialLocalizations.of(tester.element(_sheet)).closeButtonTooltip));
      await _run(tester, const Duration(milliseconds: 700) + HomeAiInput.rest + const Duration(milliseconds: 300));
      expect(_sheet, findsNothing);
      expect(light.isAnimating, isTrue, reason: 'the AI light comes back once the sheet is closed');
      await _run(tester, HomeBannerCarousel.defaultInterval + HomeBannerCarousel.slide);
      expect(pages.page, isNot(page), reason: 'the banners slide again');
      await _end(tester);
    });
  });

  /// Ends the tour early from any pointer — the way left since "Keyin ko'raman" is gone (2026-11-21): system back
  /// step by step to the first pointer, then once more there.
  Future<void> leave(WidgetTester tester) async {
    for (var step = _shown(tester).step; step > 0; step--) {
      expect(await tester.binding.handlePopRoute(), isTrue);
      await _until(tester, find.byWidgetPredicate((w) => w is CoachMarkView && w.step == step - 1));
      await _run(tester, const Duration(milliseconds: 1600));
    }
    expect(await tester.binding.handlePopRoute(), isTrue);
    await _run(tester, const Duration(seconds: 2));
    expect(_coach, findsNothing);
  }

  /// "Keyingisi" → the pointer with [text] has finished coming in.
  Future<void> next(WidgetTester tester, String text) async {
    await tester.tap(find.descendant(of: _coach, matching: find.text(l.homeTourNext)));
    await _until(tester, find.text(text));
    await _run(tester, const Duration(milliseconds: 1600));
  }

  /// A swipe ([dx] > 0 — back, < 0 — on) → the pointer with [text] has finished coming in.
  Future<void> swipeTo(WidgetTester tester, double dx, String text) async {
    await _swipe(tester, dx);
    await _until(tester, find.text(text));
    await _run(tester, const Duration(milliseconds: 1600));
  }

  group('the pointers', () {
    testWidgets('"Show me": the AI input, then one card at a time — "Xizmatlar", "Avtoavariya (YTH)", "Tezkor '
        'navbatchi advokat", SOS; the white button alone on each (no "Orqaga", no "Keyin ko\'raman"); "Got it" — '
        'back to the top', (tester) async {
      await _pump(tester);
      await _openSheet(tester);
      await startPointers(tester);

      // Step 1: the AI input (2026-11-20: the document's long text — the page scrolls just enough for the robot,
      // the text and the buttons under the input; the input stays fully on screen). Nothing to go back to.
      final ai = tester.getRect(find.byType(HomeAiInput));
      var coach = _shown(tester);
      expect(coach.target, rectMoreOrLessEquals(ai, epsilon: 0.5));
      expect(coach.target.inflate(8).expandToInclude(ai), coach.target.inflate(8), reason: 'the hole holds the input');
      expect(find.text(l.homeTourAiText), findsOneWidget);
      expect((coach.step, coach.steps, coach.action, coach.back), (0, 5, l.homeTourNext, null));
      expect(coach.companion, isA<RobotCompanion>());
      expect(_dots, findsNWidgets(5));
      _expectOnlyAction(tester, l, 'AI');
      expect(ai.top, greaterThanOrEqualTo(_statusBar), reason: 'the input stays fully on screen');
      var arrow = _arrow(tester);
      expect(arrow.progress, 1);
      expect(arrow.to.dy, inExclusiveRange(ai.bottom, tester.getRect(find.text(l.homeTourAiText)).top));
      expectRobotPoints(tester, at: ai, text: l.homeTourAiText);

      // Step 2 (2026-11-21, the owner: "only the Xizmatlar card itself" — it used to hold the header and the whole
      // first row): exactly the "Xizmatlar" card.
      await next(tester, l.homeTourServicesText);
      expect(find.text(l.homeTourAiText), findsNothing);
      coach = _shown(tester);
      final services = tester.getRect(_servicesCard);
      expect(find.descendant(of: _servicesCard, matching: find.text(l.homeServiceAll)), findsOneWidget);
      expect(coach.target, rectMoreOrLessEquals(services, epsilon: 0.5));
      final hole = coach.target.inflate(8);
      final header = tester.getRect(
        find.descendant(of: find.byType(SectionHeader), matching: find.text(l.homeServicesTitle)),
      );
      expect(hole.overlaps(header), isFalse, reason: 'the section header stays out');
      for (final other in [_trafficCard, _urgentCard, _sosCard]) {
        expect(hole.overlaps(tester.getRect(other)), isFalse, reason: 'one card only — $other stays out');
      }
      expect(services.top, greaterThanOrEqualTo(_statusBar), reason: 'fully on screen');
      var text = tester.getRect(find.text(l.homeTourServicesText));
      expect(hole.bottom, lessThan(text.top), reason: 'the hole is above the text block');
      // `back` is still given — a swipe to the right and system back go back a step; only the button is gone.
      expect((coach.step, coach.steps, coach.action, coach.back), (1, 5, l.homeTourNext, l.commonBack));
      _expectOnlyAction(tester, l, 'Xizmatlar');
      expectRobotPoints(tester, at: services, text: l.homeTourServicesText);

      // Step 3 (2026-11-21, the owner: "YTH ni ham AI tushuntirib ketishi kerak"): the "Avtoavariya (YTH)" card, now
      // second in the first row (where "Mutaxassislar" was).
      await next(tester, l.homeTourTrafficText);
      expect(find.text(l.homeTourServicesText), findsNothing);
      coach = _shown(tester);
      final traffic = tester.getRect(_trafficCard);
      expect(find.descendant(of: _trafficCard, matching: find.text(l.homeLegalTraffic)), findsOneWidget);
      expect(coach.target, rectMoreOrLessEquals(traffic, epsilon: 0.5));
      expect(traffic.top, moreOrLessEquals(tester.getRect(_servicesCard).top, epsilon: 0.5), reason: 'same row');
      expect(traffic.left, greaterThan(tester.getRect(_servicesCard).right), reason: 'right of "Xizmatlar"');
      text = tester.getRect(find.text(l.homeTourTrafficText));
      expect(traffic.bottom + 8, lessThan(text.top), reason: 'the hole is above the text block');
      arrow = _arrow(tester);
      expect(arrow.to.dx, inInclusiveRange(traffic.left, traffic.right));
      expect((coach.step, coach.steps, coach.action, coach.back), (2, 5, l.homeTourNext, l.commonBack));
      _expectOnlyAction(tester, l, 'YTH');
      expectRobotPoints(tester, at: traffic, text: l.homeTourTrafficText);

      // Step 4: the "Tezkor navbatchi advokat" card, third in that row.
      await next(tester, l.homeTourUrgentText);
      expect(find.text(l.homeTourTrafficText), findsNothing);
      coach = _shown(tester);
      final card = tester.getRect(_urgentCard);
      expect(find.descendant(of: _urgentCard, matching: find.text(l.homeServiceUrgent)), findsOneWidget);
      expect(coach.target, rectMoreOrLessEquals(card, epsilon: 0.5));
      expect(card.top, greaterThanOrEqualTo(_statusBar), reason: 'fully on screen');
      expect(card.bottom, lessThanOrEqualTo(_screen.height - _homeBar));
      text = tester.getRect(find.text(l.homeTourUrgentText));
      expect(card.bottom + 8, lessThan(text.top), reason: 'the hole is above the text block');
      arrow = _arrow(tester);
      expect(arrow.to.dy, inExclusiveRange(card.bottom, text.top));
      expect(arrow.to.dx, inInclusiveRange(card.left, card.right));
      expect((coach.step, coach.steps, coach.action, coach.back), (3, 5, l.homeTourNext, l.commonBack));
      _expectOnlyAction(tester, l, 'Tezkor');
      expectRobotPoints(tester, at: card, text: l.homeTourUrgentText);
      expect(tester.getRect(find.text(l.homeTourNext)).top, greaterThan(text.bottom), reason: 'button below text');

      // Step 5 (2026-11-20, the document): the "Shoshilinch yordam" (SOS) card — "Got it" alone.
      await next(tester, l.homeTourSosText);
      expect(find.text(l.homeTourUrgentText), findsNothing);
      coach = _shown(tester);
      final sos = tester.getRect(_sosCard);
      expect(find.descendant(of: _sosCard, matching: find.text(l.homeServiceSos)), findsOneWidget);
      expect(coach.target, rectMoreOrLessEquals(sos, epsilon: 0.5));
      expect(sos.top, greaterThanOrEqualTo(_statusBar), reason: 'fully on screen');
      expect(sos.bottom, lessThanOrEqualTo(_screen.height - _homeBar));
      text = tester.getRect(find.text(l.homeTourSosText));
      expect(text.top > sos.bottom || text.bottom < sos.top, isTrue, reason: 'the text is clear of the hole');
      expect((coach.step, coach.steps, coach.action, coach.back), (4, 5, l.homeTourDone, l.commonBack));
      expectRobotPoints(tester, at: sos, text: l.homeTourSosText);
      _expectOnlyAction(tester, l, 'SOS');
      expect(_dots, findsNWidgets(5));

      // "Got it": the tour ends and the page goes back to the top.
      await tester.tap(find.text(l.homeTourDone));
      await _run(tester, const Duration(seconds: 1));
      expect(_coach, findsNothing);
      expect(_scroll(tester).pixels, 0);
      await _run(tester, const Duration(seconds: 5));
      expect(_sheet, findsNothing);
      expect(_coach, findsNothing);
      await _end(tester);
    });

    testWidgets('a pointer comes to rest too: once the robot has calmed and the ring has breathed, no frames are '
        'asked for and Home under it stays paused; the next pointer comes in alive', (tester) async {
      await _pump(tester);
      await _openSheet(tester);
      await startPointers(tester);
      final pages = _banners(tester);
      final page = pages.page;
      await _run(tester, CoachMarkView.breath * CoachMarkView.breaths);
      expect(_coach, findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse, reason: 'robot, ring and Home all still');
      expect(_aiLight(tester).isAnimating, isFalse);
      expect(pages.page, page);

      await tester.tap(find.text(l.homeTourNext));
      await _until(tester, find.text(l.homeTourServicesText));
      await _run(tester, const Duration(milliseconds: 300));
      expect(tester.binding.hasScheduledFrame, isTrue, reason: 'the next pointer animates in');
      await _end(tester);
    });

    testWidgets('iOS 26 shell (the page runs under a 97 pt tab bar): the pointer button stays above the bar', (
      tester,
    ) async {
      const bar = 97.0;
      await _pump(
        tester,
        wrap: (home) => Scaffold(
          extendBody: true,
          body: home,
          bottomNavigationBar: const SizedBox(height: bar),
        ),
      );
      await _openSheet(tester);
      await startPointers(tester);
      final steps = [
        (l.homeTourAiText, l.homeTourNext),
        (l.homeTourServicesText, l.homeTourNext),
        (l.homeTourTrafficText, l.homeTourNext),
        (l.homeTourUrgentText, l.homeTourNext),
        (l.homeTourSosText, l.homeTourDone),
      ];
      for (var i = 0; i < steps.length; i++) {
        final (text, action) = steps[i];
        expect(_shown(tester).bottomInset, bar);
        _expectOnlyAction(tester, l, text);
        // The white button is the pointer's lowest (and only) one.
        final button = tester.getRect(
          find.ancestor(
            of: find.descendant(of: _coach, matching: find.text(action)),
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
          ),
        );
        expect(button.bottom, lessThanOrEqualTo(_screen.height - bar), reason: '$text: above the tab bar');
        expect(tester.getRect(find.text(text)).bottom, lessThanOrEqualTo(button.top));
        if (i < steps.length - 1) await next(tester, steps[i + 1].$1);
      }
      await _end(tester);
    });

    testWidgets('taps on a pointer, even on its hole, do not reach the page', (tester) async {
      await _pump(tester);
      await _openSheet(tester);
      await startPointers(tester);
      final field = find.descendant(of: find.byType(HomeAiInput), matching: find.byType(EditableText));
      final input = tester.getRect(find.byType(HomeAiInput));
      await tester.tapAt(input.center);
      await tester.tapAt(input.centerRight - const Offset(24, 0)); // the AI icon button
      await tester.tapAt(const Offset(30, 120));
      await _run(tester, const Duration(milliseconds: 500));
      expect(_coach, findsOneWidget);
      expect(tester.widget<EditableText>(field).focusNode.hasFocus, isFalse);
      expect(find.textContaining('route:'), findsNothing);

      // The "Xizmatlar" card in its hole does not open its tab either, nor YTH's card in its own.
      await next(tester, l.homeTourServicesText);
      await tester.tapAt(tester.getRect(_servicesCard).center);
      await _run(tester, const Duration(milliseconds: 500));
      expect(_coach, findsOneWidget);
      await next(tester, l.homeTourTrafficText);
      await tester.tapAt(tester.getRect(_trafficCard).center);
      await _run(tester, const Duration(milliseconds: 500));
      expect(_coach, findsOneWidget);
      expect(find.textContaining('route:'), findsNothing);
      await _end(tester);
    });

    // 2026-11-21, the owner: no "Keyin ko'raman" any more — the tour ends early only by system back on the first pointer.
    testWidgets('system back on the first pointer ends the tour without the other steps', (tester) async {
      await _pump(tester);
      await _openSheet(tester);
      await startPointers(tester);
      _expectOnlyAction(tester, l, 'AI');
      expect(await tester.binding.handlePopRoute(), isTrue);
      await _run(tester, const Duration(seconds: 3));
      expect(_coach, findsNothing);
      expect(find.text(l.homeTourServicesText), findsNothing);
      expect(find.text(l.homeTourTrafficText), findsNothing);
      expect(find.text(l.homeTourUrgentText), findsNothing);
      expect(find.text(l.homeTourSosText), findsNothing);
      expect(_scroll(tester).pixels, 0);
      expect(find.byType(HomeScreen), findsOneWidget);
      await _end(tester);
    });

    testWidgets('from the "Xizmatlar" pointer the way out: a swipe to the right back to the AI pointer, then system '
        'back there — the tour ends and the page scrolls back to the top', (tester) async {
      await _pump(tester);
      await _openSheet(tester);
      await startPointers(tester);
      await next(tester, l.homeTourServicesText);
      expect(_scroll(tester).pixels, greaterThan(0), reason: 'the page went down to the cards');
      await swipeTo(tester, 160, l.homeTourAiText);
      expect(_shown(tester).step, 0);
      expect(await tester.binding.handlePopRoute(), isTrue);
      await _run(tester, const Duration(seconds: 3));
      expect(_coach, findsNothing);
      expect(find.text(l.homeTourTrafficText), findsNothing);
      expect(find.text(l.homeTourUrgentText), findsNothing);
      expect(_scroll(tester).pixels, 0);
      expect(find.byType(HomeScreen), findsOneWidget);
      await _end(tester);
    });

    testWidgets('system back (Android button or edge swipe) on a pointer: from the second on one step back, like a '
        'swipe to the right (the page scrolls back to that target); on the first it ends the tour', (tester) async {
      await _pump(tester);
      await _openSheet(tester);
      await startPointers(tester);
      final atAi = _scroll(tester).pixels;
      await next(tester, l.homeTourServicesText);
      await next(tester, l.homeTourTrafficText);
      expect(await tester.binding.handlePopRoute(), isTrue);
      await _until(tester, find.text(l.homeTourServicesText));
      await _run(tester, const Duration(milliseconds: 1600));
      expect(_shown(tester).step, 1);
      expect(_shown(tester).target, rectMoreOrLessEquals(tester.getRect(_servicesCard), epsilon: 0.5));
      expect(await tester.binding.handlePopRoute(), isTrue);
      await _until(tester, find.text(l.homeTourAiText));
      await _run(tester, const Duration(milliseconds: 1600));
      expect(_shown(tester).step, 0);
      expect(_scroll(tester).pixels, moreOrLessEquals(atAi, epsilon: 0.5));
      // Nothing before the first pointer: back ends the tour, the page goes back to the top.
      expect(await tester.binding.handlePopRoute(), isTrue);
      await _run(tester, const Duration(seconds: 3));
      expect(_coach, findsNothing);
      expect(find.text(l.homeTourServicesText), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget, reason: 'back closed only the pointer');
      expect(_scroll(tester).pixels, 0);
      await _end(tester);
    });

    testWidgets('a quick system back right after a swipe (the swiped pointer still sliding out): the swipe wins — one '
        'step on; Home stays, nothing else is popped', (tester) async {
      await _pump(tester);
      await _openSheet(tester);
      await startPointers(tester);
      await _swipe(tester, -160);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_coach, findsOneWidget, reason: 'still sliding out');
      expect(await tester.binding.handlePopRoute(), isTrue);
      await _until(tester, find.text(l.homeTourServicesText));
      await _run(tester, const Duration(milliseconds: 1600));
      expect(_shown(tester).step, 1);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.textContaining('route:'), findsNothing);
      expect(tester.takeException(), isNull);
      await _end(tester);
    });

    testWidgets('between two pointers (the old one fading out, the page scrolling to the next target) Home takes no '
        'taps or drags: nothing opens, the page is not dragged, the hole sits on the card as without them', (
      tester,
    ) async {
      // Undisturbed: where the page stands for the "Xizmatlar" pointer.
      await _pump(tester);
      await _openSheet(tester);
      await startPointers(tester);
      await next(tester, l.homeTourServicesText);
      final atServices = _scroll(tester).pixels;
      await _end(tester);

      await _pump(tester);
      await _openSheet(tester);
      await startPointers(tester);
      final orders = tester.getCenter(
        find.descendant(of: find.byType(ServiceGrid), matching: find.text(l.recordingsMenu)),
      );
      await tester.tap(find.descendant(of: _coach, matching: find.text(l.homeTourNext)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100)); // the AI pointer fading out: the page under it is bare
      await tester.tapAt(orders);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.dragFrom(const Offset(200, 420), const Offset(0, 300)); // a pull down: scroll back / refresh
      await _until(tester, find.text(l.homeTourServicesText));
      await _run(tester, const Duration(milliseconds: 1600));
      expect(find.textContaining('route:'), findsNothing, reason: 'no card opened');
      expect(find.byType(RefreshProgressIndicator), findsNothing, reason: 'no refresh');
      expect(_scroll(tester).pixels, moreOrLessEquals(atServices, epsilon: 0.5), reason: 'the page was not dragged');
      expect(_shown(tester).target, rectMoreOrLessEquals(tester.getRect(_servicesCard), epsilon: 0.5));
      // After the tour (left by system back: the AI pointer, then out) Home takes taps again.
      await leave(tester);
      await tester.tap(find.descendant(of: find.byType(ServiceGrid), matching: find.text(l.recordingsMenu)));
      await _run(tester, const Duration(milliseconds: 600));
      expect(find.textContaining('route:'), findsOneWidget);
      await _end(tester);
    });

    testWidgets(
      'Home hidden between two pointers (another tab, a screen on top): the tour stops — no pointer over it',
      (tester) async {
        final shown = ValueNotifier(true);
        addTearDown(shown.dispose);
        await _pump(
          tester,
          // Reduce motion: the page jumps to the next target — the pointer would come at once.
          reduce: true,
          wrap: (home) => ValueListenableBuilder<bool>(
            valueListenable: shown,
            builder: (_, on, child) => TickerMode(enabled: on, child: child!),
            child: home,
          ),
        );
        await _openSheet(tester);
        await tester.tap(find.text(l.homeTourStart));
        await _until(tester, find.text(l.homeTourAiText));
        await tester.tap(find.descendant(of: _coach, matching: find.text(l.homeTourNext)));
        shown.value = false; // e.g. a tab tapped as the AI pointer goes
        await _run(tester, const Duration(seconds: 2));
        expect(_coach, findsNothing);
        expect(find.text(l.homeTourServicesText), findsNothing);
        shown.value = true;
        await _run(tester, const Duration(seconds: 5));
        expect(_coach, findsNothing, reason: 'answered already — not offered again in this launch');
        expect(_sheet, findsNothing);
        await _end(tester);
      },
    );

    testWidgets('the role policy hides every tour card (an advocate): '
        'the AI pointer only, with "Got it"', (tester) async {
      await _pump(tester, session: _AdvocateSession.new);
      for (final card in [_servicesCard, _trafficCard, _urgentCard, _sosCard]) {
        expect(card, findsNothing, reason: '$card');
      }
      // Mijozning "Yuridik hujjatlarim" sahifasi advokatga yopiq — karta ham yo'q.
      expect(find.text(l.homeServiceMyDocs), findsNothing);
      await _openSheet(tester);
      await startPointers(tester);
      final coach = _shown(tester);
      expect(coach.text, l.homeTourAiText);
      expect(coach.target, rectMoreOrLessEquals(tester.getRect(find.byType(HomeAiInput)), epsilon: 0.5));
      expect((coach.step, coach.steps, coach.action, coach.skip, coach.back), (0, 1, l.homeTourDone, null, null));
      _expectOnlyAction(tester, l, 'AI only');
      expect(_dots, findsNothing);
      await _swipe(tester, -200);
      await _run(tester, const Duration(milliseconds: 600));
      expect(_shown(tester), same(coach), reason: 'one step: a swipe goes nowhere');
      await tester.tap(find.text(l.homeTourDone));
      await _run(tester, const Duration(seconds: 3));
      expect(_coach, findsNothing);
      expect(find.text(l.homeTourServicesText), findsNothing);
      await _end(tester);
    });

    testWidgets('no "Xizmatlar" card at all (role policy closes them all): only the AI pointer', (tester) async {
      // The section is not built when no card is left — its pointers are skipped.
      await _pump(tester, session: _StaffSession.new);
      expect(find.byType(ServiceGrid), findsNothing);
      expect(_servicesCard, findsNothing);
      await _openSheet(tester);
      await startPointers(tester);
      final coach = _shown(tester);
      expect(coach.text, l.homeTourAiText);
      expect((coach.step, coach.steps, coach.action, coach.skip), (0, 1, l.homeTourDone, null));
      expect(_dots, findsNothing);
      _expectOnlyAction(tester, l, 'AI only');
      await tester.tap(find.text(l.homeTourDone));
      await _run(tester, const Duration(seconds: 3));
      expect(_coach, findsNothing);
      expect(find.text(l.homeTourServicesText), findsNothing);
      await _end(tester);
    });

    testWidgets('a card missing from the page (e.g. YTH and the urgent card closed): its step is skipped, the order '
        'stays, the count and the way back follow', (tester) async {
      tester.view.physicalSize = _screen * 3;
      tester.view.devicePixelRatio = 3;
      tester.view.padding = const FakeViewPadding(top: _statusBar * 3, bottom: _homeBar * 3);
      addTearDown(tester.view.reset);
      final ai = GlobalKey(debugLabel: 'ai');
      final services = GlobalKey(debugLabel: 'services');
      final traffic = GlobalKey(debugLabel: 'traffic'); // never built — closed by the role policy
      final urgent = GlobalKey(debugLabel: 'urgent'); // never built either
      final sos = GlobalKey(debugLabel: 'sos');
      await tester.pumpWidget(
        appHarness(
          Builder(
            builder: (context) => Scaffold(
              body: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    TextButton(
                      onPressed: () =>
                          runHomeTour(context, ai: ai, services: services, traffic: traffic, urgent: urgent, sos: sos),
                      child: const Text('go'),
                    ),
                    SizedBox(key: ai, height: 48),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(child: SizedBox(key: services, height: 110)),
                        const Spacer(),
                        Expanded(child: SizedBox(key: sos, height: 110)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await _openSheet(tester);
      await startPointers(tester);
      var coach = _shown(tester);
      expect((coach.text, coach.step, coach.steps, coach.back), (l.homeTourAiText, 0, 3, null));
      await next(tester, l.homeTourServicesText);
      coach = _shown(tester);
      expect((coach.step, coach.steps, coach.back), (1, 3, l.commonBack));
      expect(coach.target, rectMoreOrLessEquals(tester.getRect(find.byKey(services)), epsilon: 0.5));
      // YTH and "Tezkor navbatchi advokat" are skipped: next comes SOS, the last.
      await next(tester, l.homeTourSosText);
      coach = _shown(tester);
      expect((coach.step, coach.steps, coach.action, coach.skip), (2, 3, l.homeTourDone, null));
      expect(find.text(l.homeTourTrafficText), findsNothing);
      // Back skips them too: a swipe to the right, then system back to the AI pointer and out.
      await swipeTo(tester, 160, l.homeTourServicesText);
      expect(_shown(tester).step, 1);
      await leave(tester);
      expect(find.text(l.homeTourTrafficText), findsNothing);
      await _end(tester);
    });
  });

  group('back and forth', () {
    testWidgets('a swipe to the right (and system back) goes back a step — the page scrolls back to that target and '
        'the robot points at it again; a swipe to the left goes on', (tester) async {
      await _pump(tester);
      await _openSheet(tester);
      await startPointers(tester);
      final atAi = _scroll(tester).pixels;
      final aiTarget = _shown(tester).target;

      // A swipe to the left — like "Keyingisi".
      await swipeTo(tester, -160, l.homeTourServicesText);
      expect(_shown(tester).step, 1);
      final atServices = _scroll(tester).pixels;
      expect(atServices, greaterThan(atAi + 40), reason: 'the page went down to the cards');

      // A swipe to the right: the AI pointer again — the page scrolls back up, the robot points at the input, the
      // arrow redrawn.
      await swipeTo(tester, 160, l.homeTourAiText);
      var coach = _shown(tester);
      expect(coach.step, 0);
      expect(_scroll(tester).pixels, moreOrLessEquals(atAi, epsilon: 0.5));
      final ai = tester.getRect(find.byType(HomeAiInput));
      expect(coach.target, rectMoreOrLessEquals(ai, epsilon: 0.5));
      expect(coach.target, rectMoreOrLessEquals(aiTarget, epsilon: 0.5));
      expect(ai.top, greaterThanOrEqualTo(_statusBar));
      expect(_arrow(tester).progress, 1);
      expectRobotPoints(tester, at: ai, text: l.homeTourAiText);
      _expectOnlyAction(tester, l, 'AI again');

      // Two swipes on to YTH, then one to the right — "Xizmatlar" again.
      await swipeTo(tester, -160, l.homeTourServicesText);
      await swipeTo(tester, -160, l.homeTourTrafficText);
      expect(_shown(tester).step, 2);
      await swipeTo(tester, 160, l.homeTourServicesText);
      coach = _shown(tester);
      expect(coach.step, 1);
      expect(coach.target, rectMoreOrLessEquals(tester.getRect(_servicesCard), epsilon: 0.5));
      expectRobotPoints(tester, at: coach.target, text: l.homeTourServicesText);

      // From the last pointer system back goes back to the urgent card.
      await swipeTo(tester, -160, l.homeTourTrafficText);
      await swipeTo(tester, -160, l.homeTourUrgentText);
      await swipeTo(tester, -160, l.homeTourSosText);
      expect(await tester.binding.handlePopRoute(), isTrue);
      await _until(tester, find.text(l.homeTourUrgentText));
      await _run(tester, const Duration(milliseconds: 1600));
      coach = _shown(tester);
      expect(coach.step, 3);
      expect(coach.target, rectMoreOrLessEquals(tester.getRect(_urgentCard), epsilon: 0.5));
      await _end(tester);
    });

    testWidgets('the first pointer: a swipe to the right only springs back; the last: a swipe to the left too — only '
        '"Tushunarli" ends the tour', (tester) async {
      await _pump(tester);
      await _openSheet(tester);
      await startPointers(tester);
      final first = _shown(tester);
      await _swipe(tester, 220);
      await _run(tester, const Duration(milliseconds: 800));
      expect(_shown(tester), same(first), reason: 'the same pointer, not reopened');
      expect(_sideways(tester, l.homeTourAiText), 0, reason: 'back in place');
      for (final t in [l.homeTourServicesText, l.homeTourTrafficText, l.homeTourUrgentText, l.homeTourSosText]) {
        await swipeTo(tester, -160, t);
      }
      final last = _shown(tester);
      expect(last.step, 4);
      await _swipe(tester, -220);
      await _run(tester, const Duration(milliseconds: 800));
      expect(_shown(tester), same(last));
      expect(_sideways(tester, l.homeTourSosText), 0);
      await tester.tap(find.text(l.homeTourDone));
      await _run(tester, const Duration(seconds: 1));
      expect(_coach, findsNothing);
      expect(_scroll(tester).pixels, 0);
      await _end(tester);
    });

    testWidgets('a tap, a vertical drag or a short drag on a pointer changes nothing and opens nothing', (
      tester,
    ) async {
      await _pump(tester);
      await _openSheet(tester);
      await startPointers(tester);
      await next(tester, l.homeTourServicesText);
      final shown = _shown(tester);
      final scroll = _scroll(tester).pixels;
      await tester.tap(find.text(l.homeTourServicesText));
      await tester.drag(_coach, const Offset(30, -260)); // up the screen, a little sideways
      await tester.drag(_coach, const Offset(0, 300));
      await tester.drag(_coach, const Offset(-40, 0)); // too short and slow
      await tester.drag(_coach, const Offset(45, 0));
      await _run(tester, const Duration(milliseconds: 800));
      expect(_shown(tester), same(shown));
      expect(_scroll(tester).pixels, scroll, reason: 'the page under the pointer does not scroll');
      expect(_sideways(tester, l.homeTourServicesText), 0);
      expect(find.textContaining('route:'), findsNothing);
      await _end(tester);
    });

    testWidgets(
      'the smallest phone with the largest text (320x568, text x2): the white button alone on every pointer; a '
      'swipe to the right still goes back',
      (tester) async {
        _textScale(tester, 2);
        await _pump(tester, screen: const Size(320, 568), statusBar: 20, homeBar: 0, reduce: true);
        await _openSheet(tester);
        await tester.tap(find.text(l.homeTourStart));
        await _until(tester, find.text(l.homeTourAiText), timeout: const Duration(seconds: 3));
        _expectOnlyAction(tester, l, l.homeTourAiText);
        final steps = [l.homeTourServicesText, l.homeTourTrafficText, l.homeTourUrgentText, l.homeTourSosText];
        for (final text in steps) {
          await swipeTo(tester, -160, text);
          expect(_shown(tester).back, l.commonBack, reason: text);
          _expectOnlyAction(tester, l, text);
        }
        // The last pointer ("Tushunarli" alone): a swipe to the right goes back to the urgent card.
        await swipeTo(tester, 160, l.homeTourUrgentText);
        expect(_shown(tester).step, 3);
        await swipeTo(tester, 160, l.homeTourTrafficText);
        expect(_shown(tester).target, rectMoreOrLessEquals(tester.getRect(_trafficCard), epsilon: 0.5));
        expect(tester.takeException(), isNull);
        await _end(tester);
      },
    );

    testWidgets('reduce motion: a swipe goes back at once — the page jumps to the target, nothing follows the finger '
        'or slides', (tester) async {
      await _pump(tester, reduce: true);
      await _openSheet(tester);
      await tester.tap(find.text(l.homeTourStart));
      await _until(tester, find.text(l.homeTourAiText));
      final atAi = _scroll(tester).pixels;
      await _swipe(tester, -160);
      await _until(tester, find.text(l.homeTourServicesText), timeout: const Duration(milliseconds: 200));
      final g = await tester.startGesture(tester.getCenter(_coach));
      await g.moveBy(const Offset(20, 0));
      await g.moveBy(const Offset(140, 0));
      await tester.pump();
      expect(_sideways(tester, l.homeTourServicesText), 0, reason: 'the bubble stays put');
      await g.up();
      await _until(tester, find.text(l.homeTourAiText), timeout: const Duration(milliseconds: 200));
      expect(_scroll(tester).pixels, moreOrLessEquals(atAi, epsilon: 0.5));
      expect(_shown(tester).step, 0);
      expect(_arrow(tester).progress, 1, reason: 'drawn at once');
      await _end(tester);
    });
  });

  group('HomeTourStep', () {
    testWidgets('the target is the keyed widget itself; missing (role policy) — not available', (tester) async {
      final card = GlobalKey(debugLabel: 'card');
      final missing = GlobalKey(debugLabel: 'missing');
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 40, 0, 0),
              child: SizedBox(key: card, width: 110, height: 120),
            ),
          ),
        ),
      );
      expect(HomeTourStep(card, 't').available, isTrue);
      expect(HomeTourStep(card, 't').measure(), const Rect.fromLTWH(16, 40, 110, 120));
      expect(HomeTourStep(missing, 't').available, isFalse);
      expect(HomeTourStep(missing, 't').measure(), isNull);
    });
  });

  /// All five pointers on [phone]: the target fully on screen, the text whole and between it and the button, the
  /// white button ("Keyingisi" / "Tushunarli" — the only one since 2026-11-21) whole, 48 pt and on screen, no overflow.
  Future<void> expectPointersFit(
    WidgetTester tester,
    _Phone phone,
    String lang,
    double scale, {
    bool reduce = false,
  }) async {
    final why = '${phone.name}, $lang, text x$scale';
    _textScale(tester, scale);
    await _pump(
      tester,
      screen: phone.size,
      statusBar: phone.top,
      homeBar: phone.bottom,
      locale: previewLocale(lang),
      reduce: reduce,
    );
    final ll = await AppLocalizations.delegate.load(previewLocale(lang));
    final settle = Duration(milliseconds: reduce ? 100 : 1600);
    await _openSheet(tester);
    await tester.tap(find.text(ll.homeTourStart));
    await _until(tester, _coach, timeout: const Duration(seconds: 3));
    await _run(tester, settle);
    final steps = [
      ('AI', ll.homeTourAiText, ll.homeTourNext),
      ('Xizmatlar', ll.homeTourServicesText, ll.homeTourNext),
      ('YTH', ll.homeTourTrafficText, ll.homeTourNext),
      ('Tezkor navbatchi advokat', ll.homeTourUrgentText, ll.homeTourNext),
      ('SOS', ll.homeTourSosText, ll.homeTourDone),
    ];
    for (var i = 0; i < steps.length; i++) {
      final (step, text, action) = steps[i];
      final at = '$why, $step';
      final coach = _shown(tester);
      expect(coach.text, text, reason: at);
      final target = coach.target;
      expect(target.top, greaterThanOrEqualTo(phone.top), reason: '$at: target under the status bar');
      expect(target.bottom, lessThanOrEqualTo(phone.size.height - phone.bottom), reason: '$at: target');
      final words = find.descendant(of: _coach, matching: find.text(text));
      _expectWholeWords(tester, words, at);
      // Not cut: the text's box holds all of its lines. Where even the smallest font does not fit (the smallest
      // phones at text x2) the text scrolls in its place instead — then its visible part is the scroll view.
      final p = tester.renderObject<RenderParagraph>(words);
      expect(p.getMaxIntrinsicHeight(p.size.width), lessThanOrEqualTo(p.size.height + 0.5), reason: '$at: text cut');
      final scroller = find.ancestor(of: words, matching: find.byType(Scrollable));
      final scrolls = scroller.evaluate().isNotEmpty;
      if (scrolls) {
        _scrolledTexts.add(at);
        expect(tester.state<ScrollableState>(scroller.first).position.maxScrollExtent, greaterThan(0), reason: at);
      }
      final t = tester.getRect(scrolls ? scroller.first : words);
      // Below the target (or, when there is no room under it, above it — the arrow then points down).
      final textBelow = t.top > target.bottom;
      expect(textBelow || t.bottom < target.top, isTrue, reason: '$at: text clear of the target');
      final below = _dots.evaluate().isEmpty ? find.text(action) : _dots.first;
      expect(t.bottom, lessThanOrEqualTo(tester.getRect(below).top), reason: '$at: text runs into the button');
      if (_pointerRobot.evaluate().isNotEmpty) _expectClearOfHead(tester, at);
      // No "Orqaga" and no "Keyin ko'raman" on any phone, language or text size (2026-11-21, the owner); going back
      // (a swipe to the right, system back) is still there from the second pointer on.
      expect(coach.back, i > 0 ? ll.commonBack : null, reason: at);
      _expectOnlyAction(tester, ll, at);
      final f = find.descendant(of: _coach, matching: find.text(action));
      _expectWholeWords(tester, f, '$at: "$action"');
      final lp = tester.renderObject<RenderParagraph>(f);
      expect(
        lp.getMaxIntrinsicHeight(lp.size.width),
        lessThanOrEqualTo(lp.size.height + 0.5),
        reason: '$at: "$action"',
      );
      final box = tester.getRect(find.ancestor(of: f, matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)));
      expect(box.height, greaterThanOrEqualTo(48), reason: '$at: "$action" tap target');
      expect(box.bottom, lessThanOrEqualTo(phone.size.height - phone.bottom + 0.5), reason: '$at: "$action" on screen');
      expect(box.left, greaterThanOrEqualTo(0), reason: '$at: "$action"');
      expect(box.right, lessThanOrEqualTo(phone.size.width), reason: '$at: "$action"');
      expect(box.overlaps(t), isFalse, reason: '$at: "$action" over the text');
      expect(tester.takeException(), isNull, reason: at);
      if (i < steps.length - 1) {
        await tester.tap(f);
        await _until(tester, find.text(steps[i + 1].$2), timeout: const Duration(seconds: 3));
        await _run(tester, settle);
      }
    }
    await _end(tester);
  }

  // Real fonts; the project checks layouts at 320-430 pt x uz/uz_Cyrl/ru/en x text x1/1.3/2.
  const langs = ['uz', 'ru', 'en'];
  String cases(List<(String, double)> c) => c.map((e) => '${e.$1} x${e.$2}').join(', ');

  group('layout on phones: the intro sheet', () {
    final sheet = <(_Phone, List<(String, double)>)>[
      (
        _phones[0],
        [
          for (final lang in langs)
            for (final x in [1.0, 1.3, 2.0]) (lang, x),
        ],
      ),
      (
        _phones[1],
        [
          for (final lang in langs)
            for (final x in [1.0, 1.3, 2.0]) (lang, x),
        ],
      ),
      (
        _phones[2],
        [
          for (final lang in langs)
            for (final x in [1.0, 1.3, 2.0]) (lang, x),
        ],
      ),
      (
        _phones[3],
        [
          for (final lang in langs)
            for (final x in [1.0, 1.3, 2.0]) (lang, x),
        ],
      ),
    ];
    for (final (phone, list) in sheet) {
      testWidgets('${phone.name}: the sheet fits and "Show me" works (${cases(list)})', (tester) async {
        for (final (lang, scale) in list) {
          await _expectSheetWorks(tester, phone, lang, scale);
        }
      });
    }
  });

  // Every pointer with its buttons, the whole matrix. Reduce motion: the same final layout (the page jumps to each
  // target instead of gliding, the bubble is there at once), so the matrix needs no waiting.
  group('layout on phones: the pointers — 320-430 pt x uz/uz_Cyrl/ru/en x text x1/1.3/2', () {
    tearDownAll(() {
      // ignore: avoid_print
      print('pointer texts that scroll in place: ${_scrolledTexts.length} — $_scrolledTexts');
    });
    for (final phone in _phones) {
      for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
        testWidgets('${phone.name}, $lang: all five pointers fit at text x1, x1.3 and x2', (tester) async {
          for (final scale in [1.0, 1.3, 2.0]) {
            await expectPointersFit(tester, phone, lang, scale, reduce: true);
          }
        });
      }
    }
  });

  // The same with real motion (the page glides, the bubble animates in) on a few phones.
  group('layout on phones: with motion', () {
    for (final (phone, lang, scale) in <(_Phone, String, double)>[
      (_phones[0], 'ru', 1.0),
      (_phones[2], 'uz', 1.0),
      (_phones[2], 'en', 1.3),
      (_phones[3], 'uz_Cyrl', 1.3),
    ]) {
      testWidgets('${phone.name}, $lang x$scale: all five pointers fit', (tester) async {
        await expectPointersFit(tester, phone, lang, scale);
      });
    }
  });

  // The tour measures its targets where the page happens to be scrolled when it starts: 1.2 s
  // after Home appears, or later (after a retry or a tab switch) — the user may have scrolled.
  group('a page scrolled down before the tour', () {
    Future<void> scrolledThenShowMe(WidgetTester tester, double dy) async {
      await _pump(tester);
      await _run(tester, const Duration(milliseconds: 400));
      await tester.drag(_list, Offset(0, -dy));
      await _run(tester, const Duration(milliseconds: 600));
      await _openSheet(tester);
      await startPointers(tester);
    }

    testWidgets('a little (the AI input partly under the status bar): it is brought fully back into view', (
      tester,
    ) async {
      await scrolledThenShowMe(tester, 320);
      final ai = tester.getRect(find.byType(HomeAiInput));
      expect(_shown(tester).text, l.homeTourAiText);
      expect(_shown(tester).target, rectMoreOrLessEquals(ai, epsilon: 0.5));
      // The list lives inside the page's SafeArea: above the status bar line it is clipped.
      expect(ai.top, greaterThanOrEqualTo(_statusBar));
      await _end(tester);
    });

    testWidgets('to the bottom: all five pointers are still shown, the AI input first', (tester) async {
      await scrolledThenShowMe(tester, 2000);
      expect(_shown(tester).text, l.homeTourAiText);
      expect(_shown(tester).steps, 5);
      await _end(tester);
    });
  });
}
