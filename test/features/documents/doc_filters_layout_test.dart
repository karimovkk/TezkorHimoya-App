import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/documents/ui/document_requests_screen.dart';
import 'package:tezkor_himoya_app/features/documents/ui/documents_catalog_screen.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_filter_pills.dart';

import '../../../test_preview/fakes/doc_filters_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'doc_filters_harness.dart';

// C2 (Saidbek aka, 2026-11-23): katalog ("Huquqiy hujjatlar") va "Yuridik
// hujjatlarim" filtri haqiqiy shriftlar bilan: 320–430 pt × uz / uz_Cyrl /
// ru / en × tizim matni ×1 / ×1,3 / ×2, yorug' va qorong'i tema —
// kapsulalar doim bitta qatorda, har birining nomi bitta qatorda, "…" va
// so'z bo'linishi yo'q, bosiladigan joy ≥ 48 pt, tanlangan kapsula ko'rinib
// turadi, tanlanganda kapsulalar eni o'zgarmaydi.

/// Kapsula egallagan joy (ekranda).
Rect _rectOf(Element e) {
  final box = e.renderObject! as RenderBox;
  return box.localToGlobal(Offset.zero) & box.size;
}

/// Kapsulalar bitta qatorda va hech biri kesilmagan; tanlangani [selected]
/// to'liq ko'rinadi (qator eni [width]).
void _expectOneRow(WidgetTester tester, {required double width, required String selected, required String where}) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  final pills = docPills();
  final rects = [for (final e in pills.evaluate()) _rectOf(e)];
  expect(rects, isNotEmpty, reason: '$where: no pills');
  for (final r in rects) {
    expect(r.top, moreOrLessEquals(rects.first.top, epsilon: 0.5), reason: '$where: pills wrap to another line');
    expect(r.height, greaterThanOrEqualTo(48), reason: '$where: tap target shorter than 48 pt');
    expect(r.width, greaterThanOrEqualTo(48), reason: '$where: tap target narrower than 48 pt');
  }
  for (final e in find.descendant(of: pills, matching: find.byType(RichText)).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    final text = p.text.toPlainText();
    expect(text.contains('…'), isFalse, reason: '$where: "$text" has an ellipsis');
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    // Bitta qator: paragraf eni nomning bir qatordagi enidan kam emas.
    expect(
      p.size.width + 0.5,
      greaterThanOrEqualTo(p.getMaxIntrinsicWidth(double.infinity)),
      reason: '$where: "$text" wraps inside its pill',
    );
  }
  final sel = _rectOf(docPill(selected).evaluate().single);
  expect(sel.left, greaterThanOrEqualTo(-0.5), reason: '$where: selected pill starts off-screen');
  expect(sel.right, lessThanOrEqualTo(width + 0.5), reason: '$where: selected pill ends off-screen');
}

List<double> _pillWidths() => [for (final e in docPills().evaluate()) _rectOf(e).width];

Future<void> _check(
  WidgetTester tester, {
  required double width,
  required String lang,
  double scale = 1,
  bool dark = false,
}) async {
  final l = lookupAppLocalizations(previewLocale(lang));
  final tag = '$width pt, $lang, ×$scale${dark ? ', dark' : ''}';

  // Katalog: boshlang'ich holat ("Hammasi") va skrinshotdagi holat ("Iqtisodiy" — oxirgisi).
  await pumpDocFiltersPage(
    tester,
    const DocumentsCatalogScreen(),
    repo: DocFiltersFakeRepository(),
    width: width,
    lang: lang,
    scale: scale,
    dark: dark,
  );
  _expectOneRow(tester, width: width, selected: '', where: 'catalog, all ($tag)');
  expect(docPillsScroll(tester).pixels, 0, reason: 'catalog starts at the first pill ($tag)');
  await closeDocFiltersPage(tester);

  await pumpDocFiltersPage(
    tester,
    const DocumentsCatalogScreen(),
    repo: DocFiltersFakeRepository(),
    width: width,
    lang: lang,
    scale: scale,
    dark: dark,
    category: 'legal-doc-economic',
  );
  _expectOneRow(tester, width: width, selected: 'legal-doc-economic', where: 'catalog, economic ($tag)');
  await closeDocFiltersPage(tester);

  // "Yuridik hujjatlarim": "Hammasi", keyin oxirgisi — "Advokat bilan" (27240 dagidek).
  await pumpDocFiltersPage(
    tester,
    const DocumentRequestsScreen(),
    repo: DocFiltersFakeRepository(),
    width: width,
    lang: lang,
    scale: scale,
    dark: dark,
  );
  _expectOneRow(tester, width: width, selected: '', where: 'my documents, all ($tag)');
  final before = _pillWidths();
  final lawyer = find.text(l.documentsTabLawyer);
  await tester.ensureVisible(lawyer);
  await tester.pumpAndSettle();
  await tester.tap(lawyer);
  await tester.pumpAndSettle();
  _expectOneRow(tester, width: width, selected: 'lawyer', where: 'my documents, lawyer ($tag)');
  final after = _pillWidths();
  for (final (i, w) in after.indexed) {
    expect(w, moreOrLessEquals(before[i], epsilon: 0.01), reason: 'selecting a pill must not resize the pills ($tag)');
  }
  await closeDocFiltersPage(tester);
}

void main() {
  setUpAll(loadPreviewFonts);

  const langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
  const scales = [1.0, 1.3, 2.0];

  for (final width in [320.0, 375.0, 430.0]) {
    for (final lang in langs) {
      for (final scale in scales) {
        for (final dark in [false, true]) {
          testWidgets(
            'one row, nothing cut, selection visible ($width pt, $lang, text ×$scale${dark ? ', dark' : ''})',
            (tester) => _check(tester, width: width, lang: lang, scale: scale, dark: dark),
          );
        }
      }
    }
  }

  // Oraliq enlar (Android 360, iPhone 12–16 — 390/393, Plus — 414/428).
  for (final width in [360.0, 390.0, 393.0, 414.0, 428.0]) {
    for (final lang in ['uz', 'uz_Latn', 'ru']) {
      testWidgets('one row at $width pt ($lang)', (tester) => _check(tester, width: width, lang: lang));
    }
  }

  testWidgets('375 pt, English: the short "All" pill is 48 pt wide and the cut pill still peeks out', (tester) async {
    await pumpDocFiltersPage(tester, const DocumentsCatalogScreen(), repo: DocFiltersFakeRepository(), lang: 'en');
    final rects = [for (final e in docPills().evaluate()) _rectOf(e)];
    expect(rects.first.width, greaterThanOrEqualTo(DocFilterPills.minPillWidth - 0.01));
    final cut = rects.firstWhere((r) => r.right > 375);
    expect(375 - cut.left, greaterThanOrEqualTo(DocFilterPills.minPeek - 0.5));
    expect(cut.right - 375, greaterThanOrEqualTo(DocFilterPills.minHidden - 0.5));
    await closeDocFiltersPage(tester);
  });

  testWidgets('375 pt (iPhone 11 Pro): the row scrolls and the cut pill peeks out', (tester) async {
    for (final (page, last) in [
      (const DocumentsCatalogScreen() as Widget, 'legal-doc-economic'),
      (const DocumentRequestsScreen() as Widget, 'lawyer'),
    ]) {
      await pumpDocFiltersPage(tester, page, repo: DocFiltersFakeRepository());
      final scroll = docPillsScroll(tester);
      expect(scroll.maxScrollExtent, greaterThan(0), reason: 'five / four pills do not fit 375 pt');
      // Boshida: o'ng chetdagi kapsula yaqqol kesilgan — davomi borligi bilinadi.
      final cut = [for (final e in docPills().evaluate()) _rectOf(e)].firstWhere((r) => r.right > 375);
      expect(375 - cut.left, greaterThanOrEqualTo(DocFilterPills.minPeek - 0.5));
      expect(cut.right - 375, greaterThanOrEqualTo(DocFilterPills.minHidden - 0.5));
      // Oxirgisi ko'rinmaydi, lekin surib yetiladi.
      expect(_rectOf(docPill(last).evaluate().single).right, greaterThan(375));
      await tester.drag(find.byType(DocFilterPills<String>), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(_rectOf(docPill(last).evaluate().single).right, lessThanOrEqualTo(375 - 16 + 0.5));
      await closeDocFiltersPage(tester);
    }
  });
}
