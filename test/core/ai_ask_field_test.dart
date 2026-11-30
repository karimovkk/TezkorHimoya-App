import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_ask_field.dart';
import 'package:tezkor_himoya_app/core/widgets/hint_fit.dart';
import 'package:tezkor_himoya_app/core/widgets/running_light_painter.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

const _hints = ['Ish yoki qonun bo\'yicha savolingizni yozing', 'Savolingizni yozing…'];

/// Maydon ro'yxat tepasida, ostida baland bo'sh joy (pastga surish uchun).
/// [nested] — sahifa ichma-ich navigatorda (qobiq tabi kabi): oynalar ildiz
/// navigatorda ochiladi. [wrap] — sahifani o'raydi (masalan, `TickerMode`).
Future<void> _pump(
  WidgetTester tester, {
  bool reduceMotion = false,
  bool disableAnimations = false,
  bool nested = false,
  Widget Function(Widget page)? wrap,
  Widget? field,
}) async {
  Widget page(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(reduceMotion: reduceMotion, disableAnimations: disableAnimations),
    child: Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          field ?? AiAskField(hints: _hints, onSubmit: (_) {}, onOpen: () {}),
          const SizedBox(height: 3000),
        ],
      ),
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
/// kadr so'raganini qaytaradi.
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

ValueNotifier<int> _lapCounter(Animation<double> light) {
  final laps = ValueNotifier(0);
  light.addStatusListener((s) {
    if (s == AnimationStatus.forward) laps.value++;
  });
  return laps;
}

final _allLaps = AiAskField.firstDelay + (AiAskField.lap + AiAskField.rest) * AiAskField.laps;

Animation<double> _light(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(
      of: find.byType(AiAskField),
      matching: find.byWidgetPredicate((w) => w is CustomPaint && w.foregroundPainter is RunningLightPainter),
    ),
  );
  return (paint.foregroundPainter! as RunningLightPainter).progress;
}

Icon _icon(WidgetTester tester) =>
    tester.widget<Icon>(find.descendant(of: find.byType(IconButton), matching: find.byType(Icon)).last);

void main() {
  group('running light (same rules as the client home field)', () {
    testWidgets('a blue light runs one lap along the border, rests, then runs again', (tester) async {
      await _pump(tester);
      final light = _light(tester);
      expect(light.value, 0);
      await tester.pump(AiAskField.firstDelay);
      await tester.pump(AiAskField.lap ~/ 2);
      expect(light.value, closeTo(0.5, 0.02), reason: 'half a lap, at a constant speed');
      await tester.pump(AiAskField.lap ~/ 2);
      await tester.pump();
      expect(light.value, 1);
      await tester.pump(AiAskField.rest - const Duration(milliseconds: 50));
      expect(light.isAnimating, isFalse, reason: 'short rest');
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pump(const Duration(milliseconds: 500));
      expect(light.value, inExclusiveRange(0, 1));
    });

    testWidgets('two laps after the page appears, then it rests — no frames are asked for', (tester) async {
      await _pump(tester);
      final light = _light(tester);
      final laps = _lapCounter(light);
      await _frames(tester, _allLaps);
      expect(laps.value, AiAskField.laps);
      expect(await _frames(tester, const Duration(seconds: 15)), 0, reason: 'resting: nothing is drawn');
      expect(light.isAnimating, isFalse);
    });

    testWidgets('the light pauses while the user types and comes back after', (tester) async {
      await _pump(tester);
      final light = _light(tester);
      await tester.pump(AiAskField.firstDelay + const Duration(milliseconds: 300));
      expect(light.isAnimating, isTrue);
      await tester.showKeyboard(find.byType(EditableText));
      await tester.pump();
      expect(light.isAnimating, isFalse);
      await tester.pump(AiAskField.lap * 3);
      expect(light.value, 0, reason: 'no laps while focused');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      await tester.pump(AiAskField.rest + const Duration(milliseconds: 300));
      expect(light.isAnimating, isTrue);
    });

    testWidgets('no running light with reduced motion (iOS) or removed animations (Android)', (tester) async {
      for (final (reduce, disable) in [(true, false), (false, true)]) {
        await _pump(tester, reduceMotion: reduce, disableAnimations: disable);
        final light = _light(tester);
        await tester.pump(AiAskField.firstDelay + AiAskField.lap * 2);
        expect(light.value, 0);
        expect(light.isAnimating, isFalse);
      }
    });

    testWidgets('the light stops while the field is scrolled out of view', (tester) async {
      await _pump(tester);
      final light = _light(tester);
      await tester.pump(AiAskField.firstDelay + const Duration(milliseconds: 300));
      expect(light.isAnimating, isTrue);
      await tester.drag(find.byType(ListView), const Offset(0, -150));
      await tester.pump();
      expect(light.isAnimating, isFalse);
      await tester.drag(find.byType(ListView), const Offset(0, 150));
      await tester.pumpAndSettle();
      await tester.pump(AiAskField.rest + const Duration(milliseconds: 300));
      expect(light.isAnimating, isTrue);
    });

    testWidgets('another tab (TickerMode off): nothing; shown again — one more lap, then rest', (tester) async {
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
      shown.value = false;
      await _frames(tester, const Duration(seconds: 5));
      expect(laps.value, AiAskField.laps, reason: 'nothing while hidden');
      shown.value = true;
      await _frames(tester, AiAskField.rest + AiAskField.lap + const Duration(milliseconds: 300));
      expect(laps.value, AiAskField.laps + 1);
      expect(await _frames(tester, const Duration(seconds: 10)), 0, reason: 'then it rests again');
    });

    testWidgets('a dialog on the root navigator (page in a nested one): the light stops at once', (tester) async {
      await _pump(tester, nested: true);
      final light = _light(tester);
      final laps = _lapCounter(light);
      await tester.pump(AiAskField.firstDelay + const Duration(milliseconds: 300));
      expect(light.isAnimating, isTrue);
      unawaited(
        showDialog<void>(
          context: tester.element(find.byType(AiAskField)),
          builder: (_) => const AlertDialog(content: Text('busy')),
        ),
      );
      await tester.pump();
      await tester.pump(_frame);
      expect(light.isAnimating, isFalse, reason: 'stopped under the dialog');
      await _frames(tester, const Duration(milliseconds: 400));
      expect(await _frames(tester, const Duration(seconds: 5)), 0, reason: 'nothing is drawn under the dialog');
      Navigator.of(tester.element(find.text('busy'))).pop();
      await _frames(tester, AiAskField.rest + const Duration(milliseconds: 400));
      expect(light.isAnimating, isTrue, reason: 'the cut lap does not count — it runs again');
      await _frames(tester, _allLaps);
      expect(laps.value, AiAskField.laps + 1);
    });

    testWidgets('back from the background: one more lap; nothing while away', (tester) async {
      await _pump(tester);
      final laps = _lapCounter(_light(tester));
      await _frames(tester, _allLaps);
      final binding = tester.binding;
      for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
        binding.handleAppLifecycleStateChanged(s);
      }
      await _frames(tester, const Duration(seconds: 5));
      expect(laps.value, AiAskField.laps);
      for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        binding.handleAppLifecycleStateChanged(s);
      }
      await _frames(tester, AiAskField.rest + AiAskField.lap + const Duration(milliseconds: 300));
      expect(laps.value, AiAskField.laps + 1);
    });
  });

  group('actions', () {
    testWidgets('empty: grey AI glyph opens the page; typed: blue send gives the trimmed text and clears', (
      tester,
    ) async {
      var opened = 0;
      final sent = <String>[];
      await _pump(
        tester,
        disableAnimations: true,
        field: AiAskField(hints: _hints, onSubmit: sent.add, onOpen: () => opened++, openTooltip: 'TH AI'),
      );
      expect(_icon(tester).icon, AppIcons.ai);
      await tester.tap(find.byType(IconButton));
      await tester.pump();
      expect(opened, 1);
      expect(sent, isEmpty);

      await tester.enterText(find.byType(TextField), '  Muddat qachon tugaydi?  ');
      await tester.pump();
      expect(_icon(tester).icon, AppIcons.sendFill);
      await tester.tap(find.byType(IconButton));
      await tester.pump();
      expect(sent, ['Muddat qachon tugaydi?']);
      expect(opened, 1);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    });

    testWidgets('keyboard "send": empty field only closes the keyboard; with text it sends', (tester) async {
      var opened = 0;
      final sent = <String>[];
      await _pump(
        tester,
        disableAnimations: true,
        field: AiAskField(hints: _hints, onSubmit: sent.add, onOpen: () => opened++),
      );
      await tester.enterText(find.byType(TextField), '   ');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();
      expect(opened, 0);
      expect(sent, isEmpty);
      await tester.enterText(find.byType(TextField), 'Savol');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();
      expect(sent, ['Savol']);
    });

    testWidgets('without onOpen an empty field shows a disabled send', (tester) async {
      await _pump(
        tester,
        disableAnimations: true,
        field: AiAskField(hints: _hints, onSubmit: (_) {}),
      );
      expect(_icon(tester).icon, AppIcons.sendFill);
      expect(tester.widget<IconButton>(find.byType(IconButton)).onPressed, isNull);
    });

    testWidgets('busy: the glyph stops the answer (or is disabled); typed text is not sent', (tester) async {
      final controller = TextEditingController(text: 'Keyingi savol');
      addTearDown(controller.dispose);
      var stopped = 0;
      final sent = <String>[];
      await _pump(
        tester,
        disableAnimations: true,
        field: AiAskField(
          hints: _hints,
          controller: controller,
          busy: true,
          onSubmit: sent.add,
          onStop: () => stopped++,
          stopTooltip: 'stop',
        ),
      );
      expect(_icon(tester).icon, AppIcons.stopFill);
      await tester.tap(find.byType(IconButton));
      await tester.pump();
      expect(stopped, 1);
      await tester.showKeyboard(find.byType(EditableText));
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();
      expect(sent, isEmpty);
      expect(controller.text, 'Keyingi savol', reason: 'kept for later');

      await _pump(
        tester,
        disableAnimations: true,
        field: AiAskField(hints: _hints, onSubmit: sent.add, busy: true),
      );
      expect(tester.widget<IconButton>(find.byType(IconButton)).onPressed, isNull);
    });

    testWidgets('the question is capped at maxLength', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await _pump(
        tester,
        disableAnimations: true,
        field: AiAskField(hints: _hints, onSubmit: (_) {}, controller: controller, maxLength: 10),
      );
      await tester.enterText(find.byType(TextField), 'a' * 50);
      expect(controller.text.length, 10);
    });

    testWidgets('field 48 pt high, the glyph button a full 48 × 48', (tester) async {
      await _pump(tester, disableAnimations: true);
      expect(tester.getSize(find.byType(AiAskField)).height, AiAskField.height);
      expect(tester.getSize(find.byType(IconButton)), const Size(48, 48));
    });
  });

  group('layout with real fonts', () {
    setUpAll(loadPreviewFonts);

    testWidgets('the hint is one whole line and nothing overflows (320–430 pt, 4 scripts, text ×1/1.3/2, dark)', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
        final l = await AppLocalizations.delegate.load(previewLocale(lang));
        final hints = HintFit.variants(l.lawyerAiHints);
        for (final width in [320.0, 375.0, 393.0, 430.0]) {
          for (final scale in [1.0, 1.3, 2.0]) {
            for (final dark in [false, true]) {
              tester.view.physicalSize = Size(width * 3, 400 * 3);
              tester.view.devicePixelRatio = 3;
              await tester.pumpWidget(
                MaterialApp(
                  theme: dark ? AppTheme.dark() : AppTheme.light(),
                  localizationsDelegates: const [
                    AppLocalizations.delegate,
                    GlobalMaterialLocalizations.delegate,
                    GlobalCupertinoLocalizations.delegate,
                    GlobalWidgetsLocalizations.delegate,
                  ],
                  supportedLocales: AppLocalizations.supportedLocales,
                  locale: previewLocale(lang),
                  home: Builder(
                    builder: (context) => MediaQuery(
                      data: MediaQuery.of(context)
                          .copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
                      child: Scaffold(
                        body: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [AiAskField(hints: hints, onSubmit: (_) {}, onOpen: () {})],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
              await tester.pump();
              final where = '$lang $width ×$scale ${dark ? 'dark' : 'light'}';
              expect(tester.takeException(), isNull, reason: where);
              final hint = find.descendant(
                of: find.byType(AiAskField),
                matching: find.byWidgetPredicate((w) => w is Text && hints.contains(w.data)),
              );
              expect(hint, findsOneWidget, reason: where);
              final paragraph = tester.renderObject<RenderParagraph>(
                find.descendant(of: hint, matching: find.byType(RichText)),
              );
              // Hech qachon "…" bilan kesilmaydi; ×1 va ×1,3 da — bitta qator.
              expect(paragraph.didExceedMaxLines, isFalse, reason: '$where: "${tester.widget<Text>(hint).data}"');
              if (scale <= 1.3) {
                final field = tester.widget<TextField>(find.byType(TextField));
                expect(field.decoration!.hintMaxLines, 1, reason: '$where: one line');
              }
              expect(tester.getSize(find.byType(IconButton)).height, greaterThanOrEqualTo(48), reason: where);
            }
          }
        }
      }
    });
  });
}
