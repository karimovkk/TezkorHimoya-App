import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/vertical_steps.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts;
import 'core_kit_harness.dart';

// Tik qadamlar (2026-11-20; Buyurtmalardagi "Jarayon tarixi" — endi umumiy:
// advokatning tasdiq yo'li): bajarilgan — to'q ("✓" bilan), hozirgisi — ko'k,
// keyingisi — kulrang; chiziq to'q → ko'k → kulrang; bekor qilingani "×";
// qadam ostida bitta amal (istalgan vidjet, WideButton ham); ekran o'quvchi
// holatni aytadi. Mijoz "Jarayon tarixi" piksel-aniq saqlangan (orders testlari).

String _g(String name) => 'assets/images/glyphs/$name.png';

List<VerticalStep> _steps(String lang, {Widget? action}) {
  String t(String uz, String ru, String en) => kitText(lang, uz: uz, ru: ru, en: en);
  return [
    VerticalStep(
      image: _g('person'),
      title: t('Profil', 'Профиль', 'Profile'),
      text: t("Ism, hudud, yo'nalishlar va rasm", 'Имя, регион, направления и фото', 'Name, region, areas and photo'),
    ),
    VerticalStep(
      image: _g('shield_check'),
      title: t('Shaxsni tasdiqlash', 'Подтверждение личности', 'Identity check'),
      text: t('Veb-saytda tasdiqlangan', 'Подтверждено на сайте', 'Confirmed on the website'),
    ),
    VerticalStep(
      image: _g('certificate'),
      title: t('Hujjatlar', 'Документы', 'Documents'),
      text: t(
        'Advokatlik guvohnomasi — PDF yoki rasm, 15 MB gacha',
        'Удостоверение адвоката — PDF или фото, до 15 МБ',
        "Advocate's licence — PDF or photo, up to 15 MB",
      ),
      action: action,
    ),
    VerticalStep(
      image: _g('store'),
      title: t('Xizmatlar', 'Услуги', 'Services'),
      text: t("Yo'nalish va xizmatlarni tanlang", 'Выберите направления и услуги', 'Choose areas and services'),
    ),
    VerticalStep(
      image: _g('tag'),
      title: t('Tajriba', 'Опыт', 'Experience'),
      text: t('Ixtiyoriy', 'Необязательно', 'Optional'),
    ),
  ];
}

Finder _nodes() => find.byType(CaseStepNode);

List<String?> _images(WidgetTester tester) => [for (final e in _nodes().evaluate()) (e.widget as CaseStepNode).image];

/// Qadam ostidagi chiziq ranglari (tepasi, pasti).
List<Color> _line(WidgetTester tester, int row) {
  final lines = find.byWidgetPredicate(
    (w) => w is Container && w.decoration is BoxDecoration && (w.decoration! as BoxDecoration).gradient != null,
  );
  final gradient = (tester.widget<Container>(lines.at(row)).decoration! as BoxDecoration).gradient! as LinearGradient;
  return gradient.colors;
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('states: passed (✓ when asked), current, later; the line ink → blue → grey', (tester) async {
    await pumpKit(tester, VerticalSteps(steps: _steps('uz'), current: 2, nodeSize: 36, checkPassed: true));
    final states = [for (final e in _nodes().evaluate()) (e.widget as CaseStepNode).state];
    expect(states, [
      CaseNodeState.passed,
      CaseNodeState.passed,
      CaseNodeState.current,
      CaseNodeState.later,
      CaseNodeState.later,
    ]);
    expect(_images(tester), [
      VerticalSteps.checkImage,
      VerticalSteps.checkImage,
      _g('certificate'),
      _g('store'),
      _g('tag'),
    ]);
    final p = CaseStepPalette.of(tester.element(find.byType(VerticalSteps)));
    expect(_line(tester, 0), [p.ink, p.ink]);
    expect(_line(tester, 1), [p.ink, p.active], reason: 'into the current step');
    expect(_line(tester, 2), [p.rail, p.rail]);
    expect(_line(tester, 3), [p.rail, p.rail]);
    final cs = Theme.of(tester.element(find.byType(VerticalSteps))).colorScheme;
    expect(tester.widget<Text>(find.text('Hujjatlar')).style?.color, cs.primary);
    expect(tester.widget<Text>(find.text('Profil')).style?.color, cs.onSurface);
    expect(tester.widget<Text>(find.text('Tajriba')).style?.color, cs.onSurfaceVariant);
    await closeKit(tester);
  });

  testWidgets('without checkPassed the passed steps keep their own icons; all done; a ring on the current', (
    tester,
  ) async {
    await pumpKit(tester, VerticalSteps(steps: _steps('uz'), current: 5));
    expect(_images(tester), [_g('person'), _g('shield_check'), _g('certificate'), _g('store'), _g('tag')]);
    for (final e in _nodes().evaluate()) {
      expect((e.widget as CaseStepNode).state, CaseNodeState.passed);
    }
    await closeKit(tester);

    await pumpKit(
      tester,
      const VerticalSteps(
        current: 1,
        steps: [
          VerticalStep(title: 'A', statusIndex: 0),
          VerticalStep(title: 'B', statusIndex: 1, ring: 0.4),
          VerticalStep(title: 'C', statusIndex: 2, ring: 0.9),
        ],
      ),
    );
    final ring = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is CaseRingPainter);
    expect(ring, findsOneWidget, reason: 'only the current step shows its ring');
    expect((tester.widget<CustomPaint>(ring).painter! as CaseRingPainter).fraction, 0.4);
    await closeKit(tester);
  });

  testWidgets('a cancelled step: grey ×, and the line into it stays grey', (tester) async {
    await pumpKit(
      tester,
      const VerticalSteps(
        current: 1,
        steps: [
          VerticalStep(title: 'Buyurtma berildi', text: '18.11.2026, 04:31', statusIndex: 0),
          VerticalStep(title: 'Bekor qilindi', statusIndex: 0, closed: true),
        ],
      ),
    );
    final p = CaseStepPalette.of(tester.element(find.byType(VerticalSteps)));
    expect(_line(tester, 0), [p.rail, p.rail]);
    expect(find.byIcon(AppIcons.close), findsOneWidget);
    final cs = Theme.of(tester.element(find.byType(VerticalSteps))).colorScheme;
    expect(tester.widget<Text>(find.text('Bekor qilindi')).style?.color, cs.onSurfaceVariant);
    await closeKit(tester);
  });

  testWidgets('a step action can be any widget (a wide button too) and is tappable', (tester) async {
    var taps = 0;
    await pumpKit(
      tester,
      VerticalSteps(
        steps: _steps(
          'uz',
          action: WideButton(label: 'Hujjat yuklash', icon: AppIcons.upload, onPressed: () => taps++),
        ),
        current: 2,
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Hujjat yuklash'));
    await tester.pump();
    expect(taps, 1);
    // Amal shu qadam matni ostida, keyingi qadamdan oldin.
    final action = tester.getRect(find.byType(WideButton));
    expect(action.top, greaterThan(tester.getRect(find.textContaining('15 MB')).bottom));
    expect(action.bottom, lessThan(tester.getRect(find.text('Xizmatlar')).top));
    await closeKit(tester);
  });

  testWidgets('the screen reader hears each step with its state', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpKit(tester, VerticalSteps(steps: _steps('uz'), current: 2));
    final l = kitL10n('uz');
    expect(tester.getSemantics(find.text('Profil')).value, l.coreKitStepDone);
    expect(tester.getSemantics(find.text('Hujjatlar')).value, l.coreKitStepCurrent);
    expect(tester.getSemantics(find.text('Tajriba')).value, '');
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
            VerticalSteps(
              steps: _steps(
                lang,
                action: InlineAction(
                  label: kitText(lang, uz: 'Hujjat yuklash', ru: 'Загрузить документ', en: 'Upload a document'),
                  icon: AppIcons.upload,
                  onPressed: () {},
                ),
              ),
              current: 2,
              nodeSize: 36,
              checkPassed: true,
            ),
            width: width,
            lang: lang,
            scale: scale,
            height: 1800,
          );
          expectWhole(tester, '$lang $width ×$scale');
          // Har qator kamida doira balandligida, doiralar bir-birini bosmaydi.
          final nodes = [for (var i = 0; i < 5; i++) tester.getRect(_nodes().at(i))];
          for (var i = 1; i < 5; i++) {
            expect(nodes[i].top, greaterThanOrEqualTo(nodes[i - 1].bottom), reason: '$lang $width ×$scale: row $i');
          }
          await closeKit(tester);
        }
      }
    }
  });
}
