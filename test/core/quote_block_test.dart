import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/quote_block.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts;
import 'core_kit_harness.dart';

// Iqtibos bloki (2026-11-20, mijoz savoli): uzun matn N qatordan keyin
// so'nadi va "Batafsil" — bosilsa silliq to'liq ochiladi ("Yig'ish");
// matn hech qachon "…" bilan kesilmaydi (doim to'liq joylashadi, faqat
// ko'rinadigan qismi chegaralanadi), ekran o'quvchi to'liq o'qiydi.

String _long(String lang) => kitText(
  lang,
  uz:
      "Ishdan noqonuniy bo'shatildim, oxirgi ikki oylik ish haqim to'lanmagan. Ish beruvchi buyruq nusxasini "
      "bermayapti. Sudga da'vo arizasi kerak — qaysi hujjatlarni yig'ishim kerak va muddat qancha? Kasaba "
      "uyushmasiga ham murojaat qilganman, javob kelmadi.",
  ru:
      'Меня незаконно уволили, зарплату за последние два месяца не выплатили. Работодатель не даёт копию '
      'приказа. Нужно исковое заявление в суд — какие документы собрать и какой срок? В профсоюз тоже '
      'обращался, ответа нет.',
  en:
      'I was dismissed unlawfully and my last two months of salary were not paid. The employer will not give '
      'me a copy of the order. I need a statement of claim — which documents should I collect and what is the '
      'deadline? I also wrote to the trade union and got no answer.',
);

Finder get _quoteText => find.descendant(of: find.byType(QuoteBlock), matching: find.textContaining('.'));

double _visibleHeight(WidgetTester tester) =>
    tester.getSize(find.descendant(of: find.byType(QuoteBlock), matching: find.byType(ClipRect)).first).height;

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('a short question shows whole, without "Read more"', (tester) async {
    await pumpKit(tester, const QuoteBlock("Shartnomani tekshirib bering.", label: 'Mijoz savoli'));
    expect(find.text(kitL10n('uz').coreKitReadMore), findsNothing);
    expect(find.text('Mijoz savoli'), findsOneWidget);
    await closeKit(tester);
  });

  testWidgets('a long one fades after N lines; tap opens it fully and back; never cut with "…"', (tester) async {
    final l = kitL10n('uz');
    await pumpKit(tester, QuoteBlock(_long('uz'), maxLines: 3), width: 360);
    expect(find.text(l.coreKitReadMore), findsOneWidget);
    final p = tester.renderObject<RenderParagraph>(_quoteText);
    expect(p.didExceedMaxLines, isFalse, reason: 'the whole text is laid out');
    final text = tester.widget<Text>(_quoteText);
    final painter = TextPainter(
      text: TextSpan(text: text.data, style: text.style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(tester.element(_quoteText)),
      maxLines: 3,
    )..layout(maxWidth: p.size.width);
    final three = painter.height;
    painter.dispose();
    expect(_visibleHeight(tester), closeTo(three, 1.5), reason: 'three lines are visible');
    expect(find.byType(ShaderMask), findsOneWidget, reason: 'the last visible line fades');

    await tester.tap(find.text(l.coreKitReadMore));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(_visibleHeight(tester), greaterThan(three), reason: 'opening smoothly');
    await tester.pumpAndSettle();
    expect(_visibleHeight(tester), closeTo(p.size.height, 0.5));
    expect(find.text(l.coreKitReadLess), findsOneWidget);
    expect(find.byType(ShaderMask), findsNothing);

    await tester.tap(find.text(l.coreKitReadLess));
    await tester.pumpAndSettle();
    expect(_visibleHeight(tester), closeTo(three, 1.5));
    expectWhole(tester, 'uz 360');
    await closeKit(tester);
  });

  testWidgets('reduce motion: opens at once; the screen reader gets the whole text and the expanded state', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final l = kitL10n('uz');
    await pumpKit(tester, QuoteBlock(_long('uz'), maxLines: 2), reduceMotion: true);
    final whole = find.bySemanticsLabel(RegExp('Kasaba uyushmasiga'));
    expect(whole, findsOneWidget, reason: 'the hidden part is read too');
    expect(tester.getSemantics(whole), isSemantics(isButton: true, isExpanded: false, hasTapAction: true));
    await tester.tap(find.text(l.coreKitReadMore));
    await tester.pump();
    await tester.pump();
    final p = tester.renderObject<RenderParagraph>(_quoteText);
    expect(_visibleHeight(tester), closeTo(p.size.height, 0.5));
    expect(tester.getSemantics(whole), isSemantics(isExpanded: true));
    handle.dispose();
    await closeKit(tester);
  });

  testWidgets('320–430 pt × uz/uz_Cyrl/ru/en × text ×1/1.3/2: nothing is cut, no word splits, no overflow', (
    tester,
  ) async {
    for (final lang in kitLangs) {
      for (final width in kitWidths) {
        for (final scale in kitScales) {
          await pumpKit(
            tester,
            Column(
              children: [
                QuoteBlock(
                  _long(lang),
                  maxLines: 3,
                  label: kitText(lang, uz: 'Mijoz savoli', ru: 'Вопрос клиента', en: "Client's question"),
                ),
                const SizedBox(height: 12),
                QuoteBlock(_long(lang), maxLines: 4, initiallyOpen: true),
              ],
            ),
            width: width,
            lang: lang,
            scale: scale,
            height: 2400,
          );
          expectWhole(tester, '$lang $width ×$scale');
          await closeKit(tester);
        }
      }
    }
  });
}
