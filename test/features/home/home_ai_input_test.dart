import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/home_ai_input.dart';

/// Maydon ro'yxat tepasida, ostida baland bo'sh joy (pastga surish uchun).
/// [nested] — sahifa ichma-ich navigatorda (ilovadagi qobiq tabi kabi): oynalar
/// ildiz navigatorda ochiladi. [wrap] — sahifani o'raydi (masalan, `TickerMode`).
Future<void> _pump(
  WidgetTester tester, {
  bool reduceMotion = false,
  bool disableAnimations = false,
  bool nested = false,
  Widget Function(Widget page)? wrap,
}) async {
  Widget page(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(reduceMotion: reduceMotion, disableAnimations: disableAnimations),
    child: Scaffold(
      body: ListView(padding: const EdgeInsets.all(16), children: const [HomeAiInput(), SizedBox(height: 3000)]),
    ),
  );
  final Widget home = nested
      ? Navigator(onGenerateRoute: (_) => MaterialPageRoute<void>(builder: page))
      : Builder(builder: page);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('uz'),
      home: wrap?.call(home) ?? home,
    ),
  );
}

const _frame = Duration(milliseconds: 16);
int _drawn = 0;
bool _counting = false;

/// Qurilmadagidek 16 ms qadamlar bilan [d] o'tkazadi va shu vaqtda ilova nechta
/// kadr so'raganini qaytaradi (test binding'i kadrni faqat so'ralganda chizadi).
Future<int> _frames(WidgetTester tester, Duration d) async {
  if (!_counting) {
    _counting = true;
    SchedulerBinding.instance.addPersistentFrameCallback((_) => _drawn++);
  }
  final start = _drawn;
  for (var t = Duration.zero; t < d; t += _frame) {
    await tester.pump(_frame);
  }
  return _drawn - start;
}

/// Boshlangan aylanishlar soni.
ValueNotifier<int> _lapCounter(Animation<double> light) {
  final laps = ValueNotifier(0);
  light.addStatusListener((s) {
    if (s == AnimationStatus.forward) laps.value++;
  });
  return laps;
}

/// [HomeAiInput.laps] ta aylanish to'liq o'tadigan vaqt (birinchisigacha kutish bilan).
final _allLaps = HomeAiInput.firstDelay + (HomeAiInput.lap + HomeAiInput.rest) * HomeAiInput.laps;

/// Chegara bo'ylab yuguruvchi yorug'likning holati (0 — yo'q, 0..1 — aylanmoqda).
Animation<double> _light(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(of: find.byType(HomeAiInput), matching: find.byType(CustomPaint)).first,
  );
  // ignore: avoid_dynamic_calls
  return (paint.foregroundPainter! as dynamic).progress as Animation<double>;
}

void main() {
  testWidgets('a blue light runs one lap along the border, rests, then runs again', (tester) async {
    await _pump(tester);
    final light = _light(tester);
    expect(light.value, 0);

    await tester.pump(HomeAiInput.firstDelay);
    await tester.pump(HomeAiInput.lap ~/ 2);
    expect(light.value, closeTo(0.5, 0.02), reason: 'half a lap, at a constant speed');
    await tester.pump(HomeAiInput.lap ~/ 2);
    await tester.pump();
    expect(light.value, 1, reason: 'lap finished');

    // Dam: yorug'lik yo'q, keyin yana aylanadi.
    await tester.pump(HomeAiInput.rest - const Duration(milliseconds: 50));
    expect(light.isAnimating, isFalse);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump(const Duration(milliseconds: 500));
    expect(light.value, inExclusiveRange(0, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the light pauses while the user types and comes back after', (tester) async {
    await _pump(tester);
    final light = _light(tester);
    await tester.pump(HomeAiInput.firstDelay + const Duration(milliseconds: 300));
    expect(light.isAnimating, isTrue);

    await tester.showKeyboard(find.byType(EditableText));
    await tester.pump();
    expect(light.isAnimating, isFalse);
    await tester.pump(HomeAiInput.lap * 3);
    expect(light.value, 0, reason: 'no laps while focused');

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.pump(HomeAiInput.rest + const Duration(milliseconds: 300));
    expect(light.isAnimating, isTrue);
  });

  testWidgets('no running light with reduced motion (iOS) or removed animations (Android)', (tester) async {
    for (final (reduce, disable) in [(true, false), (false, true)]) {
      await _pump(tester, reduceMotion: reduce, disableAnimations: disable);
      final light = _light(tester);
      await tester.pump(HomeAiInput.firstDelay + HomeAiInput.lap * 2);
      expect(light.value, 0);
      expect(light.isAnimating, isFalse);
    }
  });

  testWidgets('the light stops while the field is scrolled out of view and comes back', (tester) async {
    await _pump(tester);
    final light = _light(tester);
    await tester.pump(HomeAiInput.firstDelay + const Duration(milliseconds: 300));
    expect(light.isAnimating, isTrue);

    // Ekrandan chiqdi, lekin ro'yxat uni hali saqlab turibdi (kesh hududida).
    await tester.drag(find.byType(ListView), const Offset(0, -150));
    await tester.pump();
    expect(find.byType(HomeAiInput, skipOffstage: false), findsOneWidget);
    expect(light.isAnimating, isFalse);
    await tester.pump(HomeAiInput.lap * 2);
    expect(light.value, 0);

    await tester.drag(find.byType(ListView), const Offset(0, 150));
    await tester.pumpAndSettle();
    await tester.pump(HomeAiInput.rest + const Duration(milliseconds: 300));
    expect(light.isAnimating, isTrue);
  });

  testWidgets('two laps after the page appears, then it rests — no frames are asked for', (tester) async {
    await _pump(tester);
    final light = _light(tester);
    final laps = _lapCounter(light);
    await _frames(tester, _allLaps);
    expect(laps.value, HomeAiInput.laps);
    expect(await _frames(tester, const Duration(seconds: 15)), 0, reason: 'resting: nothing is drawn');
    expect(laps.value, HomeAiInput.laps);
    expect(light.isAnimating, isFalse);
  });

  testWidgets('shown again (another tab and back): one more lap, then it rests again', (tester) async {
    final shown = ValueNotifier(true);
    addTearDown(shown.dispose);
    await _pump(
      tester,
      wrap: (page) => ValueListenableBuilder<bool>(
        valueListenable: shown,
        builder: (_, v, child) => TickerMode(enabled: v, child: child!),
        child: page,
      ),
    );
    final light = _light(tester);
    final laps = _lapCounter(light);
    await _frames(tester, _allLaps);
    expect(laps.value, HomeAiInput.laps);

    shown.value = false;
    await _frames(tester, const Duration(seconds: 5));
    expect(laps.value, HomeAiInput.laps, reason: 'nothing while hidden');

    shown.value = true;
    await _frames(tester, HomeAiInput.rest + const Duration(milliseconds: 300));
    expect(light.isAnimating, isTrue, reason: 'one more lap when shown again');
    await _frames(tester, HomeAiInput.lap);
    expect(laps.value, HomeAiInput.laps + 1);
    expect(await _frames(tester, const Duration(seconds: 10)), 0, reason: 'then it rests again');
    expect(laps.value, HomeAiInput.laps + 1);
  });

  testWidgets('a dialog on the root navigator (the page sits in a nested one, like a shell tab): the light stops at '
      'once, nothing moves under it; after it closes the cut lap runs again', (tester) async {
    await _pump(tester, nested: true);
    final light = _light(tester);
    final laps = _lapCounter(light);
    await tester.pump(HomeAiInput.firstDelay + const Duration(milliseconds: 300));
    expect(light.isAnimating, isTrue);

    unawaited(
      showDialog<void>(
        context: tester.element(find.byType(HomeAiInput)),
        builder: (_) => const AlertDialog(content: Text('busy')),
      ),
    );
    await tester.pump();
    await tester.pump(_frame);
    expect(light.isAnimating, isFalse, reason: 'stopped under the dialog');
    expect(light.value, 0, reason: 'the cut lap is not left on the border');
    await _frames(tester, const Duration(milliseconds: 400)); // oynaning kirishi
    expect(await _frames(tester, const Duration(seconds: 10)), 0, reason: 'nothing is drawn under the dialog');
    expect(laps.value, 1);

    Navigator.of(tester.element(find.text('busy'))).pop();
    await _frames(tester, HomeAiInput.rest + const Duration(milliseconds: 400));
    expect(light.isAnimating, isTrue, reason: 'the cut lap does not count — it runs again');
    await _frames(tester, _allLaps);
    expect(laps.value, HomeAiInput.laps + 1, reason: 'the cut one and the one left');
    expect(await _frames(tester, const Duration(seconds: 5)), 0);
  });

  testWidgets('a dialog opened after both laps: still nothing under it; closing it gives one more lap', (tester) async {
    await _pump(tester, nested: true);
    final light = _light(tester);
    final laps = _lapCounter(light);
    await _frames(tester, _allLaps);
    expect(laps.value, HomeAiInput.laps);

    unawaited(
      showDialog<void>(
        context: tester.element(find.byType(HomeAiInput)),
        builder: (_) => const AlertDialog(content: Text('busy')),
      ),
    );
    await _frames(tester, const Duration(milliseconds: 400)); // oynaning kirishi
    expect(await _frames(tester, const Duration(seconds: 5)), 0);
    Navigator.of(tester.element(find.text('busy'))).pop();
    await _frames(tester, HomeAiInput.rest + const Duration(milliseconds: 400));
    expect(light.isAnimating, isTrue);
    await _frames(tester, HomeAiInput.lap + const Duration(seconds: 3));
    expect(laps.value, HomeAiInput.laps + 1);
    expect(light.isAnimating, isFalse);
  });

  testWidgets('back from the background: one more lap; nothing while away', (tester) async {
    await _pump(tester);
    final light = _light(tester);
    final laps = _lapCounter(light);
    await _frames(tester, _allLaps);
    final binding = tester.binding;
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      binding.handleAppLifecycleStateChanged(s);
    }
    await _frames(tester, const Duration(seconds: 5));
    expect(laps.value, HomeAiInput.laps);
    for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      binding.handleAppLifecycleStateChanged(s);
    }
    await _frames(tester, HomeAiInput.rest + const Duration(milliseconds: 300));
    expect(light.isAnimating, isTrue);
    await _frames(tester, HomeAiInput.lap + const Duration(seconds: 3));
    expect(laps.value, HomeAiInput.laps + 1);
  });

  testWidgets('the rest survives the list dropping the field far below and building it again', (tester) async {
    await _pump(tester);
    final laps = _lapCounter(_light(tester));
    await _frames(tester, _allLaps);
    expect(laps.value, HomeAiInput.laps);
    // Uzoq pastga: ro'yxat maydonni (matnsiz — tirik saqlanmaydi) o'chiradi.
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.byType(HomeAiInput, skipOffstage: false), findsNothing);
    await tester.drag(find.byType(ListView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    final light = _light(tester);
    final again = _lapCounter(light);
    expect(await _frames(tester, _allLaps), 0, reason: 'a rebuilt field keeps resting');
    expect(again.value, 0);
    expect(light.isAnimating, isFalse);
  });
}
