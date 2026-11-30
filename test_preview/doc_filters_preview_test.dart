// C2 (Saidbek aka, 2026-11-23): hujjat toifalari kapsulalari ikki qatorga
// tushmasin. OLDIN / KEYIN rasmlari va ikki variant iPhone 11 Pro o'lchamida
// (375 × 812 pt, xavfsiz hudud tepada 44, pastda 34), haqiqiy shriftlar bilan:
//
//   flutter test test_preview/doc_filters_preview_test.dart --dart-define=C2_TAG=before
//   → build/previews/doc_filters/C2_<catalog|my_documents>_<tag>*.png
//
// Holat skrinshotlardagidek: katalogda "Iqtisodiy" tanlangan (27239, 27159),
// "Yuridik hujjatlarim"da "Advokat bilan" tanlangan va ro'yxat bo'sh (27240,
// 27160). Qo'shimcha: ×1,3, ×2, ruscha, 320 va 430 pt, qorong'i tema.
//
// Variantlar (faqat `after` bilan; o'zbekcha va ruscha, yorug' tema):
// A — bitta qator, sig'masa suriladi (amalda, tavsiya); B — ixcham filtr
// tugmasi va uning oynasi. Yonma-yon taxta "Hozir" ustuni bilan (oldingi
// `before` rasmlaridan): build/previews/doc_filters/C2_variants_<sahifa>.png,
// C2_<sahifa>_before_after.png.
//
// Tarmoq yo'q: ma'lumot `fakes/doc_filters_fakes.dart` dan.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/documents/ui/document_requests_screen.dart';
import 'package:tezkor_himoya_app/features/documents/ui/documents_catalog_screen.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_filter_bar.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_filter_button.dart';

import 'fakes/base_fakes.dart';
import 'fakes/doc_filters_fakes.dart';
import 'preview_harness.dart';

/// Rasm nomidagi belgi: `before` yoki `after`.
const _tag = String.fromEnvironment('C2_TAG', defaultValue: 'after');

/// Rasmlar papkasi (`build/previews/` ichida).
const _dir = 'doc_filters';

/// Telefon: o'lcham va xavfsiz hudud (tepada / pastda).
typedef _Phone = ({Size size, double top, double bottom});

/// iPhone 11 Pro — asosiy o'lcham.
const _Phone _iphone11Pro = (size: Size(375, 812), top: 44, bottom: 34);

/// iPhone SE (1-avlod) — eng tor ekran.
const _Phone _se = (size: Size(320, 568), top: 20, bottom: 0);

/// iPhone 16 Pro Max — eng keng ekran.
const _Phone _proMax = (size: Size(430, 932), top: 59, bottom: 34);

/// Bitta rasm: qo'shimcha nomi, til, matn kattaligi, telefon, tema.
typedef _Shot = ({String suffix, String lang, double scale, _Phone phone, bool dark});

const _shots = <_Shot>[
  (suffix: '', lang: 'uz', scale: 1, phone: _iphone11Pro, dark: false),
  (suffix: '_x1.3', lang: 'uz', scale: 1.3, phone: _iphone11Pro, dark: false),
  (suffix: '_x2.0', lang: 'uz', scale: 2, phone: _iphone11Pro, dark: false),
  (suffix: '_ru', lang: 'ru', scale: 1, phone: _iphone11Pro, dark: false),
  (suffix: '_320', lang: 'uz', scale: 1, phone: _se, dark: false),
  (suffix: '_430', lang: 'uz', scale: 1, phone: _proMax, dark: false),
  (suffix: '_dark', lang: 'uz', scale: 1, phone: _iphone11Pro, dark: true),
];

/// Ikki sahifa: katalog ("Huquqiy hujjatlar") va "Yuridik hujjatlarim".
enum _Screen { catalog, myDocuments }

String _screenName(_Screen s) => switch (s) {
  _Screen.catalog => 'catalog',
  _Screen.myDocuments => 'my_documents',
};

/// Telefon xavfsiz hududi (notch / uy chizig'i).
void _insets(WidgetTester tester, _Phone phone) {
  final insets = FakeViewPadding(top: phone.top * 3, bottom: phone.bottom * 3);
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
}

/// Soxta ma'lumot (katalogda — "Iqtisodiy" tanlangan) va filtr ko'rinishi.
/// `before` da filtr ko'rinishi almashtirilmaydi (o'sha paytdagi kod).
List<Override> _overrides(_Screen screen, DocFilterStyle? style, {bool preset = true}) => [
  ...basePreviewOverrides(),
  ...docFiltersOverrides(
    DocFiltersFakeRepository(),
    category: preset && screen == _Screen.catalog ? 'legal-doc-economic' : null,
  ),
  if (style != null) docFilterStyleProvider.overrideWithValue(style),
];

/// Sahifa boshqa sahifa ustida ochiladi ("orqaga" ko'rinadi), ilovadagidek;
/// [preset] — skrinshotdagi holat (katalogda "Iqtisodiy", "Yuridik
/// hujjatlarim"da "Advokat bilan"), aks holda "Hammasi". Joriy kadr qaytadi.
Future<ui.Image> _page(
  WidgetTester tester,
  String name,
  _Screen screen, {
  String lang = 'uz',
  double textScale = 1,
  _Phone phone = _iphone11Pro,
  bool dark = false,
  DocFilterStyle? style,
  bool preset = true,
}) async {
  _insets(tester, phone);
  final page = switch (screen) {
    _Screen.catalog => const DocumentsCatalogScreen(),
    _Screen.myDocuments => const DocumentRequestsScreen(),
  };
  final router = GoRouter(
    initialLocation: '/page',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(),
        routes: [
          GoRoute(
            path: 'page',
            builder: (context, _) =>
                MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: page),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await savePreview(
    tester,
    '$_dir/$name',
    const SizedBox(),
    router: router,
    overrides: _overrides(screen, style, preset: preset),
    lang: lang,
    dark: dark,
    size: phone.size,
    textScale: textScale,
  );
  expect(tester.takeException(), isNull);
  if (preset && screen == _Screen.myDocuments) {
    final lawyer = lookupAppLocalizations(previewLocale(lang)).documentsTabLawyer;
    if (style == DocFilterStyle.button) {
      // B: tugma → oyna → "Advokat bilan".
      await tester.tap(find.byType(DocFilterButton<String>));
      await _frames(tester);
      await tester.tap(find.text(lawyer).last);
    } else {
      await tester.ensureVisible(find.text(lawyer));
      await tester.pump();
      await tester.tap(find.text(lawyer));
    }
  }
  return _capture(tester, name);
}

/// Bir necha kadr (oyna ochilishi va h.k.).
Future<void> _frames(WidgetTester tester, {int frames = 4}) async {
  for (var i = 0; i < frames; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Joriy kadrni PNG qiladi (`build/previews/doc_filters/<name>.png`) va qaytaradi.
Future<ui.Image> _capture(WidgetTester tester, String name) async {
  await _frames(tester);
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byWidgetPredicate((w) => w is RepaintBoundary && w.key is GlobalKey).first,
  );
  final image = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    await _write(image, name);
    return image;
  });
  return image!;
}

Future<void> _write(ui.Image image, String name) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File('build/previews/$_dir/$name.png');
  await file.parent.create(recursive: true);
  await file.writeAsBytes(data!.buffer.asUint8List());
}

/// Oldingi `before` rasmi (yo'q bo'lsa — null).
Future<ui.Image?> _load(WidgetTester tester, String name) async {
  final file = File('build/previews/$_dir/$name.png');
  if (!file.existsSync()) return null;
  return tester.runAsync(() async {
    final codec = await ui.instantiateImageCodec(await file.readAsBytes());
    return (await codec.getNextFrame()).image;
  });
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Taxtadagi bitta ustun: izoh va telefon kadri.
typedef _Column = ({String caption, ui.Image? image});

/// Yonma-yon taxta: sarlavha, har til uchun bir qator telefonlar (haqiqiy
/// shriftlar bilan chiziladi), `build/previews/doc_filters/<name>.png`.
Future<void> _board(
  WidgetTester tester,
  String name, {
  required String title,
  required List<(String, List<_Column>)> rows,
}) async {
  const phone = Size(375, 812);
  const gap = 28.0;
  final columns = rows.first.$2.length;
  final size = Size(
    gap * 2 + phone.width * columns + gap * (columns - 1),
    // Sarlavha o'ralsa ham sig'adi: taxta mazmuniga qarab kesiladi.
    gap * 2 + 140 + rows.length * (30 + 8 + 44 + 8 + phone.height + gap),
  );
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  tester.view.resetPadding();
  tester.view.resetViewPadding();
  addTearDown(tester.view.reset);
  final key = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          final cs = theme.colorScheme;
          return Align(
            alignment: Alignment.topLeft,
            child: RepaintBoundary(
              key: key,
              child: ColoredBox(
                color: cs.surfaceContainerHigh,
                child: Padding(
                  padding: const EdgeInsets.all(gap),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: size.width - gap * 2,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Text(
                            title,
                            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      for (final (label, cells) in rows) ...[
                        SizedBox(
                          height: 30,
                          child: Text(label, style: theme.textTheme.titleMedium?.copyWith(color: cs.onSurfaceVariant)),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final (i, cell) in cells.indexed) ...[
                              if (i > 0) const SizedBox(width: gap),
                              SizedBox(
                                width: phone.width,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      height: 44,
                                      child: Text(
                                        cell.caption,
                                        style: theme.textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: i == 1 ? cs.primary : cs.onSurface,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(28),
                                      child: SizedBox.fromSize(
                                        size: phone,
                                        child: cell.image == null
                                            ? ColoredBox(color: cs.surface)
                                            : RawImage(
                                                image: cell.image,
                                                fit: BoxFit.fill,
                                                filterQuality: FilterQuality.high,
                                              ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: gap),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
  await tester.pump();
  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async => _write(await boundary.toImage(pixelRatio: 2), name));
}

void main() {
  setUpAll(loadPreviewFonts);

  for (final screen in _Screen.values) {
    final name = _screenName(screen);

    testWidgets('C2 $name: $_tag — 375 uz ×1 / ×1,3 / ×2, ru, 320, 430, dark', (tester) async {
      for (final s in _shots) {
        await _page(
          tester,
          'C2_${name}_$_tag${s.suffix}',
          screen,
          lang: s.lang,
          textScale: s.scale,
          phone: s.phone,
          dark: s.dark,
        );
        await _close(tester);
      }
      // Boshlang'ich holat: "Hammasi" tanlangan, qator boshida.
      await _page(tester, 'C2_${name}_${_tag}_default', screen, preset: false);
      await _close(tester);
    });

    testWidgets('C2 $name: variants A (row) and B (filter button) side by side with the current state', (tester) async {
      if (_tag != 'after') return;
      final rows = <(String, List<_Column>)>[];
      final afterRows = <(String, List<_Column>)>[];
      for (final (lang, label) in [('uz', "O'zbekcha"), ('ru', 'Русский')]) {
        final suffix = lang == 'uz' ? '' : '_$lang';
        final before = await _load(tester, 'C2_${name}_before$suffix');
        final a = await _page(tester, 'C2_variant_a_$name$suffix', screen, lang: lang, style: DocFilterStyle.row);
        await _close(tester);
        final b = await _page(tester, 'C2_variant_b_$name$suffix', screen, lang: lang, style: DocFilterStyle.button);
        // B: tugma bosilganda — tanlash oynasi.
        await tester.tap(find.byType(DocFilterButton<String>));
        final sheet = await _capture(tester, 'C2_variant_b_${name}_sheet$suffix');
        await _close(tester);
        rows.add((
          label,
          [
            (caption: 'Hozir: ikki qator', image: before),
            (caption: 'A: bitta qator, suriladi (tavsiya)', image: a),
            (caption: 'B: filtr tugmasi', image: b),
            (caption: 'B: tugma bosilganda', image: sheet),
          ],
        ));
        afterRows.add((label, [(caption: 'Oldin', image: before), (caption: 'Keyin (A)', image: a)]));
      }
      final title = screen == _Screen.catalog
          ? 'C2 · Huquqiy hujjatlar: yo‘nalish filtri (iPhone 11 Pro, 375 × 812)'
          : 'C2 · Yuridik hujjatlarim: tayyorlash usuli filtri (iPhone 11 Pro, 375 × 812)';
      await _board(tester, 'C2_variants_$name', title: title, rows: rows);
      await _close(tester);
      await _board(tester, 'C2_${name}_before_after', title: title, rows: afterRows);
      await _close(tester);
    });
  }
}
