import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/running_light_painter.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_prompt_bar.dart';

/// AI sahifasidagi savol maydoni nuri (2026-11-21, telefon qizimasin):
/// maydon ko'ringach 2 marta aylanadi va dam oladi (kadr so'ralmaydi),
/// yozayotganda va "Harakatni kamaytirish"da (iOS ham) — yo'q; orqa fon
/// `BackdropFilter` siz.
Future<void> _pump(
  WidgetTester tester, {
  bool shown = true,
  bool reduceMotion = false,
  bool disableAnimations = false,
}) async {
  tester.view.physicalSize = const Size(393 * 3, 300 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.aiNight(),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('uz'),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(reduceMotion: reduceMotion, disableAnimations: disableAnimations),
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [AiPromptBar(onSubmit: (_) {}, shown: shown)],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Animation<double> _light(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(
      of: find.byType(AiPromptBar),
      matching: find.byWidgetPredicate((w) => w is CustomPaint && w.foregroundPainter is RunningLightPainter),
    ),
  );
  return (paint.foregroundPainter! as RunningLightPainter).progress;
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  testWidgets('the light runs two laps after the bar appears, then rests — no more frames', (tester) async {
    expect(AiPromptBar.laps, 2);
    await _pump(tester);
    final light = _light(tester);
    expect(light.value, 0);

    await tester.pump(AiPromptBar.firstDelay);
    await tester.pump(AiPromptBar.lap ~/ 2);
    expect(light.value, closeTo(0.5, 0.02), reason: 'first lap, constant speed');
    // Aylanish oxiridan bir kadr keyin — tugagan.
    await tester.pump(AiPromptBar.lap ~/ 2 + const Duration(milliseconds: 20));
    expect(light.isAnimating, isFalse, reason: 'short rest between the laps');
    await tester.pump(AiPromptBar.rest);
    await tester.pump(const Duration(milliseconds: 500));
    expect(light.value, inExclusiveRange(0, 1), reason: 'second lap');
    await tester.pump(AiPromptBar.lap);
    expect(light.isAnimating, isFalse);

    // Dam: boshqa aylanish yo'q, kadr so'ralmaydi.
    for (var i = 0; i < 5; i++) {
      await tester.pump(AiPromptBar.lap + AiPromptBar.rest);
      expect(light.isAnimating, isFalse, reason: 'rests for good');
    }
    expect(tester.binding.hasScheduledFrame, isFalse);
    await _close(tester);
  });

  testWidgets('typing stops the light and cancels the remaining laps', (tester) async {
    await _pump(tester);
    final light = _light(tester);
    await tester.pump(AiPromptBar.firstDelay + const Duration(milliseconds: 300));
    expect(light.isAnimating, isTrue);

    await tester.showKeyboard(find.byType(EditableText));
    await tester.pump();
    expect(light.isAnimating, isFalse);
    expect(light.value, 0);
    await tester.pump(AiPromptBar.lap * 3);
    expect(light.value, 0, reason: 'no laps while focused');

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.pump(AiPromptBar.lap * 3);
    expect(light.isAnimating, isFalse, reason: 'the laps were spent — the bar keeps resting');
    // Matn maydonining o'z (fokus chegarasi) animatsiyasi tugashi uchun.
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);
    await _close(tester);
  });

  testWidgets('hidden bar has no light; showing it again runs the laps again', (tester) async {
    await _pump(tester, shown: false);
    final light = _light(tester);
    await tester.pump(AiPromptBar.firstDelay + AiPromptBar.lap);
    expect(light.value, 0);
    expect(tester.binding.hasScheduledFrame, isFalse);

    await _pump(tester);
    await tester.pump(AiPromptBar.firstDelay + const Duration(milliseconds: 300));
    expect(_light(tester).isAnimating, isTrue);

    // Yashirildi (masalan, bo'limga qaytib halqa qayta yig'ilmoqda) — darhol o'chadi.
    await _pump(tester, shown: false);
    await tester.pump();
    expect(_light(tester).value, 0);
    expect(_light(tester).isAnimating, isFalse);
    await _close(tester);
  });

  for (final (name, ios, android) in const [('iOS Reduce Motion', true, false), ('Android', false, true)]) {
    testWidgets('$name: no light at all', (tester) async {
      await _pump(tester, reduceMotion: ios, disableAnimations: android);
      final light = _light(tester);
      await tester.pump(AiPromptBar.firstDelay + AiPromptBar.lap);
      expect(light.value, 0);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await _close(tester);
    });
  }

  testWidgets('no backdrop blur: a near-opaque night fill with the white glass tint', (tester) async {
    await _pump(tester);
    expect(find.descendant(of: find.byType(AiPromptBar), matching: find.byType(BackdropFilter)), findsNothing);
    final box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(AiPromptBar),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is DecoratedBox && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).border != null,
            ),
          )
          .first,
    );
    final gradient = (box.decoration as BoxDecoration).gradient! as LinearGradient;
    final cs = AppTheme.aiNight().colorScheme;
    final night = AppColors.aiNight(cs).last;
    for (final c in gradient.colors) {
      expect(c.a, greaterThan(0.9), reason: 'what is behind barely shows through');
      // Tungi rangga oqish tus qo'shilgan — ko'k kanal tungidan ko'proq.
      expect(c.b, greaterThanOrEqualTo(night.b));
    }
    await _close(tester);
  });
}
