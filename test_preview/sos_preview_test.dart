// Shoshilinch yordam (SOS) ko'rinishi:
//   flutter test test_preview/sos_preview_test.dart
//   → build/previews/sos_*.png
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/sos/data/models/sos_request.dart';
import 'package:tezkor_himoya_app/features/sos/ui/sos_screen.dart';

import 'fakes/sos_fakes.dart';
import 'preview_harness.dart';

/// [textScale] — tizimdagi matn kattaligi.
Widget _screen({double textScale = 1}) => Builder(
  builder: (context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
    child: const SosScreen(),
  ),
);

/// Har ko'rinish alohida testda.
void _shot(
  String name, {
  List<SosRequest> history = const [],
  String lang = 'uz',
  bool dark = false,
  Size size = const Size(393, 852),
  double textScale = 1,
  Future<void> Function(WidgetTester tester)? then,
}) {
  testWidgets(name, (tester) async {
    await savePreview(
      tester,
      name,
      _screen(textScale: textScale),
      overrides: sosPreviewOverrides(history),
      lang: lang,
      dark: dark,
      size: size,
    );
    if (then != null) await then(tester);
  });
}

void main() {
  setUpAll(loadPreviewFonts);

  // Ma'lumot va ishonch telefoni.
  _shot('sos_info');
  _shot('sos_info_dark', dark: true);
  _shot('sos_info_ru', lang: 'ru');
  _shot('sos_info_en', lang: 'en');
  _shot('sos_info_320', size: const Size(320, 640));
  _shot('sos_info_320_ru_text20', lang: 'ru', size: const Size(320, 568), textScale: 2);
  _shot('sos_info_375_uz_cyrl_text13', lang: 'uz_Cyrl', size: const Size(375, 812), textScale: 1.3);

  // "Murojaatlarim" (faqat o'qish).
  _shot(
    'sos_history',
    history: previewSosHistory,
    then: (tester) async {
      await tester.tap(find.byIcon(AppIcons.history));
      await tester.pumpAndSettle();
      await captureCurrent(tester, 'sos_history_sheet');
    },
  );
}
