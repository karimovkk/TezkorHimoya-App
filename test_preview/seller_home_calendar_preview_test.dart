// Advokat/yurist bosh sahifasidagi kalendar (2026-11-23, egasi namunalari `design/references/image copy 52.png`
// va `image copy 53.png`):
//   flutter test test_preview/seller_home_calendar_preview_test.dart
//   → build/previews/seller_home_calendar_*.png
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/calendar/month_marks.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_home_calendar.dart';

import 'preview_harness.dart';

final _today = DateTime(2026, 11, 23);

class _Page extends StatelessWidget {
  const _Page();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [SellerHomeCalendar(today: _today)],
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    await initializeDateFormatting();
  });

  final marks = calendarMonthMarksProvider.overrideWith(
    (ref, month) async => {DateTime(2026, 11, 24): 2, DateTime(2026, 11, 27): 1, DateTime(2026, 11, 23): 1},
  );

  for (final (name, lang, dark, width, scale) in const [
    ('375', 'uz', false, 375.0, 1.0),
    ('375_dark', 'uz', true, 375.0, 1.0),
    ('320_ru_x13', 'ru', false, 320.0, 1.3),
    ('430_en', 'en', false, 430.0, 1.0),
    ('375_cyrl_x2', 'uz_Cyrl', false, 375.0, 2.0),
  ]) {
    testWidgets('calendar $name', (tester) async {
      await savePreview(
        tester,
        'seller_home_calendar_$name',
        const _Page(),
        overrides: [marks],
        lang: lang,
        dark: dark,
        size: Size(width, 760),
        textScale: scale,
      );
    });
  }
}
