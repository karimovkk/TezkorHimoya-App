import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/choice_pill.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts;
import 'core_kit_harness.dart';

// Oyna ichidagi tanlov ([ChoicePills], 2026-11-23): bitta uslub — rad etish
// sabablari, ish holati, nazorat bandi holati, javob muddati. Tanlangani
// och ko'k, "✓" bilan; qulf paytida bosilmaydi; kapsulalar o'raladi,
// nom kesilmaydi va so'z o'rtasidan bo'linmaydi.

List<ChoiceOption<String>> _options(String lang) {
  String t(String uz, String ru, String en) => kitText(lang, uz: uz, ru: ru, en: en);
  return [
    ChoiceOption(value: 'active', label: t('Faol', 'Активное', 'Active')),
    ChoiceOption(value: 'on_hold', label: t("To'xtatilgan", 'Приостановлено', 'On hold')),
    ChoiceOption(value: 'closed', label: t('Yopilgan', 'Закрыто', 'Closed')),
    ChoiceOption(value: 'conflict', label: t("Manfaatlar to'qnashuvi", 'Конфликт интересов', 'Conflict of interest')),
  ];
}

/// Holatli namuna: tanlov o'zgaradi; [locked] — qulf.
class _Host extends StatefulWidget {
  const _Host({required this.lang, this.locked = false});

  final String lang;
  final bool locked;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  String? _value = 'active';

  @override
  Widget build(BuildContext context) => ChoicePills<String>(
    options: _options(widget.lang),
    value: _value,
    onChanged: widget.locked ? null : (v) => setState(() => _value = v),
  );
}

Finder _pill(String label) => find.ancestor(of: find.text(label), matching: find.byType(ChoicePill));

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('one is selected (blue, "✓"); a tap moves the selection; semantics say selected', (tester) async {
    await pumpKit(tester, const _Host(lang: 'uz'));
    final cs = Theme.of(tester.element(find.byType(ChoicePills<String>))).colorScheme;
    expect(tester.widget<Text>(find.text('Faol')).style?.color, cs.primary);
    expect(find.byIcon(AppIcons.check), findsOneWidget);
    expect(tester.widget<ChoicePill>(_pill('Faol')).selected, isTrue);

    await tester.tap(_pill('Yopilgan'));
    await tester.pumpAndSettle();
    expect(tester.widget<ChoicePill>(_pill('Yopilgan')).selected, isTrue);
    expect(tester.widget<ChoicePill>(_pill('Faol')).selected, isFalse);
    expect(tester.widget<Text>(find.text('Faol')).style?.color, cs.onSurface);
    expect(find.byIcon(AppIcons.check), findsOneWidget);

    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(_pill('Yopilgan')),
      isSemantics(
        label: 'Yopilgan',
        isButton: true,
        isSelected: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
    await closeKit(tester);
  });

  testWidgets('no selection (value null) — no "✓"; locked (onChanged null) — taps do nothing', (tester) async {
    await pumpKit(
      tester,
      ChoicePills<int>(
        options: const [
          ChoiceOption(value: 5, label: '5 daqiqa'),
          ChoiceOption(value: 10, label: '10 daqiqa'),
        ],
        value: null,
        onChanged: (_) {},
      ),
    );
    expect(find.byIcon(AppIcons.check), findsNothing);
    await closeKit(tester);

    await pumpKit(tester, const _Host(lang: 'uz', locked: true));
    await tester.tap(_pill('Yopilgan'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoicePill>(_pill('Faol')).selected, isTrue);
    await closeKit(tester);
  });

  testWidgets('a pill is 44 pt with a 48 pt tap target; pills wrap (8 pt apart, 4 pt between rows)', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpKit(tester, const _Host(lang: 'ru'), width: 320);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    expect(tester.getSize(_pill('Активное')).height, greaterThanOrEqualTo(48));
    final wrap = tester.widget<Wrap>(find.byType(Wrap));
    expect(wrap.spacing, 8);
    expect(wrap.runSpacing, 4);
    // 320 pt da to'rttasi bir qatorga sig'maydi — keyingi qatorga o'tadi (gorizontal surish yo'q).
    final rows = {for (final o in _options('ru')) tester.getTopLeft(_pill(o.label)).dy};
    expect(rows.length, greaterThan(1));
    handle.dispose();
    await closeKit(tester);
  });

  testWidgets('320–430 pt × uz/uz_Cyrl/ru/en × ×1/1.3/2 × light/dark: nothing is cut, no word splits', (tester) async {
    for (final dark in [false, true]) {
      for (final lang in kitLangs) {
        for (final width in kitWidths) {
          for (final scale in kitScales) {
            await pumpKit(
              tester,
              _Host(lang: lang),
              width: width,
              lang: lang,
              scale: scale,
              dark: dark,
            );
            expectWhole(tester, '$lang $width ×$scale dark:$dark');
            await closeKit(tester);
          }
        }
      }
    }
  });
}
