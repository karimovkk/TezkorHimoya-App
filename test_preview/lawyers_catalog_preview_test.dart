// Xizmatlar tabi — kategoriya katalogi (2026-11-21, MOBILE §10): kategoriya
// xizmatlari `services_url` dan, birinchi 100 mutaxassisga bog'liq emas.
// Hech kim taklif qilmagan xizmat — "Mutaxassisni Tezkor Himoya tanlaydi"
// ("0 ta mutaxassis" emas).
//
//   flutter test test_preview/lawyers_catalog_preview_test.dart → build/previews/lawyers_catalog_*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_screen.dart';

import 'fakes/base_fakes.dart';
import 'fakes/lawyers_fakes.dart';
import 'preview_harness.dart';

List<Override> _overrides() => [...basePreviewOverrides(), ...lawyersPreviewOverrides()];

Future<void> _capture(WidgetTester tester, String name) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump(const Duration(milliseconds: 300));
  }
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byWidgetPredicate((w) => w is RepaintBoundary && w.key is GlobalKey).first,
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/previews/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

Future<void> _openCategory(WidgetTester tester, String key) async {
  final card = find.byKey(ValueKey('category-$key'), skipOffstage: false);
  await tester.ensureVisible(card);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(card);
  await tester.pump(const Duration(milliseconds: 900));
}

void main() {
  setUpAll(loadPreviewFonts);

  for (final (name, lang, size, scale) in [
    ('lawyers_catalog_375', 'uz', const Size(375, 1500), 1.0),
    ('lawyers_catalog_375_ru', 'ru', const Size(375, 1500), 1.0),
    ('lawyers_catalog_320_cyrl', 'uz_Cyrl', const Size(320, 1500), 1.0),
    ('lawyers_catalog_393_en_x13', 'en', const Size(393, 1700), 1.3),
  ]) {
    testWidgets('category from the catalog: $name', (tester) async {
      await savePreview(
        tester,
        name,
        const LawyersScreen(),
        overrides: _overrides(),
        lang: lang,
        size: size,
        textScale: scale,
      );
      await _openCategory(tester, 'uy_joy_va_kochmas_mulk');
      await _capture(tester, name);
    });
  }

  testWidgets('category from the catalog: dark', (tester) async {
    await savePreview(
      tester,
      'lawyers_catalog_dark',
      const LawyersScreen(),
      overrides: _overrides(),
      dark: true,
      size: const Size(393, 1500),
    );
    await _openCategory(tester, 'mehnat_va_ish_haqi');
    await _capture(tester, 'lawyers_catalog_dark');
  });
}
