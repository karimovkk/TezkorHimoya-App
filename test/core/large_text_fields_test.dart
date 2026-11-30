import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_select_field.dart';
import 'package:tezkor_himoya_app/core/widgets/phone_field.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts;

/// Katta matn (×1,3, ×2) va 320 pt ekranda tugma, telefon va tanlash
/// maydonlari: "…" bilan kesilmaydi, so'z o'rtasidan bo'linmaydi; odatiy
/// ko'rinish (standart parametrlar) o'zgarmagan.
Future<void> _pump(WidgetTester tester, Widget child, {double scale = 1, double width = 320}) async {
  tester.view.physicalSize = Size(width, 568) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('uz'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: c!,
      ),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [child]),
        ),
      ),
    ),
  );
  await tester.pump();
}

RenderParagraph _paragraph(WidgetTester tester, String text) => tester.renderObject<RenderParagraph>(find.text(text));

void _fits(WidgetTester tester, String text) {
  final p = _paragraph(tester, text);
  expect(p.didExceedMaxLines, isFalse, reason: '"$text" is cut');
  expect(
    p.getMinIntrinsicWidth(double.infinity),
    lessThanOrEqualTo(p.size.width + 0.5),
    reason: '"$text" breaks a word',
  );
}

InputDecoration _phoneDecoration(WidgetTester tester) => tester
    .widget<TextField>(find.descendant(of: find.byType(PhoneField), matching: find.byType(TextField)))
    .decoration!;

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('AppButton(wrapLabel): a long label wraps at ×2 without "…"; the default keeps the ellipsis', (
    tester,
  ) async {
    const label = 'Получить код через 0:42';
    await _pump(tester, AppButton(label: label, wrapLabel: true, onPressed: () {}), scale: 2);
    expect(tester.takeException(), isNull);
    final text = tester.widget<Text>(find.text(label));
    expect(text.overflow, isNull);
    expect(text.maxLines, isNull);
    _fits(tester, label);
    expect(_paragraph(tester, label).size.height, greaterThan(40), reason: 'wraps into two lines');

    await _pump(tester, AppButton(label: label, onPressed: () {}));
    expect(tester.widget<Text>(find.text(label)).overflow, TextOverflow.ellipsis);
  });

  testWidgets('PhoneField: the label stays inside like other fields unless it cannot fit beside "+998"', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));

    // ×1: yorliq ichida, namuna bosilganda (yorliq tepaga chiqqanda) ko'rinadi.
    await _pump(tester, PhoneField(controller: controller));
    var d = _phoneDecoration(tester);
    expect(d.floatingLabelBehavior, isNot(FloatingLabelBehavior.always));
    expect(d.labelText, l.commonPhone);
    expect(d.hintText, '90 123 45 67');
    expect(d.errorMaxLines, 3);
    _fits(tester, l.commonPhone);

    // ×1,3, 393 pt: "+998 │" yonida sig'adi — boshqa maydonlardek ichida (bo'sh maydon to'ldirilgandek
    // ko'rinmaydi).
    await _pump(tester, PhoneField(controller: controller), scale: 1.3, width: 393);
    d = _phoneDecoration(tester);
    expect(d.floatingLabelBehavior, isNot(FloatingLabelBehavior.always));
    expect(d.labelText, l.commonPhone);
    expect(d.hintText, '90 123 45 67');
    expect(tester.takeException(), isNull);
    _fits(tester, l.commonPhone);

    // 320 pt, ×1,3, uzunroq yorliq (rus tili): yonida sig'maydi — doim tepada, kichrayib; namuna sig'adi.
    await _pump(tester, PhoneField(controller: controller, label: 'Номер телефона'), scale: 1.3);
    d = _phoneDecoration(tester);
    expect(d.floatingLabelBehavior, FloatingLabelBehavior.always);
    expect(d.labelText, isNull);
    expect(d.hintText, '90 123 45 67');
    expect(tester.takeException(), isNull);
    _fits(tester, 'Номер телефона');

    // 320 pt, ×2: yorliq ham, namuna ham "+998 │" yonida sig'maydi.
    await _pump(tester, PhoneField(controller: controller), scale: 2);
    d = _phoneDecoration(tester);
    expect(d.floatingLabelBehavior, FloatingLabelBehavior.always);
    expect(d.hintText, isNull);
    expect(tester.takeException(), isNull);
    _fits(tester, l.commonPhone);

    // 430 pt, ×2: namuna joy yetgan joyda ko'rsatiladi (matn kattaligining o'zi emas, joy hal qiladi).
    await _pump(tester, PhoneField(controller: controller), scale: 2, width: 430);
    d = _phoneDecoration(tester);
    expect(d.hintText, '90 123 45 67');
    expect(tester.takeException(), isNull);
    _fits(tester, l.commonPhone);
  });

  testWidgets('PhoneField: a red state without text never clashes with an old validation message', (tester) async {
    final controller = TextEditingController(text: '90 123');
    addTearDown(controller.dispose);
    final form = GlobalKey<FormState>();
    Future<void> pump({required bool hasError}) => _pump(
      tester,
      Form(
        key: form,
        child: PhoneField(controller: controller, hasError: hasError),
      ),
    );

    await pump(hasError: false);
    expect(form.currentState!.validate(), isFalse);
    await tester.pump();
    // Eski tekshiruv xatosi turibdi; endi band raqam qizil chegarasi (matnsiz).
    await pump(hasError: true);
    expect(tester.takeException(), isNull);
    final d = _phoneDecoration(tester);
    expect(d.error, isNotNull);
    expect(d.errorText, isNull);
  });

  testWidgets('AppSelectField(fitValue): a long region name wraps and fits; the default stays single-line', (
    tester,
  ) async {
    for (final name in ["Qoraqalpog'iston Respublikasi", 'Қорақалпоғистон Республикаси']) {
      for (final scale in [1.0, 2.0]) {
        await _pump(
          tester,
          AppSelectField<int>(
            value: 1,
            label: 'Viloyat',
            fitValue: true,
            onChanged: (_) {},
            options: [SelectOption(value: 1, label: name)],
          ),
          scale: scale,
        );
        expect(tester.takeException(), isNull, reason: '$name ×$scale');
        final text = tester.widget<Text>(find.text(name));
        expect(text.overflow, isNot(TextOverflow.ellipsis), reason: '$name ×$scale');
        _fits(tester, name);
      }
    }

    await _pump(
      tester,
      AppSelectField<int>(
        value: 1,
        label: 'Viloyat',
        onChanged: (_) {},
        options: const [SelectOption(value: 1, label: "Qoraqalpog'iston Respublikasi")],
      ),
    );
    final text = tester.widget<Text>(find.text("Qoraqalpog'iston Respublikasi"));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
  });
}
