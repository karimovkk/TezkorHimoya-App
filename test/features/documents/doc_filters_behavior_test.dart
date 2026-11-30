import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_template_category.dart';
import 'package:tezkor_himoya_app/features/documents/ui/document_requests_screen.dart';
import 'package:tezkor_himoya_app/features/documents/ui/documents_catalog_screen.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_catalog_filters.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_filter_bar.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_filter_button.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_filter_pills.dart';

import '../../../test_preview/fakes/doc_filters_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'doc_filters_harness.dart';

// C2 (Saidbek aka, 2026-11-23): filtr qatorining xatti-harakati — joylashuv
// qoidasi (sig'sa joyida, sig'masa suriladi va kesilgan kapsula yaqqol),
// tanlash so'rovni yangilaydi, tanlangani o'zi ko'rinadigan joyga keladi,
// sahifa tik surilmaydi, "Harakatni kamaytirish", bir qatorli skelet va B
// variant (filtr tugmasi → ilovaning tanlash oynasi).

final l = lookupAppLocalizations(const Locale('uz'));

/// Yo'nalishlar hech qachon yuklanmaydi (skelet ko'rinishi).
class _PendingCategories extends DocFiltersFakeRepository {
  @override
  Future<List<DocTemplateCategory>> categories() => Completer<List<DocTemplateCategory>>().future;
}

/// Ekrandagi tik ro'yxat (sahifaning o'zi) holati.
ScrollPosition _pageScroll(WidgetTester tester) => tester
    .state<ScrollableState>(find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable)).first)
    .position;

Rect _rectOf(Finder f) {
  final box = f.evaluate().single.renderObject! as RenderBox;
  return box.localToGlobal(Offset.zero) & box.size;
}

/// Hech qanday Material oyna yoki ochiladigan menyu yo'q.
void _expectNoMaterialPopups() {
  expect(find.byType(AlertDialog), findsNothing);
  expect(find.byType(Dialog), findsNothing);
  expect(find.byType(PopupMenuButton<String>), findsNothing);
  expect(find.byType(DropdownButton<String>), findsNothing);
}

void main() {
  setUpAll(loadPreviewFonts);

  group('layoutOf', () {
    const pad = DocFilterPills.paddings;

    test('everything fits — no scrolling, normal inner padding', () {
      final fit = DocFilterPills.layoutOf([40, 50, 60], 375, start: 16, end: 16);
      expect(fit.scrolls, isFalse);
      expect(fit.padding, pad.first);
      expect(fit.scale, 1);
    });

    test('fits only with a tighter padding — compacts instead of scrolling', () {
      // 3 × 100 + 2 gaps: 16 pt → 3 × 134 + 16 = 418 > 343; 12 pt → 3 × 126 + 12 = 390; 9 → 3 × 120 + 12 = 372.
      final fit = DocFilterPills.layoutOf([100, 100, 90], 410, start: 16, end: 16);
      expect(fit.scrolls, isFalse);
      expect(fit.padding, lessThan(pad.first));
    });

    test('does not fit — scrolls; the first cut pill peeks out', () {
      const labels = [59.0, 121.0, 49.0, 93.0, 70.0, 88.0];
      final fit = DocFilterPills.layoutOf(labels, 375, start: 16, end: 16);
      expect(fit.scrolls, isTrue);
      expect(fit.scale, 1);
      final pills = [for (final w in labels) w + 2 * fit.padding + 2];
      // Boshida: o'ng chetdagi kapsula yaqqol kesilgan.
      var x = 16.0;
      for (final w in pills) {
        if (x + w > 375) {
          expect(375 - x, greaterThanOrEqualTo(DocFilterPills.minPeek));
          expect(x + w - 375, greaterThanOrEqualTo(DocFilterPills.minHidden));
          break;
        }
        x += w + fit.gap;
      }
    });

    test('"Yuridik hujjatlarim" at 375 pt (uz): both ends are clean — a peek at the start, no sliver at the end', () {
      // Haqiqiy shriftdagi qalin nomlar eni: Hammasi, O'zim to'ldirganlar, AI bilan, Advokat bilan.
      const labels = [61.6, 123.7, 51.0, 94.0];
      final fit = DocFilterPills.layoutOf(labels, 375, start: 16, end: 16);
      expect(fit.scrolls, isTrue);
      expect(fit.padding, inInclusiveRange(DocFilterPills.paddings.last, DocFilterPills.paddings.first));
      final pills = [for (final w in labels) w + 2 * fit.padding + 2];
      final advokat = 16 + pills[0] + pills[1] + pills[2] + 3 * fit.gap;
      expect(375 - advokat, greaterThanOrEqualTo(DocFilterPills.minPeek));
      final cut = 16 + pills.fold(0.0, (a, w) => a + w) + 3 * fit.gap + 16 - 375;
      final hammasiRight = 16 + pills[0];
      expect(hammasiRight - cut, lessThanOrEqualTo(1), reason: 'no sliver of "Hammasi" at the end');
    });

    test('a short label ("All") is still a 48 pt pill — the peek is counted on the real widths', () {
      // Inglizcha katalog, 375 pt (haqiqiy shriftdagi qalin nomlar eni): All, Administrative, Civil, Criminal, Economic.
      const labels = [17.3, 97.7, 28.9, 55.2, 65.9];
      final fit = DocFilterPills.layoutOf(labels, 375, start: 16, end: 16);
      expect(fit.scrolls, isTrue);
      // Ekranda kapsula 48 pt dan tor bo'lmaydi.
      final pills = [
        for (final w in labels) math.max(DocFilterPills.minPillWidth, w * fit.scale + 2 * fit.padding + 2),
      ];
      var x = 16.0;
      for (final w in pills) {
        if (x + w > 375) {
          expect(375 - x, greaterThanOrEqualTo(DocFilterPills.minPeek));
          expect(x + w - 375, greaterThanOrEqualTo(DocFilterPills.minHidden));
          return;
        }
        x += w + fit.gap;
      }
      fail('the row must scroll at 375 pt');
    });

    test('a single very long label — the font shrinks for every pill, the widest still fits', () {
      final fit = DocFilterPills.layoutOf([60, 350], 320, start: 16, end: 16);
      expect(fit.scrolls, isTrue);
      expect(fit.scale, lessThan(1));
      expect(350 * fit.scale + 2 * fit.padding + 2, lessThanOrEqualTo(288 + 0.01));
      // Undan ham uzuni — shrift [minScale] dan kichraymaydi (nom kapsula ichida o'raladi, "…" yo'q).
      expect(DocFilterPills.layoutOf([60, 900], 320, start: 16, end: 16).scale, DocFilterPills.minScale);
    });

    test('empty or unbounded — nothing to scroll', () {
      expect(DocFilterPills.layoutOf([], 375).scrolls, isFalse);
      expect(DocFilterPills.layoutOf([500, 500], double.infinity).scrolls, isFalse);
    });
  });

  test('variant A (one row) is the default style', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(docFilterStyleProvider), DocFilterStyle.row);
  });

  testWidgets('catalog: a pill re-queries, is selected, comes into view; the page itself does not scroll', (
    tester,
  ) async {
    final repo = DocFiltersFakeRepository();
    await pumpDocFiltersPage(tester, const DocumentsCatalogScreen(), repo: repo);
    final row = docPillsScroll(tester);
    expect(row.pixels, 0);
    expect(tester.getSemantics(find.text(l.commonAll)), isSemantics(isSelected: true, isButton: true));

    // Oxirgisi ("Iqtisodiy") ekrandan tashqarida: surib, bosiladi.
    final economic = find.text(l.documentsCatEconomic);
    await tester.drag(find.byType(DocFilterPills<String>), const Offset(-300, 0));
    await tester.pumpAndSettle();
    await tester.tap(economic);
    await tester.pumpAndSettle();
    expect(repo.calls.last, 'catalog:legal-doc-economic');
    expect(tester.getSemantics(economic), isSemantics(isSelected: true, isButton: true));
    expect(_rectOf(docPill('legal-doc-economic')).right, lessThanOrEqualTo(375 + 0.5));
    expect(_pageScroll(tester).pixels, 0, reason: 'only the row scrolls, not the page');

    // "Hammasi"ga qaytish: qator boshiga qaytadi.
    await tester.drag(find.byType(DocFilterPills<String>), const Offset(400, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.commonAll));
    await tester.pumpAndSettle();
    expect(repo.calls.last, 'catalog:');
    expect(docPillsScroll(tester).pixels, 0);
    expect(_pageScroll(tester).pixels, 0);
    await closeDocFiltersPage(tester);
  });

  testWidgets('catalog opened with the last category selected shows it at once (27239)', (tester) async {
    await pumpDocFiltersPage(
      tester,
      const DocumentsCatalogScreen(),
      repo: DocFiltersFakeRepository(),
      category: 'legal-doc-economic',
    );
    final pill = _rectOf(docPill('legal-doc-economic'));
    expect(pill.left, greaterThanOrEqualTo(0));
    expect(pill.right, lessThanOrEqualTo(375 - 16 + 0.5));
    expect(docPillsScroll(tester).pixels, docPillsScroll(tester).maxScrollExtent);
    await closeDocFiltersPage(tester);
  });

  testWidgets('my documents: modes re-query; the selected pill is centred; widths stay', (tester) async {
    final repo = DocFiltersFakeRepository();
    await pumpDocFiltersPage(tester, const DocumentRequestsScreen(), repo: repo);
    expect(repo.calls.last, 'flow:');
    await tester.tap(find.text(l.documentsTabAi));
    await tester.pumpAndSettle();
    expect(repo.calls.last, 'flow:ai');
    final ai = _rectOf(docPill('ai'));
    // O'rtaga (yoki chetgacha) surilgan: to'liq ko'rinadi.
    expect(ai.left, greaterThanOrEqualTo(0));
    expect(ai.right, lessThanOrEqualTo(375));

    final lawyer = find.text(l.documentsTabLawyer);
    await tester.ensureVisible(lawyer);
    await tester.pumpAndSettle();
    await tester.tap(lawyer);
    await tester.pumpAndSettle();
    expect(repo.calls.last, 'flow:lawyer');
    expect(find.text(l.documentsFlowEmptyMode), findsOneWidget);
    expect(_rectOf(docPill('lawyer')).right, lessThanOrEqualTo(375 - 16 + 0.5));
    await closeDocFiltersPage(tester);
  });

  for (final reduce in [true, false]) {
    testWidgets('selection from outside: ${reduce ? 'reduce motion jumps at once' : 'animates smoothly'}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320 * 3, 600 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final value = ValueNotifier('a');
      addTearDown(value.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
              child: Scaffold(
                body: ValueListenableBuilder<String>(
                  valueListenable: value,
                  builder: (context, v, _) => DocFilterPills<String>(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    value: v,
                    items: [for (final x in 'abcdefgh'.split('')) (x, 'Yo‘nalish $x')],
                    onChanged: (x) => value.value = x,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final row = docPillsScroll(tester);
      expect(row.pixels, 0);
      value.value = 'h';
      await tester.pump();
      await tester.pump();
      if (reduce) {
        expect(row.pixels, row.maxScrollExtent, reason: 'no animation under reduce motion');
      } else {
        expect(row.pixels, lessThan(row.maxScrollExtent), reason: 'the row glides, it does not jump');
        await tester.pumpAndSettle();
        expect(row.pixels, row.maxScrollExtent);
      }
    });
  }

  testWidgets('loading categories: the skeleton is one row too (320 pt, text ×2)', (tester) async {
    await pumpDocFiltersPage(
      tester,
      const DocumentsCatalogScreen(),
      repo: _PendingCategories(),
      width: 320,
      scale: 2,
      settle: false,
    );
    final bones = find.descendant(of: find.byType(DocCatalogFilters), matching: find.byType(Skeleton));
    expect(bones, findsNWidgets(4));
    final tops = {for (final e in bones.evaluate()) (e.renderObject! as RenderBox).localToGlobal(Offset.zero).dy};
    expect(tops, hasLength(1));
    expect(tester.takeException(), isNull);
    await closeDocFiltersPage(tester);
  });

  group('variant B (filter button)', () {
    final button = [docFilterStyleProvider.overrideWithValue(DocFilterStyle.button)];

    testWidgets('catalog: "Category: Economic" opens the app sheet with counts; a choice re-queries', (tester) async {
      final repo = DocFiltersFakeRepository();
      await pumpDocFiltersPage(
        tester,
        const DocumentsCatalogScreen(),
        repo: repo,
        category: 'legal-doc-economic',
        extra: button,
      );
      expect(find.byType(DocFilterPills<String>), findsNothing);
      final label = l.docFiltersValue(l.docFiltersCategory, l.documentsCatEconomic);
      expect(find.text(label, findRichText: true), findsOneWidget);
      expect(tester.getSemantics(find.bySemanticsLabel(label)), isSemantics(label: label, isButton: true));

      await tester.tap(find.byType(DocFilterButton<String>));
      await tester.pumpAndSettle();
      _expectNoMaterialPopups();
      expect(find.text(l.documentsCategoriesTitle), findsOneWidget);
      expect(find.text(l.documentsTemplatesCount(625)), findsOneWidget);
      await tester.tap(find.text(l.documentsCatCivil));
      await tester.pumpAndSettle();
      expect(repo.calls.last, 'catalog:legal-doc-civil');
      expect(
        find.text(l.docFiltersValue(l.docFiltersCategory, l.documentsCatCivil), findRichText: true),
        findsOneWidget,
      );
      await closeDocFiltersPage(tester);
    });

    testWidgets('my documents: the method sheet re-queries by mode', (tester) async {
      final repo = DocFiltersFakeRepository();
      await pumpDocFiltersPage(tester, const DocumentRequestsScreen(), repo: repo, extra: button);
      await tester.tap(find.byType(DocFilterButton<String>));
      await tester.pumpAndSettle();
      _expectNoMaterialPopups();
      await tester.tap(find.text(l.documentsTabAi).last);
      await tester.pumpAndSettle();
      expect(repo.calls.last, 'flow:ai');
      expect(
        find.text(l.docFiltersValue(l.documentsFlowFilterLabel, l.documentsTabAi), findRichText: true),
        findsOneWidget,
      );
      await closeDocFiltersPage(tester);
    });

    testWidgets('narrow screen, big text: only the value, on one line, nothing cut (320 pt, ru, ×2)', (tester) async {
      final ru = lookupAppLocalizations(previewLocale('ru'));
      await pumpDocFiltersPage(
        tester,
        const DocumentsCatalogScreen(),
        repo: DocFiltersFakeRepository(),
        category: 'legal-doc-administrative',
        width: 320,
        lang: 'ru',
        scale: 2,
        extra: button,
      );
      expect(tester.takeException(), isNull);
      // Faqat qiymat ("Направление:" sig'madi).
      final text = find.descendant(
        of: find.byType(DocFilterButton<String>),
        matching: find.text(ru.documentsCatAdministrative, findRichText: true),
      );
      final p = text.evaluate().single.renderObject! as RenderParagraph;
      expect(p.size.width + 0.5, greaterThanOrEqualTo(p.getMaxIntrinsicWidth(double.infinity)));
      expect(tester.getSize(find.byType(DocFilterButton<String>)).height, greaterThanOrEqualTo(48));
      await closeDocFiltersPage(tester);
    });
  });
}
