// Huquqiy yo'nalishlar qatori: flutter test test_preview/legal_areas_preview_test.dart
// → build/previews/areas_*.png
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/legal_areas_row.dart';

import 'preview_harness.dart';

Widget _row({double textScale = 1}) => Builder(
  builder: (context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
    child: const Scaffold(
      body: Padding(padding: EdgeInsets.only(top: 16), child: LegalAreasRow()),
    ),
  ),
);

Future<void> _scrollToEnd(WidgetTester tester, String name) async {
  await tester.drag(find.byType(SingleChildScrollView), const Offset(-3000, 0));
  await captureCurrent(tester, name);
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('legal areas', (tester) async {
    for (final (name, width) in [
      ('areas_320', 320.0),
      ('areas_360', 360.0),
      ('areas_light', 393.0),
      ('areas_430', 430.0),
    ]) {
      // Tor ekranda sarlavha ikki qatorga o'tadi — kadr balandroq.
      await savePreview(tester, name, _row(), size: Size(width, width < 340 ? 320 : 300));
    }
    await _scrollToEnd(tester, 'areas_430_end');
    await savePreview(tester, 'areas_dark', _row(), size: const Size(393, 300), dark: true);
    await _scrollToEnd(tester, 'areas_dark_end');
    await savePreview(tester, 'areas_ru', _row(), size: const Size(393, 320), lang: 'ru');
    await _scrollToEnd(tester, 'areas_ru_end');
    await savePreview(tester, 'areas_en', _row(), size: const Size(393, 300), lang: 'en');
    await savePreview(tester, 'areas_ru_320', _row(), size: const Size(320, 320), lang: 'ru');
    await savePreview(tester, 'areas_cyrl', _row(), size: const Size(393, 300), lang: 'uz_Cyrl');
    await savePreview(tester, 'areas_latn_320', _row(), size: const Size(320, 300), lang: 'uz_Latn', dark: true);
    await savePreview(tester, 'areas_text13', _row(textScale: 1.3), size: const Size(393, 400));
    await savePreview(tester, 'areas_text20', _row(textScale: 2), size: const Size(393, 680));
    // Hamma 8 karta bitta rasmda (keng ekran — kartalar eng kengida).
    await savePreview(tester, 'areas_all', _row(), size: const Size(1720, 300));
  });
}
