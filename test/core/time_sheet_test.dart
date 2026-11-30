import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/time_sheet.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts;
import 'core_kit_harness.dart';

// Vaqt va sana oynalari (2026-11-20 — Material pickerlar o'rniga): ilova
// ranglaridagi g'ildiraklar, 24 soat, daqiqa qadami, min/max (tashqarisi
// xira, g'ildirak chegaraga qaytadi), oy nomlari ilova yozuvida, "Tayyor" —
// natija, yopilsa — null; ekran o'quvchida sozlanadigan qiymat.

const _row = 40.0;

Widget _timeOpener({
  TimeOfDay initial = const TimeOfDay(hour: 9, minute: 30),
  TimeOfDay? min,
  TimeOfDay? max,
  int step = 1,
  required void Function(TimeOfDay? value) onResult,
}) => Builder(
  builder: (context) => TextButton(
    onPressed: () async => onResult(
      await showTimeSheet(context, title: 'Boshlanish vaqti', initial: initial, min: min, max: max, minuteStep: step),
    ),
    child: const Text('open'),
  ),
);

Widget _dateOpener({
  required DateTime initial,
  DateTime? min,
  DateTime? max,
  required void Function(DateTime? value) onResult,
}) => Builder(
  builder: (context) => TextButton(
    onPressed: () async => onResult(await showDateSheet(context, title: 'Sana', initial: initial, min: min, max: max)),
    child: const Text('open'),
  ),
);

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

/// G'ildirakni [rows] qatorga suradi (musbat — keyingi qiymatlar).
Future<void> _spin(WidgetTester tester, String key, int rows) async {
  await tester.drag(find.byKey(ValueKey(key)), Offset(0, -_row * rows));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('time: shows the value, wheels change it, "Done" returns it; closing returns null', (tester) async {
    TimeOfDay? result;
    var calls = 0;
    await pumpKit(tester, _timeOpener(onResult: (v) => (result = v, calls++)));
    await _open(tester);
    expect(find.text('09:30'), findsWidgets);
    await _spin(tester, 'time-sheet-hour', 2);
    await _spin(tester, 'time-sheet-minute', 5);
    expect(find.text('11:35'), findsOneWidget, reason: 'the big value follows the wheels');
    await tester.tap(find.text(kitL10n('uz').commonDone));
    await tester.pumpAndSettle();
    expect(result, const TimeOfDay(hour: 11, minute: 35));

    await _open(tester);
    await tester.tap(find.text(kitL10n('uz').commonCancel));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(result, isNull);
    await closeKit(tester);
  });

  testWidgets('time: a minute step; min/max — out-of-range rows are faded and the wheel snaps back', (tester) async {
    TimeOfDay? result;
    await pumpKit(
      tester,
      _timeOpener(
        initial: const TimeOfDay(hour: 7, minute: 12),
        min: const TimeOfDay(hour: 9, minute: 0),
        max: const TimeOfDay(hour: 18, minute: 0),
        step: 15,
        onResult: (v) => result = v,
      ),
    );
    await _open(tester);
    expect(find.text('09:00'), findsOneWidget, reason: 'clamped to the earliest time');
    final cs = Theme.of(tester.element(find.byType(ActionSheet))).colorScheme;
    final early = tester.widget<Text>(
      find.descendant(of: find.byKey(const ValueKey('time-sheet-hour')), matching: find.text('08')),
    );
    expect(early.style?.color, cs.onSurfaceVariant.withValues(alpha: 0.38), reason: 'before the minimum');
    // Minimumdan oldinga surilsa — chegaraga qaytadi.
    await _spin(tester, 'time-sheet-hour', -2);
    await tester.pumpAndSettle();
    expect(find.text('09:00'), findsOneWidget);
    // Daqiqa qadami: 00, 15, 30, 45.
    await _spin(tester, 'time-sheet-minute', 2);
    expect(find.text('09:30'), findsOneWidget);
    // Maksimumdan keyin — 18:00.
    await _spin(tester, 'time-sheet-hour', 12);
    await tester.pumpAndSettle();
    expect(find.text('18:00'), findsOneWidget);
    await tester.tap(find.text(kitL10n('uz').commonDone));
    await tester.pumpAndSettle();
    expect(result, const TimeOfDay(hour: 18, minute: 0));
    await closeKit(tester);
  });

  testWidgets('time: the screen reader can raise and lower each wheel', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpKit(tester, _timeOpener(onResult: (_) {}));
    await _open(tester);
    final l = kitL10n('uz');
    final hour = find.semantics.byLabel(l.coreKitHour);
    expect(hour.evaluate().single.value, '09');
    tester.semantics.increase(hour);
    await tester.pumpAndSettle();
    expect(find.text('10:30'), findsOneWidget);
    tester.semantics.decrease(find.semantics.byLabel(l.coreKitMinute));
    await tester.pumpAndSettle();
    expect(find.text('10:29'), findsOneWidget);
    handle.dispose();
    await closeKit(tester);
  });

  testWidgets('date: the day follows the month length; min/max; month names in the app script; "Done"', (tester) async {
    DateTime? result;
    await pumpKit(tester, _dateOpener(initial: DateTime(2026, 1, 31), onResult: (v) => result = v));
    await _open(tester);
    await _spin(tester, 'date-sheet-month', 1);
    await tester.tap(find.text(kitL10n('uz').commonDone));
    await tester.pumpAndSettle();
    expect(result, DateTime(2026, 2, 28), reason: '31 → 28 in February 2026');
    await closeKit(tester);

    await pumpKit(
      tester,
      _dateOpener(
        initial: DateTime(2026, 11, 20),
        min: DateTime(2026, 11, 10),
        max: DateTime(2026, 12, 5),
        onResult: (v) => result = v,
      ),
    );
    await _open(tester);
    await _spin(tester, 'date-sheet-month', 1);
    await tester.tap(find.text(kitL10n('uz').commonDone));
    await tester.pumpAndSettle();
    expect(result, DateTime(2026, 12, 5), reason: 'clamped to the latest date');
    await closeKit(tester);

    for (final (lang, month) in [('uz', 'Noyabr'), ('uz_Cyrl', 'Ноябрь'), ('ru', 'Ноябрь'), ('en', 'November')]) {
      await pumpKit(
        tester,
        _dateOpener(initial: DateTime(2026, 11, 20), onResult: (_) {}),
        lang: lang,
      );
      await _open(tester);
      expect(
        find.descendant(of: find.byKey(const ValueKey('date-sheet-month')), matching: find.text(month)),
        findsOneWidget,
        reason: lang,
      );
      await closeKit(tester);
    }
  });

  testWidgets('320–430 pt × uz/uz_Cyrl/ru/en × text ×1/1.3/2 (and dark): nothing is cut, no overflow', (tester) async {
    for (final lang in kitLangs) {
      for (final width in kitWidths) {
        for (final scale in kitScales) {
          await pumpKit(
            tester,
            _timeOpener(onResult: (_) {}),
            width: width,
            lang: lang,
            scale: scale,
          );
          await _open(tester);
          expectWhole(tester, 'time $lang $width ×$scale');
          await closeKit(tester);
          await pumpKit(
            tester,
            _dateOpener(initial: DateTime(2026, 9, 21), onResult: (_) {}),
            width: width,
            lang: lang,
            scale: scale,
            dark: scale == 2,
          );
          await _open(tester);
          expectWhole(tester, 'date $lang $width ×$scale');
          await closeKit(tester);
        }
      }
    }
  });
}
