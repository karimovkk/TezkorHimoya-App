import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/theme/state_glyphs.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/state_beat.dart';
import 'package:tezkor_himoya_app/core/widgets/state_icon_painter.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';

Widget _app(Widget child, {bool reduce = false}) => MaterialApp(
  theme: AppTheme.light(),
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
      child: Scaffold(body: Center(child: child)),
    ),
  ),
);

StateIconPainter _painter(WidgetTester tester, [Finder? of]) =>
    tester
            .widget<CustomPaint>(
              find.descendant(of: of ?? find.byType(IconBadge), matching: find.byType(CustomPaint)).first,
            )
            .painter!
        as StateIconPainter;

/// Harakat boshqaruvchisi (faol qism vaqti).
AnimationController _act(WidgetTester tester, [Finder? of]) => _painter(tester, of).active as AnimationController;

/// [act] necha marta harakat boshlagani (`forward` holatiga o'tishlar).
int Function() _countPlays(AnimationController act) {
  var plays = 0;
  act.addStatusListener((s) {
    if (s == AnimationStatus.forward) plays++;
  });
  return () => plays;
}

/// Paydo bo'lish → birinchi harakat → dam (umumiy "urish"ga a'zo).
Future<void> _untilResting(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.pump(IconBadge.firstDelay);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => expect(StateBeat.instance.members, 0, reason: 'the previous test left a badge in the beat'));

  testWidgets('no background: no circle or tile, only the painted glyph; the slot keeps its size', (tester) async {
    await tester.pumpWidget(_app(const IconBadge(icon: AppIcons.duoStar, size: 88)));
    final decorated = find.descendant(
      of: find.byType(IconBadge),
      matching: find.byWidgetPredicate(
        (w) => (w is DecoratedBox) || (w is Container && w.decoration != null) || w is Icon || w is Image,
      ),
    );
    expect(decorated, findsNothing);
    expect(tester.getSize(find.byType(IconBadge)), const Size(88, 88));
    expect(_painter(tester).glyph, StateGlyphs.of(AppIcons.duoStar));
    expect(_painter(tester).fraction, IconBadge.glyphFraction);
  });

  testWidgets('colour: primary by default; error, grey and warning colours are kept', (tester) async {
    await tester.pumpWidget(_app(const IconBadge(icon: AppIcons.duoLock)));
    final cs = Theme.of(tester.element(find.byType(IconBadge))).colorScheme;
    expect(_painter(tester).color, cs.primary);
    for (final c in [cs.error, cs.onSurfaceVariant, cs.tertiary, Colors.orange]) {
      await tester.pumpWidget(_app(IconBadge(icon: AppIcons.duoLock, color: c)));
      expect(_painter(tester).color, c);
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('pops in, plays once, then rests with no frames until the shared beat plays it again', (tester) async {
    await tester.pumpWidget(_app(const IconBadge(icon: AppIcons.duoSearch)));
    expect(tester.binding.hasScheduledFrame, isTrue, reason: 'pop-in');
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(StateBeat.instance.members, 0, reason: 'joins only after the first play');

    await tester.pump(IconBadge.firstDelay);
    expect(tester.binding.hasScheduledFrame, isTrue, reason: 'the first search starts');
    await tester.pump(const Duration(milliseconds: 300));
    expect(_painter(tester).active.value, greaterThan(0));
    await tester.pumpAndSettle();
    expect(StateBeat.instance.members, 1);
    expect(StateBeat.instance.ticking, isTrue);
    expect(_painter(tester).active.value, 0, reason: 'back at rest');

    // Dam: hech qanday kadr so'ralmaydi.
    await tester.pump(const Duration(seconds: 2));
    expect(tester.binding.hasScheduledFrame, isFalse);

    // Urish: yana qidiradi, keyin yana tinchiydi.
    await tester.pump(StateBeat.period);
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pumpWidget(const SizedBox());
    expect(StateBeat.instance.members, 0);
    expect(StateBeat.instance.ticking, isFalse, reason: 'the shared timer stops with the last badge');
  });

  testWidgets('Reduce Motion: a still glyph — no pop-in, no frames, no timers', (tester) async {
    await tester.pumpWidget(_app(const IconBadge(icon: AppIcons.duoStar), reduce: true));
    await tester.pump();
    expect(_painter(tester).still, isTrue);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(const Duration(seconds: 12));
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(StateBeat.instance.members, 0);
  });

  testWidgets('animate: false — a still glyph as before', (tester) async {
    await tester.pumpWidget(_app(const IconBadge(icon: AppIcons.duoBell, animate: false)));
    await tester.pump();
    expect(_painter(tester).still, isTrue);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(const Duration(seconds: 12));
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(StateBeat.instance.members, 0);
  });

  testWidgets('hidden (TickerMode off — another tab, covered route): no frames, not in the beat', (tester) async {
    await tester.pumpWidget(_app(const TickerMode(enabled: false, child: IconBadge(icon: AppIcons.duoBell))));
    await tester.pump(const Duration(seconds: 12));
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(StateBeat.instance.members, 0);

    // Ko'rinadi: paydo bo'lib, bir marta jiringlaydi va urishga qo'shiladi.
    await tester.pumpWidget(_app(const TickerMode(enabled: true, child: IconBadge(icon: AppIcons.duoBell))));
    await _untilResting(tester);
    expect(StateBeat.instance.members, 1);

    // Yana yashirildi: urishdan chiqadi, urish kadr so'ramaydi.
    await tester.pumpWidget(_app(const TickerMode(enabled: false, child: IconBadge(icon: AppIcons.duoBell))));
    expect(StateBeat.instance.members, 0);
    await tester.pump(StateBeat.period * 2);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a screen badge and a dialog badge opened 1.5 s later still settle (one shared beat)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: [
                const IconBadge(icon: AppIcons.duoHourglass),
                TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => const AlertDialog(content: IconBadge(icon: AppIcons.duoWarning, size: 64)),
                  ),
                  child: const Text('open'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await _untilResting(tester);
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.tap(find.text('open'));
    await _untilResting(tester);
    expect(StateBeat.instance.members, 2);
    for (var i = 0; i < 3; i++) {
      await tester.pump(StateBeat.period);
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse);
    }
    await tester.pumpWidget(const SizedBox());
    expect(StateBeat.instance.ticking, isFalse);
  });

  testWidgets('disposing a badge while its first move is pending leaves no timer behind', (tester) async {
    await tester.pumpWidget(_app(const IconBadge(icon: AppIcons.duoStar)));
    await tester.pumpAndSettle(); // birinchi harakat taymeri kutmoqda
    await tester.pumpWidget(_app(const SizedBox()));
    await tester.pump(const Duration(seconds: 5));
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(StateBeat.instance.members, 0);
  });

  testWidgets('a new icon in place (status changed) swaps glyph and motion and pops in again', (tester) async {
    await tester.pumpWidget(_app(const IconBadge(icon: AppIcons.duoHourglass)));
    await _untilResting(tester);
    expect(StateBeat.instance.members, 1);
    await tester.pumpWidget(_app(const IconBadge(icon: AppIcons.duoCheckCircle)));
    expect(_painter(tester).glyph.motion, StateMotion.pop);
    expect(StateBeat.instance.members, 0, reason: 'the old rhythm stops');
    expect(tester.binding.hasScheduledFrame, isTrue, reason: 'the new glyph pops in');
    await _untilResting(tester);
    expect(StateBeat.instance.members, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('off-screen in a list: joins the beat but does not move until scrolled into view', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: ListView(
            children: const [
              SizedBox(height: 650),
              IconBadge(icon: AppIcons.duoSearch),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(IconBadge.firstDelay);
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'not visible — no first search');
    expect(StateBeat.instance.members, 1);
    await tester.pump(StateBeat.period);
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'beats skip an off-screen badge');

    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.pump(StateBeat.period);
    expect(tester.binding.hasScheduledFrame, isTrue, reason: 'visible again — moves on the beat');
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('as an AlertDialog icon the paint area stays square and centred (sparkles stay by the glyph)', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => const AlertDialog(
                    icon: IconBadge(icon: AppIcons.duoStar, size: 64, debugPhase: 0.4),
                    title: Text('Murojaat bekor qilinsinmi?'),
                    content: Text('Avtomatik yangilanish o\'chadi.'),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final paint = find.descendant(of: find.byType(IconBadge), matching: find.byType(CustomPaint)).first;
    expect(tester.getSize(paint), const Size(64, 64), reason: 'AlertDialog stretches its icon — the slot must not');
    expect(
      tester.getCenter(paint).dx,
      closeTo(tester.getCenter(find.text('Murojaat bekor qilinsinmi?')).dx, 0.5),
      reason: 'centred over the title',
    );
  });

  testWidgets('built below the fold: no hidden pop-in; scrolled into view it moves as soon as the scroll stops', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                SizedBox(height: 1200),
                IconBadge(icon: AppIcons.duoStar),
                SizedBox(height: 400),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(_painter(tester).intro.value, 1, reason: 'the pop-in is not played where nobody sees it');
    await tester.pumpAndSettle();
    await tester.pump(IconBadge.firstDelay);
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'not visible — no first move');
    expect(StateBeat.instance.members, 1);

    final plays = _countPlays(_act(tester));
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -900));
    await tester.pumpAndSettle();
    await tester.pump(IconBadge.firstDelay);
    await tester.pump(const Duration(milliseconds: 200));
    expect(plays(), 1, reason: 'moves right after the scroll stops, not on some later beat');
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('typing in a field on the same page: badges rest, the magnifier keeps searching; resumes after', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconBadge(key: ValueKey('lock'), icon: AppIcons.duoLock),
            IconBadge(key: ValueKey('search'), icon: AppIcons.duoSearch),
            SizedBox(width: 200, child: TextField()),
          ],
        ),
      ),
    );
    await _untilResting(tester);
    final lock = _countPlays(_act(tester, find.byKey(const ValueKey('lock'))));
    final search = _countPlays(_act(tester, find.byKey(const ValueKey('search'))));

    await tester.showKeyboard(find.byType(TextField));
    await tester.pump();
    for (var i = 0; i < 2; i++) {
      await tester.pump(StateBeat.period);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
    }
    expect(lock(), 0, reason: 'the user is typing on this page — the lock does not distract');
    expect(search(), greaterThan(0), reason: 'the magnifier "searches" while a query is typed (user example)');

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.pump(IconBadge.firstDelay);
    await tester.pump(const Duration(milliseconds: 200));
    expect(lock(), 1, reason: 'moves again right after typing stops');
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('under a dialog the page badge waits; it moves again right after the dialog closes', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: [
                const IconBadge(icon: AppIcons.duoBell),
                TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      content: TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('close')),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await _untilResting(tester);
    final plays = _countPlays(_act(tester));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await tester.pump(StateBeat.period);
      expect(tester.binding.hasScheduledFrame, isFalse, reason: 'covered by the dialog: no frames');
    }
    expect(plays(), 0);

    await tester.tap(find.text('close'));
    await tester.pumpAndSettle();
    await tester.pump(IconBadge.firstDelay);
    await tester.pump(const Duration(milliseconds: 200));
    expect(plays(), 1, reason: 'resumes right after the dialog closes');
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('app in the background: the shared beat stops; back in front it plays again on the beat', (tester) async {
    await tester.pumpWidget(_app(const IconBadge(icon: AppIcons.duoBell)));
    await _untilResting(tester);
    expect(StateBeat.instance.ticking, isTrue);
    final plays = _countPlays(_act(tester));
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    expect(StateBeat.instance.ticking, isFalse);
    await tester.pump(StateBeat.period * 2);
    expect(plays(), 0, reason: 'no moves in the background');

    for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    expect(StateBeat.instance.ticking, isTrue);
    await tester.pump(StateBeat.period);
    await tester.pump(const Duration(milliseconds: 100));
    expect(plays(), 1, reason: 'the next beat plays');
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Reduce Motion turned on mid-move: still at once, no frames; off again: moves after the short delay', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const IconBadge(icon: AppIcons.duoSearch)));
    await tester.pumpAndSettle();
    await tester.pump(IconBadge.firstDelay);
    await tester.pump(const Duration(milliseconds: 300));
    expect(_act(tester).value, greaterThan(0));

    await tester.pumpWidget(_app(const IconBadge(icon: AppIcons.duoSearch), reduce: true));
    expect(_painter(tester).still, isTrue);
    expect(_act(tester).value, 0);
    expect(StateBeat.instance.members, 0);
    await tester.pump(StateBeat.period * 2);
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pumpWidget(_app(const IconBadge(icon: AppIcons.duoSearch)));
    await tester.pump(IconBadge.firstDelay);
    await tester.pump(const Duration(milliseconds: 300));
    expect(_act(tester).value, greaterThan(0));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('hidden mid-move (TickerMode off): back at rest with no frames; shown again: moves after the delay', (
    tester,
  ) async {
    Widget page(bool on) => _app(
      TickerMode(
        enabled: on,
        child: const IconBadge(icon: AppIcons.duoSearch),
      ),
    );
    await tester.pumpWidget(page(true));
    await tester.pumpAndSettle();
    await tester.pump(IconBadge.firstDelay);
    await tester.pump(const Duration(milliseconds: 800));
    expect(_act(tester).value, greaterThan(0));

    await tester.pumpWidget(page(false));
    expect(_act(tester).value, 0);
    await tester.pump(StateBeat.period * 2);
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pumpWidget(page(true));
    await tester.pump(IconBadge.firstDelay);
    await tester.pump(const Duration(milliseconds: 300));
    expect(_act(tester).value, greaterThan(0));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('badges joining every 2 s do not starve the first one (the beat keeps its phase)', (tester) async {
    Widget page(int n) => _app(
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [for (var i = 0; i < n; i++) IconBadge(key: ValueKey(i), icon: AppIcons.duoBell, size: 40)],
      ),
    );
    await tester.pumpWidget(page(1));
    await _untilResting(tester);
    final plays = _countPlays(_act(tester, find.byKey(const ValueKey(0))));
    for (var n = 2; n <= 7; n++) {
      await tester.pumpWidget(page(n));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
    expect(plays(), greaterThanOrEqualTo(2), reason: 'the first badge kept its rhythm while others joined');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('moved with a GlobalKey mid-move: continues from where it was (no snap back to rest)', (tester) async {
    final key = GlobalKey();
    Widget host(bool row) => _app(
      row
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [IconBadge(key: key, icon: AppIcons.duoSearch)],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [IconBadge(key: key, icon: AppIcons.duoSearch)],
            ),
    );
    await tester.pumpWidget(host(true));
    await tester.pumpAndSettle();
    await tester.pump(IconBadge.firstDelay);
    await tester.pump(const Duration(milliseconds: 600));
    final before = _act(tester).value;
    expect(before, greaterThan(0));
    await tester.pumpWidget(host(false));
    expect(_act(tester).value, closeTo(before, 0.05));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_act(tester).value, greaterThan(before), reason: 'keeps moving');
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('debugPhase draws exactly that moment, with no pop-in and no timers', (tester) async {
    await tester.pumpWidget(_app(const IconBadge(icon: AppIcons.duoSearch, debugPhase: 0.3)));
    expect(_painter(tester).active.value, 0.3);
    expect(_painter(tester).intro.value, 1);
    expect(_painter(tester).still, isFalse);
    await tester.pump(const Duration(seconds: 12));
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(StateBeat.instance.members, 0);
  });

  testWidgets('every glyph and motion paints at every phase without errors (light and dark)', (tester) async {
    final icons = [for (final (icon, _) in StateGlyphs.entries) icon, AppIcons.sort];
    for (final dark in [false, true]) {
      for (final phase in [0.0, 0.13, 0.37, 0.52, 0.81, 1.0]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? AppTheme.dark() : AppTheme.light(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: Wrap(
                  children: [for (final i in icons) IconBadge(icon: i, size: 40, debugPhase: phase)],
                ),
              ),
            ),
          ),
        );
        // Rasmlar haqiqiy vaqtda yechiladi — `drawImageRect` yo'li ham tekshirilsin.
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    }
  });
}
