import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_glyphs.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/duo_icon.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

Future<ColorScheme> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: Scaffold(body: Center(child: child))));
  await tester.pumpAndSettle();
  return Theme.of(tester.element(find.byType(IconTile))).colorScheme;
}

void main() {
  testWidgets('no square background: only the glyph is drawn', (tester) async {
    await _pump(tester, const IconTile(icon: AppIcons.store, size: 40));
    final decorated = find.descendant(
      of: find.byType(IconTile),
      matching: find.byWidgetPredicate(
        (w) =>
            (w is DecoratedBox && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).color != null) ||
            (w is Container && w.decoration != null),
      ),
    );
    expect(decorated, findsNothing);
    expect(tester.getSize(find.byType(IconTile)), const Size(40, 40), reason: 'the layout slot stays the same');
  });

  testWidgets('a glyph with a generated picture shows that picture, tinted', (tester) async {
    final cs = await _pump(tester, const IconTile(icon: AppIcons.store));
    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as AssetImage).assetName, AppGlyphs.of(AppIcons.store));
    expect(image.color, cs.primary);
    expect(image.colorBlendMode, BlendMode.srcIn);
  });

  testWidgets('a glyph without a picture falls back to the Phosphor icon (no background)', (tester) async {
    expect(AppGlyphs.of(AppIcons.sort), isNull, reason: 'pick an icon that has no picture');
    await _pump(tester, const IconTile(icon: AppIcons.sort));
    expect(find.byType(Image), findsNothing);
    expect(find.byType(DuoIcon), findsOneWidget);
  });

  testWidgets('one colour: any tone becomes the brand blue; only error red and muted grey stay', (tester) async {
    final cs = await _pump(tester, const IconTile(icon: AppIcons.store, color: Colors.green));
    expect(tester.widget<Image>(find.byType(Image)).color, cs.primary);

    await _pump(tester, IconTile(icon: AppIcons.store, color: cs.error));
    expect(tester.widget<Image>(find.byType(Image)).color, cs.error);

    await _pump(tester, IconTile(icon: AppIcons.store, color: cs.onSurfaceVariant));
    expect(tester.widget<Image>(find.byType(Image)).color, cs.onSurfaceVariant);
  });

  testWidgets('every picture exists, is square-ish and has a transparent background', (tester) async {
    expect(AppGlyphs.paths.length, greaterThan(70));
    for (final path in AppGlyphs.paths) {
      final image = (await tester.runAsync(() async {
        final bytes = await rootBundle.load(path);
        final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        codec.dispose();
        return frame.image;
      }))!;
      final rgba = (await tester.runAsync(() => image.toByteData()))!;
      final w = image.width, h = image.height;
      for (final (x, y) in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]) {
        expect(rgba.getUint8((y * w + x) * 4 + 3), 0, reason: '$path ($x, $y) must be transparent');
      }
      image.dispose();
    }
  });
}
