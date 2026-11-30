import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';

// FilterSwitcher (2026-11-24, egasi: "filter yoqilsa sekin silliq yuklansin,
// foydalanuvchiga bilinsin"): kalit o'zgarganda eski mazmun so'nadi, yangisi
// pastdan ko'tarilib chiqadi; kalit o'sha — joyida yangilanadi; "Harakatni
// kamaytirish"da darhol; chiqayotgan mazmunning holati saqlanadi; joylashuv
// o'ralmagandagidek; tinch turganda kadr yo'q. Sliver varianti — so'nib kiradi.

class _Probe extends StatefulWidget {
  const _Probe(this.label, {this.height = 40});

  final String label;
  final double height;

  static final created = <String>[];

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  void initState() {
    super.initState();
    _Probe.created.add(widget.label);
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: widget.height,
    child: Align(alignment: Alignment.topLeft, child: Text(widget.label)),
  );
}

Future<void> _pump(WidgetTester tester, Widget child, {bool reduce = false}) async {
  tester.view.physicalSize = const Size(375 * 3, 812 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
          child: Scaffold(body: child),
        ),
      ),
    ),
  );
}

Widget _list(String key, Widget child) => ListView(
  padding: const EdgeInsets.all(16),
  children: [
    const SizedBox(height: 44, child: Text('filters')),
    FilterSwitcher(filterKey: key, child: child),
    const SizedBox(height: 20, child: Text('below')),
  ],
);

double _opacityOf(WidgetTester tester, String text) {
  final o = find.ancestor(of: find.text(text), matching: find.byType(Opacity));
  return o.evaluate().isEmpty ? 1 : tester.widget<Opacity>(o.first).opacity;
}

void main() {
  setUp(_Probe.created.clear);

  testWidgets('a new key: the old content fades out, the new one fades in rising; then only the new one', (
    tester,
  ) async {
    await _pump(tester, _list('a', const _Probe('A', height: 300)));
    await tester.pumpAndSettle();
    final restA = tester.getTopLeft(find.text('A'));

    await _pump(tester, _list('b', const _Probe('B', height: 120)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 70));
    expect(find.text('A'), findsOneWidget, reason: 'the old one is still fading out');
    expect(find.text('B'), findsOneWidget);
    expect(_opacityOf(tester, 'A'), lessThan(1));
    await tester.pump(const Duration(milliseconds: 90));
    // Yangisi paydo bo'lmoqda va hali joyiga ko'tarilmagan.
    final rising = tester.getTopLeft(find.text('B'));
    expect(_opacityOf(tester, 'B'), inExclusiveRange(0, 1));
    expect(rising.dy, greaterThan(restA.dy + 0.5), reason: 'rises from below');
    await tester.pumpAndSettle();
    expect(find.text('A'), findsNothing);
    expect(tester.getTopLeft(find.text('B')).dy, moreOrLessEquals(restA.dy, epsilon: 0.01), reason: 'top-aligned');
    // Balandlik yangisiga silliq keldi — pastdagi qism uning ostida.
    expect(tester.getTopLeft(find.text('below')).dy, moreOrLessEquals(restA.dy + 120, epsilon: 0.5));
    expect(tester.takeException(), isNull);
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'idle: no frames');
  });

  testWidgets('the same key: the content updates in place, no transition', (tester) async {
    await _pump(tester, _list('a', const _Probe('A')));
    await tester.pumpAndSettle();
    await _pump(tester, _list('a', const _Probe('A2')));
    await tester.pump();
    expect(find.text('A2'), findsOneWidget);
    expect(find.byType(Opacity), findsWidgets);
    expect(_opacityOf(tester, 'A2'), 1);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('reduce motion: swaps at once', (tester) async {
    await _pump(tester, _list('a', const _Probe('A')), reduce: true);
    await tester.pumpAndSettle();
    await _pump(tester, _list('b', const _Probe('B')), reduce: true);
    await tester.pump();
    expect(find.text('A'), findsNothing);
    expect(find.text('B'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('the leaving content keeps its state; taps reach only the new content', (tester) async {
    var tapsA = 0;
    var tapsB = 0;
    Widget page(String key) => _list(
      key,
      key == 'a'
          ? GestureDetector(onTap: () => tapsA++, child: const _Probe('A', height: 80))
          : GestureDetector(onTap: () => tapsB++, child: const _Probe('B', height: 80)),
    );
    await _pump(tester, page('a'));
    await tester.pumpAndSettle();
    expect(_Probe.created, ['A']);
    await _pump(tester, page('b'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(_Probe.created, ['A', 'B'], reason: 'A was not rebuilt from scratch when it started leaving');
    await tester.tapAt(tester.getCenter(find.text('B')));
    await tester.pumpAndSettle();
    expect(tapsB, 1);
    expect(tapsA, 0);
  });

  testWidgets('layout is the same as without the switcher (full width, left-aligned)', (tester) async {
    await _pump(
      tester,
      const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilterSwitcher(filterKey: 1, child: Text('left')),
          Text('plain'),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('left')).dx, tester.getTopLeft(find.text('plain')).dx);
    expect(tester.getSize(find.byType(FilterSwitcher)).width, 375);
  });

  testWidgets('sliver variant: a new key fades the list in; reduce motion — at once', (tester) async {
    for (final reduce in [false, true]) {
      Widget page(String key) => CustomScrollView(
        slivers: [
          SliverFilterSwitcher(
            filterKey: key,
            sliver: SliverList.builder(itemCount: 3, itemBuilder: (_, i) => Text('$key$i')),
          ),
        ],
      );
      await _pump(tester, page('a'), reduce: reduce);
      await tester.pumpAndSettle();
      await _pump(tester, page('b'), reduce: reduce);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.text('a0'), findsNothing);
      final fade = tester.widget<SliverFadeTransition>(find.byType(SliverFadeTransition));
      if (reduce) {
        expect(fade.opacity.value, 1);
      } else {
        expect(fade.opacity.value, inExclusiveRange(0, 1));
      }
      await tester.pumpAndSettle();
      expect(fade.opacity.value, 1);
      expect(find.text('b0'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
