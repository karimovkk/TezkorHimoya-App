import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';
import 'package:tezkor_himoya_app/features/home/ui/home_labels.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/legal_areas_row.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;

/// Qator ilovaning haqiqiy shriftlari va temasi bilan, bosh sahifadagidek
/// ekran kengligida (chetdan chetga) chiziladi. Bosilganda qayerga
/// o'tilgani `opened` ga yoziladi.
Future<List<Uri>> _pump(WidgetTester tester, {double width = 393, String lang = 'uz', double scale = 1}) async {
  tester.view.physicalSize = Size(width * 3, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final opened = <Uri>[];
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: const Scaffold(
            body: SingleChildScrollView(padding: EdgeInsets.symmetric(vertical: 24), child: LegalAreasRow()),
          ),
        ),
      ),
      GoRoute(
        path: Routes.lawyers,
        builder: (_, state) {
          opened.add(state.uri);
          return const Scaffold(body: Text('lawyers'));
        },
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      theme: AppTheme.light(),
      locale: _locale(lang),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    ),
  );
  await tester.pumpAndSettle();
  return opened;
}

/// `uz_Cyrl` → `Locale.fromSubtags(uz, Cyrl)`.
Locale _locale(String lang) {
  final parts = lang.split('_');
  return Locale.fromSubtags(languageCode: parts.first, scriptCode: parts.length > 1 ? parts[1] : null);
}

/// Sarlavha qatorlarining eni (chapdan o'ngga), yuqoridan pastga.
List<double> _lineWidths(RenderParagraph p) {
  final text = p.text.toPlainText();
  final boxes = p.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: text.length));
  final lines = <int, (double, double)>{};
  for (final b in boxes) {
    final key = b.top.round();
    final (l, r) = lines[key] ?? (b.left, b.right);
    lines[key] = (l < b.left ? l : b.left, r > b.right ? r : b.right);
  }
  final keys = lines.keys.toList()..sort();
  return [for (final k in keys) lines[k]!.$2 - lines[k]!.$1];
}

Finder get _cards => find.descendant(of: find.byType(LegalAreasRow), matching: find.byType(AppCard));

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('every area has its own 5:4 illustration with a transparent background', (tester) async {
    for (final key in homeLegalAreas) {
      final path = LegalAreasRow.image(key);
      final image = (await tester.runAsync(() async {
        final bytes = await rootBundle.load(path);
        final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        codec.dispose();
        return frame.image;
      }))!;
      expect((image.width, image.height), (375, 300), reason: path);
      final rgba = (await tester.runAsync(() => image.toByteData()))!;
      // Burchaklar shaffof — rasm o'z foni bilan emas, panel ustida turadi.
      for (final (x, y) in [(0, 0), (374, 0), (0, 299), (374, 299)]) {
        expect(rgba.getUint8((y * 375 + x) * 4 + 3), 0, reason: '$path ($x, $y)');
      }
      image.dispose();
    }
  });

  testWidgets('cards show the areas in order, each with its own full-colour illustration', (tester) async {
    await _pump(tester);
    expect(_cards, findsNWidgets(homeLegalAreas.length));
    // Foydalanuvchi qarori (2026-11-16): avtoavariya — ikkinchi.
    expect(homeLegalAreas, [
      'labor',
      'traffic',
      'family',
      'property',
      'business',
      'inheritance',
      'criminal',
      'consumer',
    ]);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final images = [
      for (final e in find.descendant(of: find.byType(LegalAreasRow), matching: find.byType(Image)).evaluate())
        e.widget as Image,
    ];
    expect(
      [for (final i in images) (i.image as AssetImage).assetName],
      [for (final key in homeLegalAreas) 'assets/images/areas/$key.png'],
    );
    // Rangli illyustratsiya: tema rangiga bo'yalmaydi ("Xizmatlar" belgilaridan farqli).
    for (final i in images) {
      expect(i.color, isNull);
      expect(i.excludeFromSemantics, isTrue);
    }
    for (final key in homeLegalAreas) {
      expect(find.text(homeAreaTitle(l, key), skipOffstage: false), findsOneWidget);
      expect(find.text(homeAreaSub(l, key), skipOffstage: false), findsOneWidget);
    }
  });

  testWidgets('a card opens the services of its backend category (key, area as fallback); "See all" opens all', (
    tester,
  ) async {
    final opened = await _pump(tester);
    await tester.tap(find.text('Mehnat huquqi'));
    await tester.pumpAndSettle();
    expect(opened.single.path, Routes.lawyers);
    // Xizmatlar tabi: kategoriya kaliti (slug'dan, xeshsiz); topilmasa — yo'nalish so'zlari.
    expect(opened.single.queryParameters, {'category': 'mehnat_va_ish_haqi', 'area': 'labor'});

    opened.clear();
    GoRouter.of(tester.element(find.text('lawyers'))).go('/');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Barchasi'));
    await tester.pumpAndSettle();
    // Navigatsiya tekshiruvi (2026-11-18): "Barchasi" — Xizmatlar tabining kartalari, tab avval
    // boshqa kategoriyada qolgan bo'lsa ham (parametrsiz yo'l eski holatni ochib qo'yardi).
    expect(opened.single.queryParameters, {'view': 'areas'});

    // Oxirgi karta — qatorni surib.
    opened.clear();
    GoRouter.of(tester.element(find.text('lawyers'))).go('/');
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text("Iste'molchi huquqlari"),
      find.descendant(of: find.byType(LegalAreasRow), matching: find.byType(Scrollable)),
      const Offset(-200, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Iste'molchi huquqlari"));
    await tester.pumpAndSettle();
    expect(opened.single.queryParameters, {'category': 'xaridor_va_istemolchi_huquqlari', 'area': 'consumer'});
  });

  testWidgets('a card reads as one button: name and description', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    final node = tester.getSemantics(find.text('Mehnat huquqi'));
    expect(node, isSemantics(isButton: true, hasTapAction: true));
    expect(node.label, "Mehnat huquqi\nIshdan bo'shatish, maosh");
    // Har karta alohida: qo'shni kartaning matni bu tugmaga qo'shilmaydi.
    expect(tester.getSemantics(find.text('Oila huquqi')).id, isNot(node.id));
    handle.dispose();
  });

  for (final width in [320.0, 360.0, 375.0, 393.0, 402.0, 430.0]) {
    testWidgets('the next card peeks in at the screen edge ($width pt)', (tester) async {
      await _pump(tester, width: width);
      final cut = [
        for (final e in _cards.evaluate())
          if (tester.getRect(find.byWidget(e.widget)) case final r when r.left < width && r.right > width) r,
      ];
      expect(cut, hasLength(1), reason: 'a card must be cut by the right edge');
      expect(width - cut.single.left, greaterThanOrEqualTo(16), reason: 'peek is too thin to notice');
    });
  }

  for (final lang in ['uz', 'en']) {
    testWidgets('$lang: every name fits on one line on 390 pt+ screens', (tester) async {
      for (final width in [390.0, 393.0, 402.0, 430.0]) {
        await _pump(tester, width: width, lang: lang);
        final l = await AppLocalizations.delegate.load(Locale(lang));
        final names = {for (final key in homeLegalAreas) homeAreaTitle(l, key)};
        final titles = [
          for (final e in find.descendant(of: _cards, matching: find.byType(Text)).evaluate())
            if (names.contains((e.widget as Text).data)) e.renderObject! as RenderParagraph,
        ];
        expect(titles, hasLength(homeLegalAreas.length));
        for (final p in titles) {
          // Bir qator: balandligi matn bir qatorga yozilgandagidek.
          expect(
            p.size.height,
            closeTo(p.getMinIntrinsicHeight(double.infinity), 0.5),
            reason: '${p.text.toPlainText()} at $width pt',
          );
        }
      }
    });
  }

  for (final width in [320.0, 393.0, 430.0]) {
    for (final lang in ['uz', 'ru', 'en']) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets('text is never cut or split mid-word ($width pt, $lang, text ×$scale)', (tester) async {
          await _pump(tester, width: width, lang: lang, scale: scale);
          expect(_cards, findsNWidgets(homeLegalAreas.length));
          final paragraphs = [
            for (final e in find.descendant(of: _cards, matching: find.byType(Text)).evaluate())
              e.renderObject! as RenderParagraph,
          ];
          expect(paragraphs, hasLength(homeLegalAreas.length * 2));
          for (final p in paragraphs) {
            final text = p.text.toPlainText();
            expect(p.didExceedMaxLines, isFalse, reason: '"$text" is cut');
            expect(p.getMinIntrinsicHeight(p.size.width), lessThanOrEqualTo(p.size.height + 0.5), reason: text);
            // Eng uzun so'z sig'adi — so'z o'rtasidan bo'linmaydi.
            expect(p.getMinIntrinsicWidth(double.infinity), lessThanOrEqualTo(p.size.width + 0.5), reason: text);
          }
          // Hamma karta bir xil balandlikda, rasm kartadan chiqmaydi.
          final heights = {for (final e in _cards.evaluate()) (e.renderObject! as RenderBox).size.height.round()};
          expect(heights, hasLength(1));
          for (final e in find.descendant(of: _cards, matching: find.byType(Image)).evaluate()) {
            final card = tester.getRect(find.ancestor(of: find.byWidget(e.widget), matching: find.byType(AppCard)));
            expect(card.contains(tester.getRect(find.byWidget(e.widget)).topLeft), isTrue);
            expect(tester.getRect(find.byWidget(e.widget)).width, lessThanOrEqualTo(card.width - 12 - 16 + 0.5));
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  // Sarlavha (2026-11-18, foydalanuvchi matni): "Muammo va masalalaringiz sohasini
  // tanlang" — uzun, shuning uchun ikki teng qatorda ("Barchasi" yonida).
  for (final width in [320.0, 360.0, 393.0, 430.0]) {
    for (final lang in ['uz', 'uz_Cyrl', 'uz_Latn', 'ru', 'en']) {
      testWidgets('title: at most two balanced lines ($width pt, $lang)', (tester) async {
        await _pump(tester, width: width, lang: lang);
        final l = await AppLocalizations.delegate.load(_locale(lang));
        final title = find.descendant(of: find.byType(SectionHeader), matching: find.text(l.homeAreasTitle));
        expect(title, findsOneWidget);
        final p = tester.renderObject<RenderParagraph>(title);
        final lines = _lineWidths(p);
        expect(lines.length, inInclusiveRange(1, 2), reason: '${p.text.toPlainText()}: ${lines.length} lines');
        if (lines.length == 2) {
          // Oxirgi qatorda bitta so'z qolib ketmaydi: qatorlar eni yaqin.
          final short = lines.reduce((a, b) => a < b ? a : b);
          final long = lines.reduce((a, b) => a > b ? a : b);
          expect(short / long, greaterThan(0.5), reason: '$lines');
        }
        // Shrift sezilarli kichraymaydi.
        final base = Theme.of(tester.element(title)).textTheme.titleMedium!.fontSize!;
        expect(tester.widget<Text>(title).style!.fontSize! / base, greaterThanOrEqualTo(BalancedTitle.minScale - 1e-9));
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final width in [320.0, 393.0]) {
    for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
      for (final scale in [1.3, 2.0]) {
        testWidgets('title: big text wraps whole words ($width pt, $lang, text ×$scale)', (tester) async {
          await _pump(tester, width: width, lang: lang, scale: scale);
          final l = await AppLocalizations.delegate.load(_locale(lang));
          final p = tester.renderObject<RenderParagraph>(
            find.descendant(of: find.byType(SectionHeader), matching: find.text(l.homeAreasTitle)),
          );
          expect(p.didExceedMaxLines, isFalse);
          // Eng uzun so'z sig'adi — so'z o'rtasidan bo'linmaydi.
          expect(p.getMinIntrinsicWidth(double.infinity), lessThanOrEqualTo(p.size.width + 0.5));
          // "Barchasi" ham ko'rinadi.
          expect(find.text(l.homeSeeAll), findsOneWidget);
          expect(tester.getRect(find.text(l.homeSeeAll)).right, lessThanOrEqualTo(width));
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
