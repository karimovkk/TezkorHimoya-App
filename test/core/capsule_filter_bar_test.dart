import 'package:flutter/rendering.dart' show RenderDecoratedBox, RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts;
import 'core_kit_harness.dart';

// Filtr kapsulalari — DOIM BITTA QATOR (2026-11-24, egasi: "yetim elementlar
// bo'lib qolmasin", `design/references/image copy 54.png` — 3 + 2 bo'lib
// tushgan "Vazifalarim" kapsulalari): sig'sa — ichki joy 16 → 12 → 9 pt ga
// ixchamlashadi; sig'masa — qator suriladi (ikkinchi qator YO'Q), o'ng chetdagi
// kapsula yaqqol chiqib turadi, chet so'nadi, oxirida ingichka "tilim" yo'q;
// tanlangani o'zi ko'rinadigan joyga keladi (faqat qator suriladi, sahifa
// emas); tanlanganda kapsula eni o'zgarmaydi; rang almashishi silliq
// ("Harakatni kamaytirish"da darhol); hech narsa kesilmaydi; ≥ 48 pt.

enum _F { answer, work, urgent, docs, done }

const _widths = [320.0, 375.0, 393.0, 430.0];

List<CapsuleFilter<_F>> _items(String lang, {bool many = true}) {
  String t(String uz, String ru, String en) => kitText(lang, uz: uz, ru: ru, en: en);
  return [
    CapsuleFilter(value: _F.answer, label: t('Javob kerak', 'Нужен ответ', 'Need reply'), count: 3),
    CapsuleFilter(value: _F.work, label: t('Jarayonda', 'В работе', 'In progress'), count: 6),
    if (many) CapsuleFilter(value: _F.urgent, label: t('Tezkor', 'Срочные', 'Urgent'), count: 2),
    if (many) CapsuleFilter(value: _F.docs, label: t('Hujjatlar', 'Документы', 'Documents'), count: 4),
    CapsuleFilter(value: _F.done, label: t('Yakunlangan', 'Завершённые', 'Completed')),
  ];
}

/// "Vazifalarim" kapsulalari (skrinshotdagidek: 5 ta, sonlar bilan).
List<CapsuleFilter<_F>> _tasks(String lang) {
  String t(String uz, String ru, String en) => kitText(lang, uz: uz, ru: ru, en: en);
  return [
    CapsuleFilter(value: _F.answer, label: t('Bugun', 'Сегодня', 'Today'), count: 0),
    CapsuleFilter(value: _F.work, label: t('Bajarilishi kerak', 'К выполнению', 'To do'), count: 0),
    CapsuleFilter(value: _F.urgent, label: t('Jarayonda', 'В работе', 'In progress'), count: 1),
    CapsuleFilter(value: _F.docs, label: t('Tekshiruvda', 'На проверке', 'In review'), count: 0),
    CapsuleFilter(value: _F.done, label: t('Bajarildi', 'Выполнено', 'Done'), count: 2),
  ];
}

Finder get _bar => find.byType(CapsuleFilterBar<_F>);

Finder _pills() => find.descendant(of: _bar, matching: find.byType(AnimatedContainer));

double _pad(WidgetTester tester, int i) =>
    (tester.widget<AnimatedContainer>(_pills().at(i)).padding! as EdgeInsets).left;

int _rows(WidgetTester tester) =>
    {for (final e in _pills().evaluate()) tester.getRect(find.byWidget(e.widget)).top.round()}.length;

ScrollPosition _row(WidgetTester tester) =>
    tester.state<ScrollableState>(find.descendant(of: _bar, matching: find.byType(Scrollable))).position;

/// Qator ko'rinadigan oynasi (filtr qatori o'zi).
Rect _viewport(WidgetTester tester) =>
    tester.getRect(find.descendant(of: _bar, matching: find.byType(SingleChildScrollView)));

Rect _pill(WidgetTester tester, int i) => tester.getRect(_pills().at(i));

/// Sahifaning o'zi (tik surish).
ScrollPosition _page(WidgetTester tester) => tester.state<ScrollableState>(find.byType(Scrollable).first).position;

Color? _ink(WidgetTester tester, String text) =>
    tester.renderObject<RenderParagraph>(find.text(text)).text.style?.color;

void main() {
  setUpAll(loadPreviewFonts);

  group('layoutOf', () {
    CapsuleMeasure m(double label, [double? count]) => (label: label, count: count);

    test('fits — no scrolling, normal inner padding', () {
      final fit = CapsuleFilterBar.layoutOf([m(40), m(50), m(60)], 343);
      expect(fit.scrolls, isFalse);
      expect(fit.padding, 16);
      expect(fit.scale, 1);
    });

    test('fits only tighter — compacts instead of scrolling', () {
      // 3 × 100: 16 pt → 3 × 134 + 16 = 418; 9 pt → 3 × 120 + 12 = 372.
      final fit = CapsuleFilterBar.layoutOf([m(100), m(100), m(90)], 380);
      expect(fit.scrolls, isFalse);
      expect(fit.padding, lessThan(16));
    });

    test('does not fit — scrolls; the first cut pill peeks out clearly, the end has no sliver', () {
      final labels = [m(59, 8), m(121, 8), m(49, 8), m(93, 8), m(70, 8), m(88)];
      final fit = CapsuleFilterBar.layoutOf(labels, 361);
      expect(fit.scrolls, isTrue);
      expect(fit.scale, 1);
      final pills = [
        for (final x in labels)
          (x.label + (x.count == null ? 0 : 8 + x.count!) + 2 * fit.padding + 2).clamp(48.0, double.infinity),
      ];
      var x = 0.0;
      for (final w in pills) {
        if (x + w > 361) {
          expect(361 - x, greaterThanOrEqualTo(CapsuleFilterBar.minPeek));
          expect(x + w - 361, greaterThanOrEqualTo(CapsuleFilterBar.minHidden));
          break;
        }
        x += w + fit.gap;
      }
    });

    test('a single padding scrolls with that padding (never compacts)', () {
      final fit = CapsuleFilterBar.layoutOf([m(120), m(120), m(120)], 300, paddings: const [16]);
      expect(fit.scrolls, isTrue);
      expect(fit.padding, 16);
    });

    test('one very long label — the font shrinks for every pill, the widest still fits', () {
      final fit = CapsuleFilterBar.layoutOf([m(60), m(350)], 288);
      expect(fit.scrolls, isTrue);
      expect(fit.scale, lessThan(1));
      expect(350 * fit.scale + 2 * 16 + 2, lessThanOrEqualTo(288 + 0.01));
      expect(CapsuleFilterBar.layoutOf([m(60), m(900)], 288).scale, CapsuleFilterBar.minScale);
    });

    test('empty or unbounded — nothing to scroll', () {
      expect(CapsuleFilterBar.layoutOf([], 375).scrolls, isFalse);
      expect(CapsuleFilterBar.layoutOf([m(500), m(500)], double.infinity).scrolls, isFalse);
    });
  });

  testWidgets('roomy: 16 pt inside, one row, the row does not scroll; tighter: 12 → 9 pt', (tester) async {
    const short = [
      CapsuleFilter(value: _F.answer, label: 'Hammasi'),
      CapsuleFilter(value: _F.work, label: 'Faol'),
      CapsuleFilter(value: _F.done, label: 'Yakunlangan'),
    ];
    await pumpKit(tester, CapsuleFilterBar<_F>(items: short, value: _F.answer, onChanged: (_) {}));
    expect(_pad(tester, 0), 16);
    expect(_rows(tester), 1);
    expect(_row(tester).maxScrollExtent, 0);
    expect(
      find.descendant(of: _bar, matching: find.byType(ShaderMask)),
      findsNothing,
      reason: 'no fade when it fits',
    );
    await closeKit(tester);

    // Sotuvchi kapsulalari (sonlar bilan) 393 pt da: ixchamlashib bir qatorga sig'adi.
    await pumpKit(tester, CapsuleFilterBar<_F>(items: _items('uz', many: false), value: _F.answer, onChanged: (_) {}));
    final ctx = tester.element(_bar);
    final room = tester.getSize(_bar).width;
    final pad = _pad(tester, 0);
    expect(pad, CapsuleFilterBar.paddingFor(ctx, _items('uz', many: false), room, CapsuleFilterBar.defaultPaddings));
    expect(_rows(tester), 1, reason: 'compact padding keeps one row');
    expect(_row(tester).maxScrollExtent, 0);
    await closeKit(tester);
  });

  testWidgets('the "Vazifalarim" case (image copy 54): ONE row that scrolls, never 3 + 2', (tester) async {
    for (final lang in kitLangs) {
      await pumpKit(tester, CapsuleFilterBar<_F>(items: _tasks(lang), value: _F.answer, onChanged: (_) {}), width: 375);
      expect(_rows(tester), 1, reason: '$lang: one row');
      expectWhole(tester, '$lang 375');
      await closeKit(tester);
    }
  });

  testWidgets('does not fit: scrolls on one row, the first hidden capsule peeks out, the trailing edge fades', (
    tester,
  ) async {
    await pumpKit(tester, CapsuleFilterBar<_F>(items: _items('uz'), value: _F.answer, onChanged: (_) {}));
    expect(_rows(tester), 1);
    final row = _row(tester);
    expect(row.maxScrollExtent, greaterThan(0));
    expect(find.descendant(of: _bar, matching: find.byType(ShaderMask)), findsOneWidget);
    final view = _viewport(tester);
    var peeked = false;
    for (var i = 0; i < _pills().evaluate().length; i++) {
      final r = _pill(tester, i);
      if (r.right > view.right + 0.5) {
        expect(view.right - r.left, greaterThanOrEqualTo(CapsuleFilterBar.minPeek - 0.5), reason: 'clearly peeks');
        expect(r.right - view.right, greaterThanOrEqualTo(CapsuleFilterBar.minHidden - 0.5), reason: 'clearly cut');
        peeked = true;
        break;
      }
    }
    expect(peeked, isTrue);
    // Oxirigacha surilganda chap chetda ingichka "tilim" qolmaydi.
    row.jumpTo(row.maxScrollExtent);
    await tester.pumpAndSettle();
    for (var i = 0; i < _pills().evaluate().length; i++) {
      final r = _pill(tester, i);
      if (r.right > view.left + 0.5) {
        final shown = r.right - view.left;
        expect(shown <= 1.5 || shown >= CapsuleFilterBar.minPeek - 0.5 || r.left >= view.left - 0.5, isTrue);
        break;
      }
    }
    await closeKit(tester);
  });

  for (final reduce in [false, true]) {
    testWidgets('a selection from outside comes into view (${reduce ? 'reduce motion: at once' : 'glides'}); '
        'only the row scrolls, not the page', (tester) async {
      final value = ValueNotifier(_F.answer);
      addTearDown(value.dispose);
      await pumpKit(
        tester,
        ValueListenableBuilder<_F>(
          valueListenable: value,
          builder: (context, v, _) => Column(
            children: [
              CapsuleFilterBar<_F>(items: _items('ru'), value: v, onChanged: (x) => value.value = x),
              const SizedBox(height: 1200),
            ],
          ),
        ),
        width: 320,
        lang: 'ru',
        reduceMotion: reduce,
      );
      final row = _row(tester);
      expect(row.pixels, 0);
      value.value = _F.done;
      await tester.pump();
      await tester.pump();
      if (reduce) {
        expect(row.pixels, row.maxScrollExtent, reason: 'no animation under reduce motion');
      } else {
        expect(row.pixels, lessThan(row.maxScrollExtent), reason: 'the row glides, it does not jump');
        await tester.pumpAndSettle();
      }
      final view = _viewport(tester);
      final last = _pill(tester, 4);
      expect(last.left, greaterThanOrEqualTo(view.left - 0.5));
      expect(last.right, lessThanOrEqualTo(view.right + 0.5));
      expect(_page(tester).pixels, 0, reason: 'the page itself does not scroll');
      await closeKit(tester);
    });
  }

  testWidgets('opened with the last one selected (a link): it is visible at once', (tester) async {
    await pumpKit(
      tester,
      CapsuleFilterBar<_F>(items: _items('ru'), value: _F.done, onChanged: (_) {}),
      width: 320,
      lang: 'ru',
    );
    final view = _viewport(tester);
    final last = _pill(tester, 4);
    expect(last.right, lessThanOrEqualTo(view.right + 0.5));
    expect(_row(tester).pixels, _row(tester).maxScrollExtent);
    await closeKit(tester);
  });

  testWidgets('selecting keeps every capsule width; the colours animate (~200 ms), reduce motion — at once', (
    tester,
  ) async {
    for (final reduce in [false, true]) {
      var value = _F.answer;
      late StateSetter set;
      await pumpKit(
        tester,
        StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return CapsuleFilterBar<_F>(
              items: _items('uz', many: false),
              value: value,
              onChanged: (v) => set(() => value = v),
            );
          },
        ),
        reduceMotion: reduce,
      );
      final before = [for (var i = 0; i < 3; i++) _pill(tester, i).width];
      final cs = Theme.of(tester.element(_bar)).colorScheme;
      await tester.tap(find.text('Jarayonda'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final mid = (tester.widget<AnimatedContainer>(_pills().at(1)).decoration! as BoxDecoration).color;
      final painted = tester.renderObject<RenderDecoratedBox>(
        find.descendant(of: _pills().at(1), matching: find.byType(DecoratedBox)).first,
      );
      final now = (painted.decoration as BoxDecoration).color;
      expect(mid, cs.primary);
      if (reduce) {
        expect(now, cs.primary, reason: 'reduce motion: instant');
      } else {
        expect(now, isNot(cs.primary), reason: 'still blending at 60 ms');
      }
      await tester.pumpAndSettle();
      final after = [for (var i = 0; i < 3; i++) _pill(tester, i).width];
      for (var i = 0; i < 3; i++) {
        expect(after[i], moreOrLessEquals(before[i], epsilon: 0.01), reason: 'width of #$i stays');
      }
      await closeKit(tester);
    }
  });

  // Bitta uzun so'z kapsulaga umuman sig'masa — hamma kapsulada shrift bir xil
  // kichrayadi, so'z o'rtasidan bo'linmaydi.
  testWidgets('one word too long for the row: every label shrinks alike, the word stays whole', (tester) async {
    const items = [
      CapsuleFilter(value: _F.answer, label: 'Все', count: 12),
      CapsuleFilter(value: _F.work, label: 'Административные', count: 3),
    ];
    await pumpKit(
      tester,
      CapsuleFilterBar<_F>(items: items, value: _F.answer, onChanged: (_) {}),
      width: 320,
      lang: 'ru',
      scale: 2,
    );
    final sizes = {
      for (final e in find.descendant(of: _bar, matching: find.byType(RichText)).evaluate())
        (e.renderObject! as RenderParagraph).text.style!.fontSize!,
    };
    expect(sizes, hasLength(1), reason: 'one size for every pill');
    final base = Theme.of(tester.element(_bar)).textTheme.labelLarge!.fontSize!;
    expect(sizes.first, lessThan(base));
    final p = tester.renderObject<RenderParagraph>(find.text('Административные'));
    expect(p.size.width, greaterThanOrEqualTo(p.getMinIntrinsicWidth(double.infinity) - 0.5), reason: 'not split');
    expect(_rows(tester), 1);
    expect(tester.takeException(), isNull);
    await closeKit(tester);

    // Joy yetarli — shrift o'zgarmaydi.
    await pumpKit(
      tester,
      CapsuleFilterBar<_F>(items: items, value: _F.answer, onChanged: (_) {}),
      lang: 'ru',
    );
    expect(tester.renderObject<RenderParagraph>(find.text('Все')).text.style!.fontSize, base);
    await closeKit(tester);
  });

  testWidgets('a single padding (client orders) never compacts — it scrolls instead', (tester) async {
    await pumpKit(
      tester,
      CapsuleFilterBar<_F>(items: _items('ru'), value: _F.answer, onChanged: (_) {}, paddings: const [16]),
      width: 320,
      scale: 2,
      lang: 'ru',
    );
    for (var i = 0; i < _items('ru').length; i++) {
      expect(_pad(tester, i), 16);
    }
    expect(_rows(tester), 1);
    expectWhole(tester, 'client 320 ×2');
    await closeKit(tester);
  });

  testWidgets('tap selects: solid — blue with white text; counts next to labels; haptics; ≥ 48 pt', (tester) async {
    var value = _F.answer;
    final handle = tester.ensureSemantics();
    late StateSetter set;
    await pumpKit(
      tester,
      StatefulBuilder(
        builder: (context, setState) {
          set = setState;
          return CapsuleFilterBar<_F>(items: _items('uz'), value: value, onChanged: (v) => set(() => value = v));
        },
      ),
    );
    expect(find.text('3'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    await tester.tap(find.text('Jarayonda'));
    await tester.pumpAndSettle();
    expect(value, _F.work);
    final cs = Theme.of(tester.element(_bar)).colorScheme;
    final selected = tester.widget<AnimatedContainer>(_pills().at(1)).decoration! as BoxDecoration;
    expect(selected.color, cs.primary);
    expect(_ink(tester, 'Jarayonda'), cs.onPrimary);
    expect(_ink(tester, 'Javob kerak'), cs.onSurface);
    expect(tester.getSemantics(find.text('Jarayonda')), isSemantics(isSelected: true, isButton: true));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
    await closeKit(tester);
  });

  testWidgets('soft tone (quick choices): light fill, blue border and text; null value — none selected', (
    tester,
  ) async {
    _F? value;
    late StateSetter set;
    await pumpKit(
      tester,
      StatefulBuilder(
        builder: (context, setState) {
          set = setState;
          return CapsuleFilterBar<_F?>(
            items: const [
              CapsuleFilter(value: _F.answer, label: 'Bugun'),
              CapsuleFilter(value: _F.work, label: 'Ertaga'),
            ],
            value: value,
            tone: CapsuleTone.soft,
            onChanged: (v) => set(() => value = v),
          );
        },
      ),
    );
    final cs = Theme.of(tester.element(find.byType(CapsuleFilterBar<_F?>))).colorScheme;
    Finder pills() => find.descendant(of: find.byType(CapsuleFilterBar<_F?>), matching: find.byType(AnimatedContainer));
    for (var i = 0; i < 2; i++) {
      expect((tester.widget<AnimatedContainer>(pills().at(i)).decoration! as BoxDecoration).color, cs.surface);
    }
    await tester.tap(find.text('Ertaga'));
    await tester.pumpAndSettle();
    expect(value, _F.work);
    final d = tester.widget<AnimatedContainer>(pills().at(1)).decoration! as BoxDecoration;
    expect(d.color, isNot(cs.primary));
    expect((d.border! as Border).top.color, cs.primary);
    expect(_ink(tester, 'Ertaga'), cs.primary);
    await closeKit(tester);
  });

  testWidgets('duplicate values (backend options) do not crash', (tester) async {
    await pumpKit(
      tester,
      CapsuleFilterBar<_F>(
        items: const [
          CapsuleFilter(value: _F.answer, label: 'Bir'),
          CapsuleFilter(value: _F.answer, label: 'Ikki'),
          CapsuleFilter(value: _F.work, label: 'Uch'),
        ],
        value: _F.answer,
        onChanged: (_) {},
      ),
    );
    expect(tester.takeException(), isNull);
    expect(_rows(tester), 1);
    await closeKit(tester);
  });

  testWidgets('320–430 pt × uz/uz_Cyrl/ru/en × text ×1/1.3/2: ONE row, nothing cut, no word splits', (tester) async {
    for (final lang in kitLangs) {
      for (final width in _widths) {
        for (final scale in kitScales) {
          for (final items in [_items(lang), _tasks(lang)]) {
            await pumpKit(
              tester,
              CapsuleFilterBar<_F>(items: items, value: _F.work, onChanged: (_) {}),
              width: width,
              lang: lang,
              scale: scale,
            );
            final where = '$lang $width ×$scale';
            expectWhole(tester, where);
            expect(_rows(tester), 1, reason: '$where: one row');
            for (var i = 0; i < items.length; i++) {
              expect(_pill(tester, i).height, greaterThanOrEqualTo(CapsuleFilterBar.pillHeight - 0.01), reason: where);
              expect(_pill(tester, i).width, greaterThanOrEqualTo(CapsuleFilterBar.minPillWidth - 0.01), reason: where);
            }
            // Ixcham ichki joy faqat sig'masa: 16 pt bilan bir qatorga sig'sa — 16.
            final ctx = tester.element(_bar);
            if (CapsuleFilterBar.rowWidth(ctx, items, 16) <= tester.getSize(_bar).width) {
              expect(_pad(tester, 0), 16, reason: where);
            }
            await closeKit(tester);
          }
        }
      }
    }
  });
}
