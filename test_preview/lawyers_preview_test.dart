// Mutaxassislar bo'limi ko'rinishi: flutter test test_preview/lawyers_preview_test.dart
// → build/previews/lawyers_*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/lawyers_repository.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyer_detail_screen.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_screen.dart';

import 'fakes/base_fakes.dart';
import 'fakes/lawyers_fakes.dart';
import 'preview_harness.dart';

/// Bo'lim ekranlari uchun: asosiy holat + soxta repozitoriy.
List<Override> _overrides({List<Override> lawyers = const []}) => [
  ...basePreviewOverrides(),
  ...(lawyers.isEmpty ? lawyersPreviewOverrides() : lawyers),
];

/// [savePreview] dan keyin (bosish/yozishdan so'ng) joriy holatni saqlaydi.
Future<void> _capture(WidgetTester tester, String name) async {
  // Bir nechta kadr: ketma-ket animatsiyalar (aylantirish → paydo bo'lish) tugasin.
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

const _detail = LawyerDetailScreen(lawyerId: lawyersPreviewLawyerId);

Finder _card(String key) => find.byKey(ValueKey(key), skipOffstage: false);

/// Kartani ko'rinadigan joyga surib bosadi (pastdagi kartalar ekrandan tashqarida).
Future<void> _tapCard(WidgetTester tester, String key) async {
  await tester.ensureVisible(_card(key));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(_card(key));
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('services tab: duty lawyer card, backend categories, all specialists', (tester) async {
    await savePreview(tester, 'lawyers_list', const LawyersScreen(), overrides: _overrides());
    await savePreview(
      tester,
      'lawyers_list_long',
      const LawyersScreen(),
      overrides: _overrides(),
      size: const Size(393, 1900),
    );
    await savePreview(tester, 'lawyers_list_dark', const LawyersScreen(), overrides: _overrides(), dark: true);
    await savePreview(
      tester,
      'lawyers_list_320',
      const LawyersScreen(),
      overrides: _overrides(),
      size: const Size(320, 1700),
    );
    await savePreview(
      tester,
      'lawyers_list_ru',
      const LawyersScreen(),
      overrides: _overrides(),
      lang: 'ru',
      size: const Size(393, 1900),
    );
    await savePreview(
      tester,
      'lawyers_list_en_320',
      const LawyersScreen(),
      overrides: _overrides(),
      lang: 'en',
      size: const Size(320, 1700),
    );
  });

  testWidgets('services tab loading', (tester) async {
    await savePreview(
      tester,
      'lawyers_list_loading',
      const LawyersScreen(),
      overrides: _overrides(
        lawyers: [lawyersRepositoryProvider.overrideWithValue(PreviewLawyersRepository(hangCategories: true))],
      ),
    );
  });

  testWidgets('category: its services, filtered, specialists of the category', (tester) async {
    await savePreview(tester, 'lawyers_category', const LawyersScreen(), overrides: _overrides());
    await _tapCard(tester, 'category-uy_joy_va_kochmas_mulk');
    await tester.pump(const Duration(milliseconds: 900));
    await _capture(tester, 'lawyers_category');

    // Filtrlar oynasi: yo'nalish tanlangan — oynada takrorlanmaydi.
    await tester.tap(find.byIcon(AppIcons.filters));
    await _capture(tester, 'lawyers_category_filters');
    await tester.tap(find.text('Advokat').last);
    await tester.tap(find.text('1 mln').last);
    await _capture(tester, 'lawyers_category_filters_selected');
    await tester.tap(find.textContaining("natijani ko'rsatish"));
    await _capture(tester, 'lawyers_category_filtered');

    // Shu yo'nalishdagi mutaxassislar.
    await tester.tap(find.text('Mutaxassislar').last);
    await _capture(tester, 'lawyers_category_specialists');
  });

  // Har holat alohida testda: bir test ichida `savePreview` qayta chaqirilsa,
  // ProviderScope saqlanib qoladi (oldingi tanlov ko'rinardi).
  testWidgets('category dark', (tester) async {
    await savePreview(tester, 'lawyers_category_dark', const LawyersScreen(), overrides: _overrides(), dark: true);
    await _tapCard(tester, 'category-oila_nikoh_va_ajrashish');
    await tester.pump(const Duration(milliseconds: 900));
    await _capture(tester, 'lawyers_category_dark');
  });

  testWidgets('category 320 pt (ru)', (tester) async {
    await savePreview(
      tester,
      'lawyers_category_ru_320',
      const LawyersScreen(),
      overrides: _overrides(),
      lang: 'ru',
      size: const Size(320, 700),
    );
    await _tapCard(tester, 'category-mehnat_va_ish_haqi');
    await tester.pump(const Duration(milliseconds: 900));
    await _capture(tester, 'lawyers_category_ru_320');
  });

  testWidgets('specialists: AI search, filters sheet, empty', (tester) async {
    await savePreview(tester, 'lawyers_specialists', const LawyersScreen(), overrides: _overrides());
    await _tapCard(tester, 'category-all');
    await tester.pump(const Duration(milliseconds: 600));
    await _capture(tester, 'lawyers_specialists');

    await tester.enterText(find.byType(TextField).first, 'ijara depoziti');
    await tester.pump(const Duration(milliseconds: 600));
    await _capture(tester, 'lawyers_list_ai');

    await tester.tap(find.byIcon(AppIcons.filters));
    await _capture(tester, 'lawyers_filters');
    await tester.tap(find.text('Advokat').last);
    // Hudud — tanlash oynasi orqali (14 ta hudud).
    await tester.tap(find.text('Hudud').last);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    await _capture(tester, 'lawyers_filters_regions');
    await tester.tap(find.text('Toshkent shahri').last);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.dragUntilVisible(find.text('4,5+'), find.byType(DraggableScrollableSheet), const Offset(0, -250));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('4,5+').last);
    await _capture(tester, 'lawyers_filters_selected');
    await tester.tap(find.textContaining("natijani ko'rsatish"));
    await _capture(tester, 'lawyers_list_filtered');

    await tester.enterText(find.byType(TextField).first, 'zzzz');
    await tester.pump(const Duration(milliseconds: 600));
    await _capture(tester, 'lawyers_list_empty');
  });

  testWidgets('specialists filters sheet (dark)', (tester) async {
    await savePreview(tester, 'lawyers_filters_dark', const LawyersScreen(), overrides: _overrides(), dark: true);
    await _tapCard(tester, 'category-all');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byIcon(AppIcons.filters));
    await _capture(tester, 'lawyers_filters_dark');
  });

  testWidgets('specialists filters sheet (en, 320 pt)', (tester) async {
    await savePreview(
      tester,
      'lawyers_filters_en_320',
      const LawyersScreen(),
      overrides: _overrides(),
      lang: 'en',
      size: const Size(320, 700),
    );
    await _tapCard(tester, 'category-all');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byIcon(AppIcons.filters));
    await _capture(tester, 'lawyers_filters_en_320');
  });

  testWidgets('detail loading', (tester) async {
    final hang = [lawyersRepositoryProvider.overrideWithValue(PreviewLawyersRepository(hangDetail: true))];
    await savePreview(tester, 'lawyers_detail_loading', _detail, overrides: _overrides(lawyers: hang));
  });

  testWidgets('lawyer detail', (tester) async {
    await savePreview(tester, 'lawyers_detail', _detail, overrides: _overrides());
    await savePreview(tester, 'lawyers_detail_full', _detail, overrides: _overrides(), size: const Size(393, 3000));
    await savePreview(tester, 'lawyers_detail_dark', _detail, overrides: _overrides(), dark: true);
  });

  testWidgets('lawyer detail: scrolled, rating details', (tester) async {
    await savePreview(tester, 'lawyers_detail', _detail, overrides: _overrides());
    await tester.scrollUntilVisible(find.text('Batafsil').last, 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Batafsil').last);
    await _capture(tester, 'lawyers_detail_rating');
  });
}
