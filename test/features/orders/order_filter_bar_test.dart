import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_filter_bar.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;
import '../../helpers/app_harness.dart';

// Buyurtmalar filtri (2026-11-21, tekshiruv L4): 375 pt ekranda sonlar bilan
// ham bir qatorda — avval ichki joy doim 16 pt edi va ikki qatorga bo'linardi;
// endi umumiy qoidadagidek ixchamlashadi (16 → 12 → 9 pt). Shrift kichraymaydi.

void main() {
  setUpAll(loadPreviewFonts);

  const locales = {
    'uz': Locale('uz'),
    'uz_Cyrl': Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl'),
    'ru': Locale('ru'),
    'en': Locale('en'),
  };

  for (final MapEntry(key: name, value: locale) in locales.entries) {
    testWidgets('375 pt, $name: one row with counts', (tester) async {
      tester.view.physicalSize = const Size(375 * 3, 812 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        appHarness(
          locale: locale,
          const Scaffold(
            body: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: OrderFilterBar(
                value: OrderFilter.all,
                onChanged: _ignore,
                counts: {OrderFilter.all: 12, OrderFilter.active: 5, OrderFilter.done: 7},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final pills = find.descendant(
        of: find.byType(CapsuleFilterBar<OrderFilter>),
        matching: find.byType(AnimatedContainer),
      );
      expect(pills, findsNWidgets(3));
      final tops = {for (final e in pills.evaluate()) tester.getTopLeft(find.byWidget(e.widget)).dy};
      expect(tops, hasLength(1), reason: 'all three capsules on one row');
      final l = AppLocalizations.of(tester.element(find.byType(OrderFilterBar)));
      final style = tester.widget<Text>(find.text(l.ordersTabCompleted)).style;
      expect(style?.fontSize, Theme.of(tester.element(find.byType(OrderFilterBar))).textTheme.labelLarge?.fontSize);
    });
  }
}

void _ignore(OrderFilter _) {}
