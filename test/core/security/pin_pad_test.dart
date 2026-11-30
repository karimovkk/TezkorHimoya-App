import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_dots.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_entry_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_keypad.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_panel.dart';

import '../../helpers/app_harness.dart';

const _metrics = PinPanelMetrics(
  k: 72,
  gv: 14,
  gh: 28,
  gap: 24,
  titleGap: 28,
  messageGap: 12,
  showMark: true,
  landscape: false,
  contentWidth: 300,
);

/// Nuqtalar va klaviatura (qulf ekranidagidek ulangan).
class _Pad extends StatefulWidget {
  const _Pad({required this.entry, this.enabled = true, this.onComplete});

  final PinEntryController entry;
  final bool enabled;
  final VoidCallback? onComplete;

  @override
  State<_Pad> createState() => _PadState();
}

class _PadState extends State<_Pad> {
  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.primary,
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PinDots(controller: widget.entry),
          ListenableBuilder(
            listenable: widget.entry,
            builder: (context, _) => PinKeypad(
              metrics: _metrics,
              enabled: widget.enabled,
              showBackspace: widget.entry.count > 0,
              onDigit: (d) {
                if (widget.entry.add(d)) widget.onComplete?.call();
              },
              onBackspace: widget.entry.backspace,
              onClear: widget.entry.clear,
            ),
          ),
        ],
      ),
    ),
  );
}

void main() {
  late PinEntryController entry;
  setUp(() => entry = PinEntryController());
  tearDown(() => entry.dispose());

  Future<void> pump(WidgetTester tester, {bool enabled = true, VoidCallback? onComplete, bool reduce = false}) async {
    if (reduce) {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    }
    await tester.pumpWidget(appHarness(_Pad(entry: entry, enabled: enabled, onComplete: onComplete)));
    await tester.pump();
  }

  Future<void> tapDigit(WidgetTester tester, int d) async {
    await tester.tap(find.bySemanticsLabel('$d'));
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('digits, backspace and long-press clear; the length is limited', (tester) async {
    await pump(tester);
    expect(find.byIcon(const IconData(0xe0ae, fontFamily: 'PhosphorRegular')), findsOneWidget);
    await tapDigit(tester, 1);
    await tapDigit(tester, 2);
    expect(entry.count, 2);
    await tester.tap(find.bySemanticsLabel("O'chirish"));
    await tester.pump(const Duration(milliseconds: 200));
    expect(entry.count, 1);
    await tapDigit(tester, 3);
    await tester.longPress(find.bySemanticsLabel("O'chirish"));
    await tester.pump(const Duration(milliseconds: 200));
    expect(entry.count, 0);
    for (final d in [4, 5, 6, 7, 8]) {
      await tapDigit(tester, d);
    }
    expect(entry.count, 4, reason: 'never more than four');
  });

  testWidgets('completion fires once; take() zeroes the inner buffer', (tester) async {
    var done = 0;
    await pump(tester, onComplete: () => done++);
    for (final d in [1, 3, 5, 7, 9]) {
      await tapDigit(tester, d);
    }
    expect(done, 1);
    final pin = entry.take();
    expect(pin, [1, 3, 5, 7]);
    expect(entry.take(), [0, 0, 0, 0], reason: 'the inner buffer is zeroed');
  });

  testWidgets('disabled: taps and hardware keys are ignored', (tester) async {
    await pump(tester, enabled: false);
    await tapDigit(tester, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    expect(entry.count, 0);
  });

  testWidgets('hardware keyboard: number row, numpad and Backspace', (tester) async {
    await pump(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.sendKeyEvent(LogicalKeyboardKey.numpad5);
    expect(entry.take(), [1, 5]);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    expect(entry.count, 1);
  });

  testWidgets('every digit and backspace gives a selection haptic', (tester) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') calls.add('${call.arguments}');
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await pump(tester);
    await tapDigit(tester, 4);
    await tapDigit(tester, 2);
    await tester.tap(find.bySemanticsLabel("O'chirish"));
    await tester.pump(const Duration(milliseconds: 200));
    expect(calls, [
      'HapticFeedbackType.selectionClick',
      'HapticFeedbackType.selectionClick',
      'HapticFeedbackType.selectionClick',
    ]);
  });

  testWidgets('a wrong code shakes the dots (not under reduce motion)', (tester) async {
    await pump(tester);
    final row = find.descendant(of: find.byType(PinDots), matching: find.byType(Row));
    final x0 = tester.getTopLeft(row).dx;
    entry.fail();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.getTopLeft(row).dx, isNot(closeTo(x0, 0.5)));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.getTopLeft(row).dx, closeTo(x0, 0.01));

    await pump(tester, reduce: true);
    final x1 = tester.getTopLeft(row).dx;
    entry.fail();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.getTopLeft(row).dx, closeTo(x1, 0.01));
  });

  testWidgets('semantics: one live node for the dots; digits never appear as text', (tester) async {
    await pump(tester);
    for (final d in [8, 6]) {
      await tapDigit(tester, d);
    }
    expect(find.bySemanticsLabel('PIN-kod: 2 / 4'), findsOneWidget);
    expect(find.descendant(of: find.byType(PinDots), matching: find.byType(Text)), findsNothing);
    // Kiritilgan ketma-ketlik hech qaysi matnda yo'q.
    for (final t in tester.widgetList<Text>(find.byType(Text))) {
      expect(t.data ?? '', isNot(contains('86')));
    }
    for (final t in tester.widgetList<RichText>(find.byType(RichText))) {
      expect(t.text.toPlainText(), isNot(contains('86')));
    }
  });

  testWidgets('every key target is at least 48 pt', (tester) async {
    await pump(tester);
    for (final d in List.generate(10, (i) => i)) {
      final size = tester.getSize(find.bySemanticsLabel('$d'));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
    await tapDigit(tester, 5);
    final back = tester.getSize(find.bySemanticsLabel("O'chirish"));
    expect(back.shortestSide, greaterThanOrEqualTo(48));
  });
}
