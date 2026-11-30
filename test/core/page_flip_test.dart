import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/widgets/page_flip.dart';

// Daftar varag'idek almashish (PageFlip, 2026-11-24): oldinga — joriy varaq
// ilmoq tomon ko'tarilib ketadi, orqaga — oldingisi tepadan tushadi; tez-tez
// bosilganda varaqlar ketma-ket uchadi, yo'nalish o'zgarsa uchayotgan varaq
// qaytadi; "Harakatni kamaytirish"da — so'nish; tinch turganda kadr yo'q.

/// Varaq: raqami va bosiladigan tugma.
class _Page extends StatelessWidget {
  const _Page(this.n, {this.onTap});

  final int n;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 300,
    child: ColoredBox(
      color: Colors.blueGrey,
      child: Center(
        child: TextButton(onPressed: onTap, child: Text('page $n')),
      ),
    ),
  );
}

class _Host extends StatefulWidget {
  const _Host({this.onTap, this.maxInFlight = 3});

  final VoidCallback? onTap;
  final int maxInFlight;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  var page = 1;

  void go(int to) => setState(() => page = to);

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox(
      width: 320,
      child: PageFlip<int>(
        page: page,
        maxInFlight: widget.maxInFlight,
        borderRadius: BorderRadius.circular(20),
        child: _Page(page, onTap: widget.onTap),
      ),
    ),
  );
}

Future<_HostState> _pump(WidgetTester tester, {bool reduce = false, VoidCallback? onTap, int maxInFlight = 3}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
          child: Scaffold(
            body: _Host(onTap: onTap, maxInFlight: maxInFlight),
          ),
        ),
      ),
    ),
  );
  return tester.state<_HostState>(find.byType(_Host));
}

List<PageFlipLayer> _layers(WidgetTester tester) =>
    tester.widgetList<PageFlipLayer>(find.byType(PageFlipLayer)).toList();

/// Qatlamdagi varaq raqami.
int _pageOf(WidgetTester tester, PageFlipLayer layer) =>
    tester.widget<_Page>(find.descendant(of: find.byWidget(layer), matching: find.byType(_Page))).n;

void main() {
  test('geometry: flat at 0; the bottom edge rises to the hinge and widens with perspective', () {
    const size = Size(320, 400);
    expect(PageFlipLayer.bottomEdgeFor(size, 0), moreOrLessEquals(400));
    var last = 400.0;
    for (var f = 0.1; f <= 1.0001; f += 0.1) {
      final y = PageFlipLayer.bottomEdgeFor(size, f);
      expect(y, lessThan(last), reason: 'fold $f: the edge keeps rising');
      last = y;
    }
    // Ko'z ilmoqdan sal pastda: oxirida uchi halqalar ustiga ozgina chiqadi, lekin uzoqqa emas.
    expect(PageFlipLayer.bottomEdgeFor(size, 1), inInclusiveRange(-20, 0));
    final wide = PageFlipLayer.bottomWidthFor(size, 1);
    expect(wide, greaterThan(320));
    expect(wide, lessThan(320 * 1.1), reason: 'stays on a phone with 16 pt margins');
    // Tekis varaq — o'zgarishsiz.
    final flat = PageFlipLayer.transformFor(size, 0);
    expect(MatrixUtils.transformPoint(flat, const Offset(37, 251)), const Offset(37, 251));
    // Tepa chet (ilmoq) — joyida.
    final mid = PageFlipLayer.transformFor(size, 0.5);
    expect(MatrixUtils.transformPoint(mid, const Offset(160, 0)).dy, moreOrLessEquals(0, epsilon: 0.001));
  });

  testWidgets('forward: the current page lifts away, the next one is beneath; idle afterwards', (tester) async {
    final host = await _pump(tester);
    expect(_layers(tester), hasLength(1));
    final flatY = tester.getCenter(find.text('page 1')).dy;

    host.go(2);
    await tester.pump();
    var layers = _layers(tester);
    expect(layers, hasLength(2));
    expect(_pageOf(tester, layers.first), 2, reason: 'the next page lies beneath');
    expect(_pageOf(tester, layers.last), 1, reason: 'the old page turns on top');
    expect(layers.first.fold.value, 0);

    await tester.pump(const Duration(milliseconds: 200));
    layers = _layers(tester);
    final early = layers.last.fold.value;
    expect(early, inExclusiveRange(0.05, 0.9));
    expect(tester.getCenter(find.text('page 1')).dy, lessThan(flatY), reason: 'the lifting page moves up');
    await tester.pump(const Duration(milliseconds: 150));
    expect(_layers(tester).last.fold.value, greaterThan(early), reason: 'keeps lifting');

    await tester.pump(const Duration(milliseconds: 300));
    layers = _layers(tester);
    expect(layers, hasLength(1));
    expect(_pageOf(tester, layers.single), 2);
    expect(find.text('page 1'), findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'no frames when idle');
  });

  testWidgets('backward: the previous page drops from the hinge onto the current one', (tester) async {
    final host = await _pump(tester);
    host.go(2);
    await tester.pumpAndSettle();

    host.go(1);
    await tester.pump();
    var layers = _layers(tester);
    expect(layers, hasLength(2));
    expect(_pageOf(tester, layers.first), 2, reason: 'the current page stays beneath');
    expect(_pageOf(tester, layers.last), 1, reason: 'the previous page comes on top');
    expect(layers.last.fold.value, 1, reason: 'starts edge-on at the hinge');

    await tester.pump(const Duration(milliseconds: 120));
    final high = _layers(tester).last.fold.value;
    await tester.pump(const Duration(milliseconds: 260));
    final low = _layers(tester).last.fold.value;
    expect(low, lessThan(high), reason: 'comes down');

    await tester.pumpAndSettle();
    layers = _layers(tester);
    expect(layers, hasLength(1));
    expect(_pageOf(tester, layers.single), 1);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('rapid taps: pages fly one after another, never more than maxInFlight; ends on the last one', (
    tester,
  ) async {
    final host = await _pump(tester);
    for (var p = 2; p <= 6; p++) {
      host.go(p);
      await tester.pump(const Duration(milliseconds: 40));
      expect(_layers(tester).length, lessThanOrEqualTo(4), reason: '3 in flight + the page beneath');
    }
    // Ko'tarilayotganlar: eng eskisi eng tepada va eng baland.
    final folds = [for (final l in _layers(tester).skip(1)) l.fold.value];
    for (var i = 1; i < folds.length; i++) {
      expect(folds[i], greaterThanOrEqualTo(folds[i - 1]), reason: 'older pages are higher up');
    }
    await tester.pumpAndSettle();
    final layers = _layers(tester);
    expect(layers, hasLength(1));
    expect(_pageOf(tester, layers.single), 6);
    expect(tester.takeException(), isNull);
  });

  testWidgets('direction change mid-flip: the turning page comes back — no jump, no extra page', (tester) async {
    final host = await _pump(tester);
    host.go(2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    final lifted = _layers(tester).last.fold.value;
    expect(lifted, greaterThan(0));

    host.go(1);
    await tester.pump();
    var layers = _layers(tester);
    expect(layers, hasLength(2), reason: 'the same page returns, nothing new is added');
    expect(_pageOf(tester, layers.last), 1);
    expect(layers.last.fold.value, moreOrLessEquals(lifted, epsilon: 0.05), reason: 'continues from where it was');
    await tester.pump(const Duration(milliseconds: 100));
    expect(_layers(tester).last.fold.value, lessThan(lifted), reason: 'falls back');
    await tester.pumpAndSettle();
    layers = _layers(tester);
    expect(layers, hasLength(1));
    expect(_pageOf(tester, layers.single), 1);

    // Teskarisi: tushayotgan varaq qaytib ketadi.
    host.go(0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    host.go(1);
    await tester.pump();
    expect(_layers(tester), hasLength(2));
    await tester.pumpAndSettle();
    layers = _layers(tester);
    expect(layers, hasLength(1));
    expect(_pageOf(tester, layers.single), 1);
  });

  testWidgets('reduce motion: a quick fade, no rotation', (tester) async {
    final host = await _pump(tester, reduce: true);
    host.go(2);
    await tester.pump();
    var layers = _layers(tester);
    expect(layers, hasLength(2));
    expect(layers.every((l) => l.fold.value == 0), isTrue, reason: 'nothing rotates');
    expect(layers.last.fade?.value, 1);
    await tester.pump(const Duration(milliseconds: 90));
    expect(_layers(tester).last.fade!.value, inExclusiveRange(0, 1));
    await tester.pump(const Duration(milliseconds: 120));
    layers = _layers(tester);
    expect(layers, hasLength(1));
    expect(_pageOf(tester, layers.single), 2);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('input: the page does not take taps while turning; afterwards it does', (tester) async {
    var taps = 0;
    final host = await _pump(tester, onTap: () => taps++);
    host.go(2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('page 2'), warnIfMissed: false);
    await tester.pump();
    expect(taps, 0, reason: 'blocked while the page turns');
    await tester.pumpAndSettle();
    await tester.tap(find.text('page 2'));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('semantics: only the incoming page is exposed', (tester) async {
    final host = await _pump(tester);
    host.go(2);
    await tester.pump();
    final excluded = {
      for (final l in _layers(tester))
        _pageOf(tester, l): tester
            .widget<ExcludeSemantics>(
              find.descendant(of: find.byWidget(l), matching: find.byType(ExcludeSemantics)).first,
            )
            .excluding,
    };
    expect(excluded, {2: false, 1: true});
    await tester.pumpAndSettle();

    host.go(1);
    await tester.pump();
    final back = {
      for (final l in _layers(tester))
        _pageOf(tester, l): tester
            .widget<ExcludeSemantics>(
              find.descendant(of: find.byWidget(l), matching: find.byType(ExcludeSemantics)).first,
            )
            .excluding,
    };
    expect(back, {2: true, 1: false}, reason: 'the dropping page is the new one');
    await tester.pumpAndSettle();
  });

  testWidgets('disposed mid-flip: no errors, no running tickers', (tester) async {
    final host = await _pump(tester);
    host.go(2);
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
