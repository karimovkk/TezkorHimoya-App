import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';

import '../../test_preview/fakes/form_kit_demo.dart';
import '../../test_preview/preview_harness.dart' show loadPreviewFonts;
import 'core_kit_harness.dart';

// Forma to'plami (2026-11-24, egasi: "shablon g'alati bo'lib qolgan"):
// glifli tanlov kartalari (to'r oxirgi qatorigacha to'la, yetim karta yo'q),
// qatorlar (yorliq, qiymat, xato — glif o'z joyida), matn qatori (chegarasiz,
// yo'riqnoma "…"siz), bir qatorli tezkor tanlov, saqlash paneli (kutish, ✓ va
// bir marta `onDone`, uy chizig'i va klaviatura ustida), sahifa (sarlavha bosh
// surilgach chiqadi, bo'limlar navbat bilan paydo bo'ladi) va "Yangi voqea"
// namunasi 320–430 pt × uz/uz_Cyrl/ru/en × ×1/1,3/2 da.

const _widths = [320.0, 375.0, 393.0, 430.0];

enum _T { a, b, c, d, e, f, g }

List<FormChoice<_T>> _choices(String lang, {int count = 7}) {
  String t(String uz, String ru, String en) => kitText(lang, uz: uz, ru: ru, en: en);
  final all = [
    FormChoice(value: _T.a, label: t('Sud majlisi', 'Судебное заседание', 'Court hearing'), image: _glyph('gavel')),
    FormChoice(value: _T.b, label: t('Tergov harakati', 'Следственное действие', 'Investigative action')),
    FormChoice(value: _T.c, label: t('Uchrashuv', 'Встреча', 'Meeting'), icon: AppIcons.handshake),
    FormChoice(
      value: _T.d,
      label: t('Hujjat topshirish muddati', 'Срок подачи документов', 'Filing deadline'),
      image: _glyph('document'),
    ),
    FormChoice(value: _T.e, label: t('Apellyatsiya muddati', 'Срок апелляции', 'Appeal deadline')),
    FormChoice(value: _T.f, label: t('Muddat', 'Срок', 'Deadline'), image: _glyph('hourglass')),
    FormChoice(value: _T.g, label: t('Voqea', 'Событие', 'Event'), image: _glyph('calendar')),
  ];
  return all.take(count).toList();
}

String _glyph(String name) => 'assets/images/glyphs/$name.png';

Finder _tiles() => find.descendant(of: find.byType(FormChoiceCards<_T>), matching: find.byType(AnimatedContainer));

/// To'liq sahifa (`Scaffold` o'zida): ilova temasi, tili, matn kattaligi va
/// iPhone'dagidek xavfsiz hudud.
Future<void> _pumpPage(
  WidgetTester tester,
  Widget page, {
  double width = 375,
  double height = 812,
  String lang = 'uz',
  double scale = 1,
  bool reduce = false,
  double keyboard = 0,
  bool settle = true,
}) async {
  await tester.pumpWidget(const SizedBox());
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  tester.view.padding = FakeViewPadding(top: 44 * 3, bottom: keyboard > 0 ? 0 : 34 * 3);
  tester.view.viewPadding = const FakeViewPadding(top: 44 * 3, bottom: 34 * 3);
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
  addTearDown(tester.view.reset);
  final locale = kitLocale(lang);
  if (locale.scriptCode != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = locale.toString();
  } else {
    Intl.defaultLocale = null;
  }
  addTearDown(() => Intl.defaultLocale = null);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: reduce),
        child: c!,
      ),
      home: page,
    ),
  );
  // Kutish aylanasi tinmaydi — `pumpAndSettle` tugamaydi.
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  setUpAll(loadPreviewFonts);

  group('FormChoiceCards', () {
    testWidgets('single select: a tap picks; selected — blue border, light fill and ✓; haptics-safe', (tester) async {
      var value = _T.a;
      late StateSetter set;
      await pumpKit(
        tester,
        StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return FormChoiceCards<_T>(choices: _choices('uz'), value: value, onChanged: (v) => set(() => value = v));
          },
        ),
      );
      await tester.tap(find.text('Uchrashuv'));
      await tester.pumpAndSettle();
      expect(value, _T.c);
      final cs = Theme.of(tester.element(find.byType(FormChoiceCards<_T>))).colorScheme;
      final picked = tester.widget<AnimatedContainer>(_tiles().at(2)).decoration! as BoxDecoration;
      expect((picked.border! as Border).top.color, cs.primary);
      expect(picked.color, isNot(cs.surface));
      final other = tester.widget<AnimatedContainer>(_tiles().at(0)).decoration! as BoxDecoration;
      expect(other.color, cs.surface);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Uchrashuv')),
        isSemantics(isSelected: true, isButton: true, isInMutuallyExclusiveGroup: true),
      );
      final scales = tester
          .widgetList<AnimatedScale>(
            find.descendant(of: find.byType(FormCheckMark), matching: find.byType(AnimatedScale)),
          )
          .map((s) => s.scale)
          .toList();
      expect(scales.where((s) => s == 1), hasLength(1), reason: 'exactly one ✓');
      await closeKit(tester);
    });

    testWidgets('multi select: values; disabled (onChanged null) — taps do nothing', (tester) async {
      final values = <_T>{_T.a};
      late StateSetter set;
      await pumpKit(
        tester,
        StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return FormChoiceCards<_T>(
              choices: _choices('uz', count: 3),
              values: values,
              onChanged: (v) => set(() => values.contains(v) ? values.remove(v) : values.add(v)),
            );
          },
        ),
      );
      await tester.tap(find.text('Uchrashuv'));
      await tester.pumpAndSettle();
      expect(values, {_T.a, _T.c});
      expect(
        tester.getSemantics(find.bySemanticsLabel('Uchrashuv')),
        isSemantics(isSelected: true, isButton: true, isInMutuallyExclusiveGroup: false),
      );
      await closeKit(tester);

      var taps = 0;
      await pumpKit(tester, FormChoiceCards<_T>(choices: _choices('uz', count: 3), value: _T.a, onChanged: null));
      await tester.tap(find.text('Uchrashuv'), warnIfMissed: false);
      expect(taps, 0);
      expect(tester.getSemantics(find.bySemanticsLabel('Uchrashuv')), isSemantics(isEnabled: false, isButton: true));
      await closeKit(tester);
    });

    testWidgets('the grid is full to its last row: 4 → 2 + 2, 5 → 3 + 2 (wider), 7 → 3 + 3 + one wide row', (
      tester,
    ) async {
      for (final count in [4, 5, 7]) {
        await pumpKit(
          tester,
          FormChoiceCards<_T>(
            choices: _choices('uz', count: count),
            value: _T.a,
            onChanged: (_) {},
          ),
        );
        final grid = tester.getRect(find.byType(FormChoiceCards<_T>));
        final rows = <double, List<Rect>>{};
        for (var i = 0; i < count; i++) {
          final r = tester.getRect(_tiles().at(i));
          rows.putIfAbsent(r.top.roundToDouble(), () => []).add(r);
        }
        for (final row in rows.values) {
          row.sort((a, b) => a.left.compareTo(b.left));
          expect(row.first.left, moreOrLessEquals(grid.left, epsilon: 0.5), reason: '$count: starts at the edge');
          expect(row.last.right, moreOrLessEquals(grid.right, epsilon: 0.5), reason: '$count: no gap at the end');
          final h = {for (final r in row) r.height.toStringAsFixed(1)};
          expect(h, hasLength(1), reason: '$count: equal heights in a row');
        }
        final sizes = [for (final row in rows.values) row.length];
        expect(sizes, switch (count) {
          4 => [2, 2],
          5 => [3, 2],
          _ => [3, 3, 1],
        });
        await closeKit(tester);
      }
    });

    testWidgets('320–430 pt × uz/uz_Cyrl/ru/en × ×1/1.3/2: nothing cut, no split words, rows full, ≥ 48 pt', (
      tester,
    ) async {
      for (final lang in kitLangs) {
        for (final width in _widths) {
          for (final scale in kitScales) {
            await pumpKit(
              tester,
              FormChoiceCards<_T>(choices: _choices(lang), value: _T.d, onChanged: (_) {}),
              width: width,
              lang: lang,
              scale: scale,
            );
            final where = '$lang $width ×$scale';
            expectWhole(tester, where);
            final grid = tester.getRect(find.byType(FormChoiceCards<_T>));
            for (var i = 0; i < 7; i++) {
              final r = tester.getRect(_tiles().at(i));
              expect(r.height, greaterThanOrEqualTo(48), reason: where);
              expect(r.left, greaterThanOrEqualTo(grid.left - 0.5), reason: where);
              expect(r.right, lessThanOrEqualTo(grid.right + 0.5), reason: where);
            }
            await closeKit(tester);
          }
        }
      }
    });
  });

  group('rows', () {
    testWidgets('FormFieldRow: label over the value or placeholder, chevron, tap, error under it, ≥ 56 pt', (
      tester,
    ) async {
      var taps = 0;
      await pumpKit(
        tester,
        FormSection(
          title: 'Vaqti',
          children: [
            FormFieldRow(icon: AppIcons.calendar, label: 'Sana', value: 'Seshanba, 24-noyabr', onTap: () => taps++),
            FormFieldRow(
              icon: AppIcons.timer,
              label: 'Tugashi',
              placeholder: "Ko'rsatilmagan",
              error: "Tugash vaqti boshlanishidan keyin bo'lsin",
              onTap: () {},
            ),
            const FormFieldRow(label: 'Faqat o‘qish', value: '09:00'),
          ],
        ),
      );
      final theme = Theme.of(tester.element(find.byType(FormSection)));
      await tester.tap(find.text('Seshanba, 24-noyabr'));
      expect(taps, 1);
      expect(tester.getSize(find.byType(FormFieldRow).first).height, greaterThanOrEqualTo(56));
      // Bo'sh qiymat — kulrang yo'riqnoma; xato — qizil, yorliq ham qizil.
      expect(
        tester.renderObject<RenderParagraph>(find.text("Ko'rsatilmagan")).text.style?.color,
        isNot(theme.colorScheme.onSurface),
      );
      final error = find.text("Tugash vaqti boshlanishidan keyin bo'lsin");
      expect(tester.renderObject<RenderParagraph>(error).text.style?.color, theme.colorScheme.error);
      // Glif yorliq va qiymat o'rtasida — xato matni uni pastga surmaydi.
      final glyph = tester.getCenter(
        find.descendant(of: find.byType(FormFieldRow).at(1), matching: find.byType(Image)).first,
      );
      final label = tester.getRect(find.text('Tugashi'));
      final value = tester.getRect(find.text("Ko'rsatilmagan"));
      expect(glyph.dy, moreOrLessEquals((label.top + value.bottom) / 2, epsilon: 2));
      // Bosilmaydigan qatorda "›" yo'q; sarlavha oddiy yozuvda (katta harf emas), w600.
      expect(find.byIcon(AppIcons.chevronRight), findsNWidgets(2));
      final title = tester.widget<Text>(find.text('Vaqti'));
      expect(title.style?.fontWeight, FontWeight.w600);
      expect(find.text('VAQTI'), findsNothing);
      // Kartada qatorlar orasida ikkita chiziq.
      expect(find.descendant(of: find.byType(AppCard), matching: find.byType(Divider)), findsNWidgets(2));
      await closeKit(tester);
    });

    testWidgets('FormTextRow: a tap anywhere focuses; the label turns blue; no borders; a long hint wraps, no "…"', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      String? typed;
      await pumpKit(
        tester,
        FormSection(
          children: [
            FormTextRow(
              icon: AppIcons.edit,
              label: 'Nomi',
              hint: "Masalan, mehnat nizosi bo'yicha majlis va boshqa uzun izoh",
              controller: controller,
              onChanged: (v) => typed = v,
            ),
          ],
        ),
        width: 320,
        scale: 2,
      );
      final cs = Theme.of(tester.element(find.byType(FormTextRow))).colorScheme;
      await tester.tap(find.text('Nomi'));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
      expect(tester.renderObject<RenderParagraph>(find.text('Nomi')).text.style?.color, cs.primary);
      await tester.enterText(find.byType(TextField), 'Majlis');
      expect(typed, 'Majlis');
      final decoration = tester.widget<TextField>(find.byType(TextField)).decoration!;
      expect(decoration.enabledBorder, InputBorder.none);
      expect(decoration.focusedBorder, InputBorder.none);
      expect(decoration.filled, isFalse);
      controller.clear();
      await tester.pumpAndSettle();
      final hint = tester.renderObject<RenderParagraph>(
        find.text("Masalan, mehnat nizosi bo'yicha majlis va boshqa uzun izoh"),
      );
      expect(hint.didExceedMaxLines, isFalse, reason: 'the hint is never cut with "…"');
      await closeKit(tester);
    });

    testWidgets('FormQuickChips: one row, none selected for null, a tap reports the value', (tester) async {
      String? picked;
      await pumpKit(
        tester,
        FormQuickChips<String>(
          items: const [('t', 'Bugun'), ('m', 'Ertaga'), ('w', 'Keyingi hafta')],
          value: null,
          onChanged: (v) => picked = v,
        ),
        width: 320,
        scale: 2,
      );
      final pills = find.descendant(of: find.byType(FormQuickChips<String>), matching: find.byType(AnimatedContainer));
      final tops = {for (final e in pills.evaluate()) tester.getRect(find.byWidget(e.widget)).top.round()};
      expect(tops, hasLength(1));
      final bar = tester.widget<CapsuleFilterBar<String?>>(find.byType(CapsuleFilterBar<String?>));
      expect(bar.tone, CapsuleTone.soft);
      await tester.tap(find.text('Bugun'));
      expect(picked, 't');
      expectWhole(tester, 'quick chips 320 ×2');
      await closeKit(tester);
    });
  });

  group('FormSaveBar', () {
    Widget page(FormSaveState state, {VoidCallback? onPressed, VoidCallback? onDone}) => Scaffold(
      body: Column(
        children: [
          const Expanded(child: SizedBox()),
          FormSaveBar(label: 'Saqlash', state: state, onPressed: onPressed, onDone: onDone),
        ],
      ),
    );

    testWidgets('idle taps; null — disabled; busy — a spinner and no taps', (tester) async {
      var taps = 0;
      await _pumpPage(tester, page(FormSaveState.idle, onPressed: () => taps++));
      await tester.tap(find.text('Saqlash'));
      expect(taps, 1);
      await _pumpPage(tester, page(FormSaveState.idle));
      await tester.tap(find.text('Saqlash'), warnIfMissed: false);
      expect(tester.getSemantics(find.bySemanticsLabel('Saqlash')), isSemantics(isEnabled: false, isButton: true));
      await _pumpPage(tester, page(FormSaveState.busy, onPressed: () => taps++), settle: false);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(FormSaveBar), warnIfMissed: false);
      expect(taps, 1);
      await tester.pumpWidget(const SizedBox());
    });

    for (final reduce in [false, true]) {
      testWidgets(
        'done: the button turns into a ✓ circle, then onDone once (${reduce ? 'reduce motion' : 'animated'})',
        (tester) async {
          var done = 0;
          final state = ValueNotifier(FormSaveState.busy);
          addTearDown(state.dispose);
          await _pumpPage(
            tester,
            ValueListenableBuilder<FormSaveState>(
              valueListenable: state,
              builder: (context, s, _) => page(s, onPressed: () {}, onDone: () => done++),
            ),
            reduce: reduce,
            settle: false,
          );
          final full = tester.getSize(find.byType(Material).last).width;
          expect(full, greaterThan(200));
          state.value = FormSaveState.done;
          await tester.pump();
          if (!reduce) {
            await tester.pump(const Duration(milliseconds: 150));
            final mid = tester.getSize(find.byType(Material).last).width;
            expect(mid, inExclusiveRange(FormSaveBar.height, full), reason: 'morphing');
            expect(done, 0);
          }
          await tester.pumpAndSettle();
          expect(tester.getSize(find.byType(Material).last).width, moreOrLessEquals(FormSaveBar.height, epsilon: 0.5));
          expect(find.byIcon(AppIcons.check), findsOneWidget);
          expect(done, 1);
          await tester.pump(const Duration(seconds: 2));
          expect(done, 1, reason: 'only once');
        },
      );
    }

    testWidgets('sits above the home indicator; with the keyboard up — right above the keyboard', (tester) async {
      await _pumpPage(tester, page(FormSaveState.idle, onPressed: () {}));
      final button = tester.getRect(find.byType(Material).last);
      expect(button.bottom, moreOrLessEquals(812 - 34 - 10, epsilon: 0.5));
      await _pumpPage(tester, page(FormSaveState.idle, onPressed: () {}), keyboard: 300);
      expect(tester.getRect(find.byType(Material).last).bottom, moreOrLessEquals(812 - 300 - 10, epsilon: 0.5));
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('FormScaffold', () {
    testWidgets('the app bar title shows once the hero scrolls away; sections rise in; balanced lead', (tester) async {
      final l = kitL10n('uz');
      await _pumpPage(tester, const FormKitDemo());
      final barTitle = find.descendant(of: find.byType(AppBar), matching: find.byType(AnimatedOpacity));
      expect(tester.widget<AnimatedOpacity>(barTitle).opacity, 0);
      expect(find.byType(FadeSlideIn), findsWidgets);
      // Izoh ikki qatorda va teng: ikkinchi qatorda yolg'iz so'z qolmaydi.
      final lead = tester.renderObject<RenderParagraph>(
        find.text("Sud majlisi, uchrashuv yoki muddatni kalendarga qo'shing."),
      );
      final plain = lead.text.toPlainText();
      final boxes = lead.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: plain.length));
      final widths = <int, (double, double)>{};
      for (final b in boxes) {
        final key = b.top.round();
        final (l0, r0) = widths[key] ?? (b.left, b.right);
        widths[key] = (l0 < b.left ? l0 : b.left, r0 > b.right ? r0 : b.right);
      }
      final lines = [for (final (a, b) in widths.values) b - a];
      expect(lines.length, 2, reason: 'two lines at 375 pt');
      expect(lines.last, greaterThan(lines.first * 0.6), reason: 'no orphan word');
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.widget<AnimatedOpacity>(barTitle).opacity, 1);
      expect(find.descendant(of: find.byType(AppBar), matching: find.text(l.calendarFormTitle)), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('reduce motion: no entrance animation', (tester) async {
      await _pumpPage(tester, const FormKitDemo(), reduce: true);
      expect(find.byType(FadeSlideIn), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('"Yangi voqea": 320–430 pt × uz/uz_Cyrl/ru/en × ×1/1.3/2 — nothing cut, no overflow', (tester) async {
      for (final lang in kitLangs) {
        for (final width in _widths) {
          for (final scale in kitScales) {
            await _pumpPage(tester, const FormKitDemo(showErrors: true), width: width, lang: lang, scale: scale);
            final where = '$lang $width ×$scale';
            expectWhole(tester, where);
            // Pastgacha surib, qolgan qismi ham.
            await tester.drag(find.byType(ListView), const Offset(0, -3000));
            await tester.pumpAndSettle();
            expectWhole(tester, '$where (bottom)');
          }
        }
      }
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('tap targets ≥ 48 pt', (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpPage(tester, const FormKitDemo());
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
      await tester.pumpWidget(const SizedBox());
    });
  });
}
