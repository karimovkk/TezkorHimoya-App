import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/features/home/ui/page_cover.dart';

/// Sahifadagi vidjet: [PageCover] ni ushlab turadi, har o'zgarishni yozadi.
class _Probe extends StatefulWidget {
  const _Probe();

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  late final PageCover cover = PageCover(onChange: () => changes.add(cover.covered));
  final changes = <bool>[];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    cover.attach(context);
  }

  @override
  void dispose() {
    cover.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

/// [nested] — sahifa ichma-ich navigatorda (ilovadagi qobiq tabi kabi).
Future<_ProbeState> _pump(WidgetTester tester, {bool nested = true}) async {
  Widget page(BuildContext _) => const Scaffold(body: _Probe());
  await tester.pumpWidget(
    MaterialApp(
      home: nested ? Navigator(onGenerateRoute: (_) => MaterialPageRoute<void>(builder: page)) : Builder(builder: page),
    ),
  );
  return tester.state<_ProbeState>(find.byType(_Probe));
}

Future<void> _dialog(WidgetTester tester, {bool root = true, bool focus = true}) async {
  unawaited(
    showDialog<void>(
      context: tester.element(find.byType(_Probe)),
      useRootNavigator: root,
      requestFocus: focus,
      builder: (_) => const AlertDialog(content: Text('busy')),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _close(WidgetTester tester) async {
  Navigator.of(tester.element(find.text('busy'))).pop();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('a dialog on the root navigator over a nested one: covered at once (focus moves), uncovered on close', (
    tester,
  ) async {
    final probe = await _pump(tester);
    expect(probe.cover.covered, isFalse);
    await _dialog(tester);
    expect(probe.cover.covered, isTrue);
    expect(probe.changes, [true]);
    await _close(tester);
    expect(probe.cover.covered, isFalse);
    expect(probe.changes, [true, false]);
  });

  testWidgets("a dialog in the page's own navigator is seen too", (tester) async {
    final probe = await _pump(tester);
    await _dialog(tester, root: false);
    expect(probe.cover.covered, isTrue);
    await _close(tester);
    expect(probe.cover.covered, isFalse);
  });

  testWidgets('a dialog that takes no focus: seen at the next check; its closing is caught by the poll', (
    tester,
  ) async {
    final probe = await _pump(tester);
    await _dialog(tester, focus: false);
    probe.cover.check(); // egasi harakat paytida o'zi tekshiradi (har kadr / taymer)
    expect(probe.cover.covered, isTrue);
    await _close(tester);
    await tester.pump(PageCover.poll);
    expect(probe.cover.covered, isFalse, reason: 'found by the fallback check while covered');
    expect(probe.changes, [true, false]);
  });

  testWidgets('a full page pushed on top covers it as well', (tester) async {
    final probe = await _pump(tester, nested: false);
    unawaited(
      Navigator.of(tester.element(find.byType(_Probe)))
          .push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('page')))),
    );
    await tester.pumpAndSettle();
    expect(probe.cover.covered, isTrue);
    Navigator.of(tester.element(find.text('page'))).pop();
    await tester.pumpAndSettle();
    expect(probe.cover.covered, isFalse);
  });

  testWidgets('outside any route it is never covered; dispose leaves no timer behind', (tester) async {
    await tester.pumpWidget(const Directionality(textDirection: TextDirection.ltr, child: _Probe()));
    final probe = tester.state<_ProbeState>(find.byType(_Probe));
    probe.cover.check();
    expect(probe.cover.covered, isFalse);

    final covered = await _pump(tester);
    await _dialog(tester);
    expect(covered.cover.covered, isTrue);
    // Ustida oyna turganda (zaxira taymer yuribdi) sahifa olib tashlanadi.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(PageCover.poll * 2);
  });
}
