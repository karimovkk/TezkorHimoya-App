import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts;
import 'core_kit_harness.dart';

// Karta ichidagi och amal (2026-11-20, kun tartibi va eslatmalar): 48 pt,
// och ko'k, nomi o'raladi (kesilmaydi), "›"; nofaol — kulrang va bosilmaydi;
// band — aylana va bosilmaydi; [expand] — to'liq enli.

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('48 pt, light blue, label and chevron; tap works', (tester) async {
    var taps = 0;
    final handle = tester.ensureSemantics();
    await pumpKit(tester, InlineAction(label: 'Natijani topshirish', onPressed: () => taps++));
    expect(tester.getSize(find.byType(InlineAction)).height, greaterThanOrEqualTo(48));
    expect(find.byIcon(AppIcons.chevronRight), findsOneWidget);
    final cs = Theme.of(tester.element(find.byType(InlineAction))).colorScheme;
    expect(tester.widget<Text>(find.text('Natijani topshirish')).style?.color, cs.primary);
    await tester.tap(find.byType(InlineAction));
    await tester.pump();
    expect(taps, 1);
    expect(tester.getSemantics(find.text('Natijani topshirish')), isSemantics(isButton: true, isEnabled: true));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
    await closeKit(tester);
  });

  testWidgets('own width by default (left), full width with expand; icon and no chevron', (tester) async {
    await pumpKit(
      tester,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InlineAction(label: 'Qayta yuklash', icon: AppIcons.upload, chevron: false, onPressed: () {}),
          const SizedBox(height: 8),
          InlineAction(label: 'Barcha buyurtmalar', expand: true, onPressed: () {}),
        ],
      ),
    );
    final page = tester.getSize(find.byType(Column).first).width;
    final small = tester.getRect(
      find.descendant(of: find.byType(InlineAction).first, matching: find.byType(Material)).first,
    );
    final wide = tester.getRect(
      find.descendant(of: find.byType(InlineAction).last, matching: find.byType(Material)).first,
    );
    expect(small.width, lessThan(page / 2));
    expect(small.left, 16, reason: 'starts at the left edge');
    expect(wide.width, closeTo(page, 0.5));
    expect(find.byIcon(AppIcons.upload), findsOneWidget);
    expect(
      find.descendant(of: find.byType(InlineAction).first, matching: find.byIcon(AppIcons.chevronRight)),
      findsNothing,
    );
    await closeKit(tester);
  });

  testWidgets('disabled — grey and not tappable; busy — a spinner and not tappable', (tester) async {
    var taps = 0;
    await pumpKit(
      tester,
      Column(
        children: [
          const InlineAction(label: 'Nofaol', onPressed: null),
          InlineAction(label: 'Yuborilmoqda', busy: true, onPressed: () => taps++),
        ],
      ),
      settle: false,
    );
    await tester.pump(const Duration(milliseconds: 300));
    final cs = Theme.of(tester.element(find.byType(InlineAction).first)).colorScheme;
    expect(tester.widget<Text>(find.text('Nofaol')).style?.color, cs.onSurfaceVariant);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Yuborilmoqda'));
    await tester.pump();
    expect(taps, 0);
    await closeKit(tester);
  });

  testWidgets('320–430 pt × uz/uz_Cyrl/ru/en × text ×1/1.3/2: the label wraps, never cut', (tester) async {
    for (final lang in kitLangs) {
      for (final width in kitWidths) {
        for (final scale in kitScales) {
          final label = kitText(
            lang,
            uz: "Mijozga yakuniy hujjat va izohni yuborish",
            ru: 'Отправить клиенту итоговый документ и комментарий',
            en: 'Send the final document and a note to the client',
          );
          await pumpKit(
            tester,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InlineAction(label: label, icon: AppIcons.send, onPressed: () {}),
                const SizedBox(height: 8),
                InlineAction(label: label, expand: true, onPressed: () {}),
              ],
            ),
            width: width,
            lang: lang,
            scale: scale,
          );
          expectWhole(tester, '$lang $width ×$scale');
          await closeKit(tester);
        }
      }
    }
  });
}
