import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/duo_icon.dart';
import 'package:tezkor_himoya_app/core/widgets/service_grid.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts;

Future<void> _pump(WidgetTester tester, List<ServiceItem> items, {double width = 393, int? maxLines}) async {
  tester.view.physicalSize = Size(width * 3, 1200 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: ServiceGrid(items: items, labelLines: maxLines == null ? 2 : 3, maxLabelLines: maxLines),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('a missing icon image falls back to the given icon (backend categories without a PNG yet)', (
    tester,
  ) async {
    await _pump(tester, [
      ServiceItem(
        label: 'Yangi kategoriya',
        image: 'assets/images/categories/yoq.png',
        icon: AppIcons.duoScales,
        onTap: () {},
      ),
    ]);
    expect(find.byIcon(AppIcons.duoScales), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an accent card shows its badge as a pill (no red ribbon) and white text', (tester) async {
    await _pump(tester, [
      ServiceItem(label: 'Tezkor navbatchi advokat', icon: AppIcons.duoBolt, badge: '24/7', accent: true, onTap: () {}),
    ]);
    final ribbon = find.byWidgetPredicate((w) => w is Container && w.color == AppColors.ribbon);
    expect(find.text('24/7'), findsOneWidget);
    expect(ribbon, findsNothing);
    final label = tester.widget<Text>(find.text('Tezkor navbatchi advokat'));
    expect(label.style?.color, const Color(0xFFFFFFFF));

    // Oddiy kartada esa badge — qizil lenta ("yangi").
    await _pump(tester, [ServiceItem(label: 'Hujjat', icon: AppIcons.duoDocument, badge: 'yangi', onTap: () {})]);
    expect(ribbon, findsOneWidget);
  });

  testWidgets('long names: one more line for EVERY card only when a name does not fit (narrow screen)', (tester) async {
    final items = [
      for (final t in ['Meros', 'Sheriklar, ulush va korporativ masalalar', 'Xodimlar va kadrlar (ish beruvchi uchun)'])
        ServiceItem(label: t, icon: AppIcons.duoScales, onTap: () {}),
    ];
    List<int?> lines() => [for (final t in tester.widgetList<Text>(find.byType(Text))) t.maxLines];

    await _pump(tester, items, width: 393, maxLines: 4);
    expect(lines(), [3, 3, 3]);
    await _pump(tester, items, width: 320, maxLines: 4);
    expect(lines(), [4, 4, 4], reason: 'cards in a row stay equal');
    for (final t in tester.widgetList<Text>(find.byType(Text))) {
      final p = tester.renderObject<RenderParagraph>(find.byWidget(t));
      expect(p.didExceedMaxLines, isFalse, reason: '${t.data} fits without "…"');
    }
  });

  // 2026-11-23 (advokat bosh sahifasi): uniformScale — bir to'rdagi hamma
  // nom bir xil o'lchamda; uzun so'z baribir butun sig'adi.
  testWidgets('uniformScale: one long word shrinks every name to the same size, nothing is cut', (tester) async {
    final items = [
      for (final t in ['Сканер документов', 'Файлы', 'Календарь'])
        ServiceItem(label: t, icon: AppIcons.duoScales, onTap: () {}),
    ];
    Future<List<double>> sizes({required bool uniform}) async {
      tester.view.physicalSize = const Size(320 * 3, 1200 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: MediaQuery.withClampedTextScaling(
            minScaleFactor: 1.3,
            maxScaleFactor: 1.3,
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: ServiceGrid(items: items, maxLabelLines: 3, uniformScale: uniform),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return [for (final t in tester.widgetList<Text>(find.byType(Text))) t.style!.fontSize!];
    }

    final plain = await sizes(uniform: false);
    expect(plain.toSet().length, greaterThan(1), reason: 'without it the long word shrinks alone');
    final same = await sizes(uniform: true);
    expect(same.toSet(), hasLength(1));
    expect(same.first, plain.reduce((a, b) => a < b ? a : b));
    for (final t in tester.widgetList<Text>(find.byType(Text))) {
      final p = tester.renderObject<RenderParagraph>(find.byWidget(t));
      expect(p.didExceedMaxLines, isFalse, reason: '${t.data} fits without "…"');
    }
  });

  testWidgets('a caption ("Navbatchi advokat") sits under the name in the same label space: cards stay equal, '
      'nothing is cut (320–430 pt, uz/ru/en, text ×1/×1.3)', (tester) async {
    for (final lang in ['uz', 'ru', 'en']) {
      final l = await AppLocalizations.delegate.load(Locale(lang));
      final items = [
        for (final (i, t) in [
          l.urgentGroupVideo,
          l.urgentKindChat,
          l.urgentKindTraffic,
          l.urgentGroupSecondOpinion,
        ].indexed)
          ServiceItem(
            key: ValueKey('duty-$i'),
            label: t,
            caption: l.urgentDutyMark,
            icon: AppIcons.duoScales,
            onTap: () {},
          ),
        ServiceItem(key: const ValueKey('plain'), label: 'Meros', icon: AppIcons.duoScales, onTap: () {}),
        ServiceItem(
          key: const ValueKey('long'),
          label: 'Sheriklar, ulush va korporativ masalalar',
          icon: AppIcons.duoScales,
          onTap: () {},
        ),
      ];
      for (final width in [320.0, 375.0, 393.0, 430.0]) {
        for (final scale in [1.0, 1.3]) {
          final what = '$lang ${width.toInt()} pt ×$scale';
          tester.view.physicalSize = Size(width * 3, 1600 * 3);
          tester.view.devicePixelRatio = 3;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light(),
              home: MediaQuery(
                data: MediaQueryData(size: Size(width, 1600), textScaler: TextScaler.linear(scale)),
                child: Scaffold(
                  body: Padding(
                    padding: const EdgeInsets.all(16),
                    child: ServiceGrid(items: items, labelLines: 3, maxLabelLines: 4),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: what);
          // Hamma karta bir xil balandlikda (qatorlar teng).
          final heights = {for (final it in items) tester.getSize(find.byKey(it.key!)).height.toStringAsFixed(1)};
          expect(heights, hasLength(1), reason: '$what: equal cards');
          // Nom ham, izoh ham kesilmagan ("…" yo'q) va izoh nomning ostida, brend ko'kida.
          for (final p in tester.renderObjectList<RenderParagraph>(find.byType(RichText))) {
            expect(p.didExceedMaxLines, isFalse, reason: '$what: "${p.text.toPlainText()}" fits');
          }
          for (var i = 0; i < 4; i++) {
            final card = find.byKey(ValueKey('duty-$i'));
            final caption = find.descendant(of: card, matching: find.text(l.urgentDutyMark));
            final name = find.descendant(of: card, matching: find.text(items[i].label));
            expect(caption, findsOneWidget, reason: what);
            expect(tester.getTopLeft(caption).dy, greaterThan(tester.getTopLeft(name).dy), reason: what);
            expect(tester.widget<Text>(caption).style?.color, AppTheme.light().colorScheme.primary);
            final box = tester.getRect(card);
            expect(box.contains(tester.getBottomLeft(caption) - const Offset(0, 1)), isTrue, reason: '$what: inside');
          }
        }
      }
    }
  });

  group('count badge (2026-11-21, seller home "New orders" card)', () {
    testWidgets('a small red number sits on the icon; 0 — no badge; over 99 — "99+"', (tester) async {
      await _pump(tester, [
        ServiceItem(
          key: const ValueKey('new'),
          label: 'Yangi buyurtmalar',
          icon: AppIcons.duoScales,
          count: 2,
          onTap: () {},
        ),
        ServiceItem(
          key: const ValueKey('many'),
          label: 'Faol buyurtmalar',
          icon: AppIcons.duoScales,
          count: 120,
          onTap: () {},
        ),
        ServiceItem(key: const ValueKey('none'), label: 'Xizmatlarim', icon: AppIcons.duoScales, onTap: () {}),
      ]);
      final first = find.descendant(of: find.byKey(const ValueKey('new')), matching: find.byType(Badge));
      expect(first, findsOneWidget);
      expect(find.descendant(of: first, matching: find.text('2')), findsOneWidget);
      // Belgi ustida — o'ng yuqori burchakda.
      final icon = find.descendant(of: first, matching: find.byType(DuoIcon));
      expect(tester.getCenter(find.text('2')).dx, greaterThan(tester.getCenter(icon).dx));
      expect(tester.getCenter(find.text('2')).dy, lessThan(tester.getCenter(icon).dy));
      expect(find.descendant(of: find.byKey(const ValueKey('many')), matching: find.text('99+')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const ValueKey('none')), matching: find.byType(Badge)), findsNothing);
      // Kartalar bir xil balandlikda qoladi.
      expect(
        tester.getSize(find.byKey(const ValueKey('new'))).height,
        tester.getSize(find.byKey(const ValueKey('none'))).height,
      );
    });

    testWidgets('a screen reader hears one button "name, count" and can press it', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await _pump(tester, [
        ServiceItem(label: 'Yangi buyurtmalar', icon: AppIcons.duoScales, count: 3, onTap: () => taps++),
      ]);
      final node = find.bySemanticsLabel('Yangi buyurtmalar, 3');
      expect(node, findsOneWidget);
      expect(
        tester.getSemantics(node),
        matchesSemantics(label: 'Yangi buyurtmalar, 3', isButton: true, hasTapAction: true),
      );
      await tester.tap(find.text('Yangi buyurtmalar'));
      expect(taps, 1);
      tester.semantics.tap(find.semantics.byLabel('Yangi buyurtmalar, 3'));
      expect(taps, 2);
      handle.dispose();
    });

    testWidgets('text ×1.3 and ×2 on 320 pt: the badge stays small, nothing overflows', (tester) async {
      final heights = <double>[];
      for (final scale in [1.3, 2.0]) {
        tester.view.physicalSize = const Size(320 * 3, 1400 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: MediaQuery(
              data: MediaQueryData(size: const Size(320, 1400), textScaler: TextScaler.linear(scale)),
              child: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ServiceGrid(
                    items: [
                      ServiceItem(label: 'Yangi buyurtmalar', icon: AppIcons.duoScales, count: 12, onTap: () {}),
                      ServiceItem(label: 'Faol buyurtmalar', icon: AppIcons.duoScales, onTap: () {}),
                      ServiceItem(label: 'Xizmatlarim', icon: AppIcons.duoScales, onTap: () {}),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '×$scale');
        heights.add(tester.getSize(find.text('12')).height);
        for (final p in tester.renderObjectList<RenderParagraph>(find.byType(RichText))) {
          expect(p.didExceedMaxLines, isFalse, reason: '×$scale "${p.text.toPlainText()}"');
        }
      }
      // Son yorlig'i ×1,3 dan oshmaydi — ×2 da ham o'sha o'lchamda (belgini yopmaydi).
      expect(heights.last, heights.first);
    });
  });
}
