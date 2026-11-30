// "Hujjat shablonlari" (yurist kutubxonasi) ko'rinishlari → build/previews/lawyer_templates_*.png
//
//   flutter test test_preview/lawyer_templates_preview_test.dart
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/ui/lawyer_templates_screen.dart';

import 'fakes/workspace_fakes.dart';
import 'preview_harness.dart';

void main() {
  setUpAll(loadPreviewFonts);

  AppLocalizations lookup(String lang) => lookupAppLocalizations(previewLocale(lang));

  Future<void> shot(
    WidgetTester tester,
    String name, {
    WsFakeApi? api,
    String lang = 'uz',
    bool dark = false,
    Size size = const Size(393, 852),
    double textScale = 1,
  }) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await savePreview(
      tester,
      name,
      const LawyerTemplatesScreen(),
      overrides: <Override>[apiClientProvider.overrideWithValue(api ?? tplPreviewApi())],
      lang: lang,
      dark: dark,
      size: size,
      textScale: textScale,
    );
  }

  testWidgets('list: light, dark, other scripts', (tester) async {
    await shot(tester, 'lawyer_templates');
    await shot(tester, 'lawyer_templates_dark', dark: true);
    await shot(tester, 'lawyer_templates_cyrl', lang: 'uz_Cyrl');
    await shot(tester, 'lawyer_templates_ru', lang: 'ru');
    await shot(tester, 'lawyer_templates_en', lang: 'en', size: const Size(375, 812));
  });

  testWidgets('category, search with no result, load more', (tester) async {
    final l = lookup('uz');
    await shot(tester, 'lawyer_templates_category');
    await tester.tap(find.text(l.lawyerTemplatesCatCriminal));
    await captureCurrent(tester, 'lawyer_templates_category');
    await tester.tap(find.text(l.commonAll));
    await tester.enterText(find.byType(TextField), 'vasiyatnoma');
    await tester.pump(LawyerTemplatesScreen.debounce);
    await captureCurrent(tester, 'lawyer_templates_no_match');
    await tester.enterText(find.byType(TextField), '');
    await captureCurrent(tester, 'lawyer_templates_more', frames: 2);
    await tester.dragUntilVisible(
      find.byKey(const ValueKey('tpl-more')),
      find.byType(Scrollable).first,
      const Offset(0, -600),
    );
    await captureCurrent(tester, 'lawyer_templates_more');
  });

  testWidgets('error and narrow screen with large text', (tester) async {
    await shot(
      tester,
      'lawyer_templates_error',
      api: WsFakeApi({
        'GET /document-template-categories': (_, _) => tplCategoriesJson(),
        'GET /document-templates-catalog': (_, _) => throw ApiError.network(),
      }),
    );
    await shot(tester, 'lawyer_templates_320_x2_ru', lang: 'ru', size: const Size(320, 700), textScale: 2);
    await shot(tester, 'lawyer_templates_320_x13_cyrl', lang: 'uz_Cyrl', size: const Size(320, 700), textScale: 1.3);
  });
}
