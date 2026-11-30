import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/tick_checkbox.dart';

/// Belgilash katakchasi o'z holatini [value] dan oladi; bu host uni ushlab turadi.
class _Holder extends StatefulWidget {
  const _Holder({this.enabled = true, this.error = false});

  final bool enabled;
  final bool error;

  @override
  State<_Holder> createState() => _HolderState();
}

class _HolderState extends State<_Holder> {
  bool value = false;

  @override
  Widget build(BuildContext context) => TickCheckbox(
        value: value,
        error: widget.error,
        onChanged: widget.enabled ? (v) => setState(() => value = v) : null,
        label: const Text('Roziman'),
      );
}

Widget _host(Widget child, {bool reduceMotion = false}) => MaterialApp(
      theme: AppTheme.light(),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
          child: Scaffold(body: Center(child: child)),
        ),
      ),
    );

bool _value(WidgetTester tester) => tester.widget<TickCheckbox>(find.byType(TickCheckbox)).value;

void main() {
  testWidgets('tapping the label ticks it and draws the tick in 400 ms; untick is instant', (tester) async {
    await tester.pumpWidget(_host(const _Holder()));
    expect(_value(tester), isFalse);

    await tester.tap(find.text('Roziman'));
    await tester.pump();
    expect(_value(tester), isTrue);
    expect(tester.getSemantics(find.byType(TickCheckbox)), isSemantics(isChecked: true));
    // "✓" chizilmoqda (qisqa qism, keyin uzun qism).
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.hasRunningAnimations, isFalse);

    // Belgi olinganda "✓" teskari o'ynalmaydi — faqat chegara rangi (200 ms).
    await tester.tap(find.byType(TickCheckbox));
    await tester.pump();
    expect(_value(tester), isFalse);
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('disabled: taps are ignored and the control is faded', (tester) async {
    await tester.pumpWidget(_host(const _Holder(enabled: false)));
    await tester.tap(find.text('Roziman'));
    await tester.pump();
    expect(_value(tester), isFalse);
    final opacity = tester.widget<Opacity>(
      find.descendant(of: find.byType(TickCheckbox), matching: find.byType(Opacity)).first,
    );
    expect(opacity.opacity, 0.55);
  });

  testWidgets('an error shakes the box once', (tester) async {
    await tester.pumpWidget(_host(const _Holder()));
    await tester.pumpWidget(_host(const _Holder(error: true)));
    await tester.pump();
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(const Duration(milliseconds: 450));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('reduce motion: the tick appears without animation', (tester) async {
    await tester.pumpWidget(_host(const _Holder(), reduceMotion: true));
    await tester.tap(find.text('Roziman'));
    await tester.pump();
    expect(_value(tester), isTrue);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
