import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts;

// 4 qadamli kuzatuv: ixtiyoriy belgilar (2026-11-20, Tezkor advokat —
// 2-qadam "Advokat", hamyon emas). Berilmasa — holat belgilari: bosh sahifa
// va Buyurtmalar o'zgarmaydi (joylashuv ham, rasm ham).

const _labels = ["So'rov", 'Advokat', 'Jarayonda', 'Natija'];
const _urgent = [
  'assets/images/statuses/request.png',
  'assets/images/glyphs/lawyer.png',
  'assets/images/glyphs/smartphone.png',
  'assets/images/statuses/done.png',
];

Future<void> _pump(WidgetTester tester, Widget child, {double width = 393, bool dark = false}) async {
  tester.view.physicalSize = Size(width * 3, 900 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      home: Scaffold(
        body: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder get _track => find.byType(CaseStepTrack);

List<String> _assets(WidgetTester tester, [Finder? within]) => [
  for (final e in find.descendant(of: within ?? _track, matching: find.byType(Image)).evaluate())
    ((e.widget as Image).image as AssetImage).assetName,
];

List<Rect> _iconRects(WidgetTester tester) {
  final images = find.descendant(of: _track, matching: find.byType(Image));
  return [for (var i = 0; i < CaseStepTrack.steps; i++) tester.getRect(images.at(i))];
}

Color? _fill(WidgetTester tester, Finder image) {
  final box = tester.widget<Container>(find.ancestor(of: image, matching: find.byType(Container)).first);
  return (box.decoration! as BoxDecoration).color;
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('no images given: the status icons, as on Home and in Orders', (tester) async {
    await _pump(tester, const CaseStepTrack(step: 2, labels: _labels, semanticsLabel: '2/4'));
    expect(_assets(tester), [for (final k in CaseStepTrack.keys) CaseStepTrack.image(k)]);
  });

  testWidgets('own images: drawn in order, tinted like the status icons', (tester) async {
    await _pump(tester, const CaseStepTrack(step: 3, labels: _labels, semanticsLabel: '3/4', images: _urgent));
    expect(_assets(tester), _urgent);
    final cs = Theme.of(tester.element(_track)).colorScheme;
    final images = find.descendant(of: _track, matching: find.byType(Image));
    for (var i = 0; i < 4; i++) {
      final image = tester.widget<Image>(images.at(i));
      expect(image.colorBlendMode, BlendMode.srcIn, reason: 'icon ${i + 1}');
      final fill = _fill(tester, images.at(i));
      if (i < 2) expect(fill, cs.onSurface, reason: 'passed circle ${i + 1}');
      if (i == 2) {
        expect(fill, cs.primary, reason: 'the current circle');
        expect(image.color, cs.onPrimary);
      }
      if (i == 3) expect(fill == cs.onSurface || fill == cs.primary, isFalse, reason: 'later circle');
    }
  });

  testWidgets('the same layout with or without own images (labels and circles in the same place)', (tester) async {
    for (final width in [320.0, 393.0]) {
      await _pump(
        tester,
        const CaseStepTrack(step: 2, labels: _labels, semanticsLabel: '2/4'),
        width: width,
      );
      final plain = [for (final t in _labels) tester.getRect(find.text(t))];
      final circles = _iconRects(tester);
      await _pump(
        tester,
        const CaseStepTrack(step: 2, labels: _labels, semanticsLabel: '2/4', images: _urgent),
        width: width,
      );
      expect([for (final t in _labels) tester.getRect(find.text(t))], plain, reason: '$width pt: labels');
      expect(_iconRects(tester), circles, reason: '$width pt: icons');
    }
  });

  testWidgets('all passed and the ring work with own images too (dark theme)', (tester) async {
    await _pump(
      tester,
      const CaseStepTrack(step: 4, labels: _labels, semanticsLabel: '4/4', images: _urgent, ring: 0.5),
      dark: true,
    );
    expect(tester.takeException(), isNull);
    final ring = find.descendant(
      of: _track,
      matching: find.byWidgetPredicate((w) => w is CustomPaint && w.painter is CaseRingPainter),
    );
    expect(ring, findsOneWidget);
    expect((tester.widget<CustomPaint>(ring).painter! as CaseRingPainter).fraction, 0.5);

    await _pump(
      tester,
      const CaseStepTrack(step: 4, labels: _labels, semanticsLabel: '4/4', images: _urgent, allPassed: true),
    );
    final cs = Theme.of(tester.element(_track)).colorScheme;
    final images = find.descendant(of: _track, matching: find.byType(Image));
    for (var i = 0; i < 4; i++) {
      expect(_fill(tester, images.at(i)), cs.onSurface, reason: 'circle ${i + 1} passed');
    }
  });

  testWidgets('CaseStepNode: own image; closed is still the grey ×', (tester) async {
    await _pump(
      tester,
      const Row(
        children: [
          CaseStepNode(index: 1, state: CaseNodeState.current, image: 'assets/images/glyphs/lawyer.png'),
          CaseStepNode(index: 1, state: CaseNodeState.passed),
          CaseStepNode(index: 3, state: CaseNodeState.passed, closed: true, image: 'assets/images/glyphs/lawyer.png'),
        ],
      ),
    );
    final nodes = find.byType(CaseStepNode);
    expect(_assets(tester, nodes.at(0)), ['assets/images/glyphs/lawyer.png']);
    expect(_assets(tester, nodes.at(1)), [CaseStepTrack.image('accept')]);
    expect(_assets(tester, nodes.at(2)), isEmpty);
    expect(find.descendant(of: nodes.at(2), matching: find.byIcon(AppIcons.close)), findsOneWidget);
  });

  testWidgets('a wrong number of images is a programming error', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CaseStepTrack(step: 1, labels: _labels, semanticsLabel: '1/4', images: _urgent.sublist(0, 3)),
        ),
      ),
    );
    expect(tester.takeException(), isA<AssertionError>());
  });
}
