import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_case_card.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'urgent_request_fixtures.dart';

// Tezkor advokat so'rov sahifasi (2026-11-21, v3: nom, ish kartasi ichida holat
// qatori va bitta amal, kapsulalar) haqiqiy shriftlar
// bilan: 320–430 pt × uz / uz_Cyrl / ru / en × tizim matni ×1 / ×1,3 / ×2 — hech
// narsa "…" bilan kesilmaydi, so'z o'rtasidan bo'linmaydi, toshib ketmaydi;
// kapsulalar ochilgan holda ham. Guruh (7 advokat) va juda uzun LGT raqami ham.
// Pastki oyna va baholash maydonlari yorliqlari to'liq. Tugmalar ≥ 48 pt.

/// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan va hech narsa toshmagan.
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  // Matn maydonlari (yorliq, yo'riqnoma) — alohida ([_expectFieldsWhole]).
  final field = find.descendant(of: find.byType(InputDecorator), matching: find.byType(RichText)).evaluate().toSet();
  for (final e in find.byType(RichText).evaluate()) {
    if (field.contains(e)) continue;
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(text.contains('…'), isFalse, reason: '$where: "$text" has an ellipsis');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
    _expectNoLoneDot(p, where);
  }
}

/// Ajratgich "·" qator boshida yoki oxirida yolg'iz qolmagan (kapsula qiymatlari:
/// sig'masa bo'laklar ustma-ust, "·" siz).
void _expectNoLoneDot(RenderParagraph p, String where) {
  final text = p.text.toPlainText();
  if (!text.contains('·')) return;
  final painter = TextPainter(
    text: p.text,
    textAlign: p.textAlign,
    textDirection: p.textDirection,
    textScaler: p.textScaler,
    maxLines: p.maxLines,
  )..layout(maxWidth: p.size.width);
  var offset = 0;
  while (offset < text.length) {
    final line = painter.getLineBoundary(TextPosition(offset: offset));
    final s = text.substring(line.start, line.end).trim();
    expect(s.startsWith('·') || s.endsWith('·'), isFalse, reason: '$where: "$text" leaves a lone "·" on a line');
    if (line.end <= offset) break;
    offset = line.end;
    while (offset < text.length && (text[offset] == '\n' || text[offset] == ' ')) {
      offset++;
    }
  }
  painter.dispose();
}

/// Matn maydonlari (yorliq, izoh, yo'riqnoma) "…" bilan kesilmagan.
void _expectFieldsWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  final fields = find.byType(InputDecorator);
  expect(fields, findsWidgets, reason: '$where: the field is on screen');
  for (final e in find.descendant(of: fields, matching: find.byType(RichText)).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "${p.text.toPlainText()}" is cut');
  }
}

/// Bosiladigan tugmalar ≥ 48 pt.
void _expectTargets(WidgetTester tester, String where) {
  for (final e in find.byType(WideButton).evaluate()) {
    final box = e.renderObject! as RenderBox;
    if (!box.attached || !box.hasSize) continue;
    expect(box.size.height, greaterThanOrEqualTo(48), reason: '$where: a button is lower than 48 pt');
  }
}

/// Ochiladigan kapsulalarning hammasini ochadi (ichi ham tekshirilsin).
Future<void> _openCapsules(WidgetTester tester) async {
  final capsules = find.byType(InfoCapsule);
  final n = capsules.evaluate().length;
  for (var i = 0; i < n; i++) {
    final inks = find.descendant(of: capsules.at(i), matching: find.byType(InkWell));
    if (inks.evaluate().isEmpty) continue;
    // Allaqachon ochiq ("Natija") — yopilmasin.
    final open = tester.widget<InfoCapsule>(capsules.at(i)).initiallyOpen;
    if (open) continue;
    final title = inks.first;
    await tester.ensureVisible(title);
    await tester.pumpAndSettle();
    await tester.tap(title);
    await tester.pumpAndSettle();
  }
}

void main() {
  setUpAll(loadPreviewFonts);
  setUp(() => UrgentCaseCard.debugClock = () => urgentPageNow);
  tearDown(() => UrgentCaseCard.debugClock = null);

  const widths = [320.0, 375.0, 393.0, 430.0];
  const langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
  const scales = [1.0, 1.3, 2.0];
  const states = [
    UrgentPageIds.searching,
    UrgentPageIds.live,
    UrgentPageIds.done,
    UrgentPageIds.group,
    UrgentPageIds.cancelled,
    UrgentPageIds.longId,
  ];

  for (final width in widths) {
    for (final lang in langs) {
      for (final scale in scales) {
        testWidgets('request page, every capsule open: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          for (final id in states) {
            await pumpUrgentPage(tester, id, width: width, lang: lang, scale: scale, height: 1600 * scale + 900);
            _expectWhole(tester, '$id closed');
            await _openCapsules(tester);
            _expectWhole(tester, '$id open');
            _expectTargets(tester, id);
            // Raqam to'liq (kesilmaydi, bo'linmaydi).
            expect(find.textContaining('#LGT-', findRichText: true), findsOneWidget, reason: id);
            await closeUrgentPage(tester);
          }
        });
      }
    }
  }

  // Qolgan holatlar — eng tor va eng keng ekranda (+ yangi lotin).
  for (final width in [320.0, 430.0]) {
    for (final lang in [...langs, 'uz_Latn']) {
      testWidgets('other states: nothing cut ($width pt, $lang, text ×1.3 and ×2)', (tester) async {
        for (final scale in [1.3, 2.0]) {
          for (final id in [
            UrgentPageIds.accepted,
            UrgentPageIds.scheduled,
            UrgentPageIds.liveVideo,
            UrgentPageIds.ended,
            UrgentPageIds.working,
            UrgentPageIds.rated,
            UrgentPageIds.expired,
          ]) {
            await pumpUrgentPage(tester, id, width: width, lang: lang, scale: scale, height: 1600 * scale + 900);
            await _openCapsules(tester);
            _expectWhole(tester, '$id ×$scale');
            await closeUrgentPage(tester);
          }
        }
      });
    }
  }

  // Pastki oyna va baholash: maydon yorliqlari qisqa ("Sabab", "Izoh"), "ixtiyoriy" — izohda;
  // past baho — shikoyat maydoni va tushuntirish (o'raladi). Hech narsa kesilmaydi.
  for (final width in [320.0, 393.0]) {
    for (final lang in langs) {
      for (final scale in [1.3, 2.0]) {
        testWidgets('cancel sheet and rating fields are whole ($width pt, $lang, text ×$scale)', (tester) async {
          final l = lookupAppLocalizations(previewLocale(lang));
          Future<void> tapIn(Finder f) async {
            await tester.ensureVisible(f);
            await tester.pumpAndSettle();
            await tester.tap(f);
            await tester.pumpAndSettle();
          }

          await pumpUrgentPage(tester, UrgentPageIds.searching, width: width, lang: lang, scale: scale, height: 900);
          await tapIn(find.descendant(of: find.byType(InfoCapsule), matching: find.text(l.ordersReviewProblemTitle)));
          await tapIn(find.widgetWithText(WideButton, l.urgentCancelRequest));
          expect(find.byType(BottomSheet), findsOneWidget);
          _expectFieldsWhole(tester, 'cancel sheet');
          _expectWhole(tester, 'cancel sheet');
          await tapIn(find.descendant(of: find.byType(BottomSheet), matching: find.text(l.commonBack)));
          await closeUrgentPage(tester);

          await pumpUrgentPage(tester, UrgentPageIds.done, width: width, lang: lang, scale: scale, height: 900);
          await tapIn(find.byTooltip(l.urgentRateStar(1)));
          _expectFieldsWhole(tester, 'rating fields (low)');
          _expectWhole(tester, 'rating panel (low)');
          await closeUrgentPage(tester);
        });
      }
    }
  }

  testWidgets('dark theme: every state renders without errors', (tester) async {
    for (final id in UrgentPageIds.all) {
      await pumpUrgentPage(tester, id, dark: true, height: 2400);
      await _openCapsules(tester);
      _expectWhole(tester, 'dark $id');
      await closeUrgentPage(tester);
    }
  });

  testWidgets('reduce motion: the page settles at once (no entrance or rotation)', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpUrgentPage(tester, UrgentPageIds.live);
    // Jonli qo'ng'iroq holati — ish kartasidagi qatorda (v3).
    expect(find.text(AppLocalizations.of(tester.element(find.byType(UrgentCaseCard))).urgentCallActive), findsOne);
    expect(tester.takeException(), isNull);
    await closeUrgentPage(tester);
  });
}
