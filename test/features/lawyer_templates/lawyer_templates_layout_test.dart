import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/ui/lawyer_templates_screen.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/ui/widgets/template_tile.dart';

import '../../../test_preview/fakes/workspace_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;
import '../workspace/ws_test_app.dart';

// "Hujjat shablonlari" haqiqiy shriftlar bilan: 320–430 pt × uz / uz_Cyrl /
// ru / en × tizim matni ×1 / ×1,3 / ×2, yorug' va qorong'i tema — yo'nalish
// kapsulalari ("Административные" ×2 ham), uzun kirill nomlari va "Yana N ta"
// tugmasi kesilmaydi va so'z o'rtasidan bo'linmaydi.

void main() {
  setUpAll(loadPreviewFonts);

  for (final width in wsWidths) {
    for (final lang in wsLangs) {
      for (final scale in wsScales) {
        final dark = (wsLangs.indexOf(lang) + wsScales.indexOf(scale)).isEven;
        testWidgets('templates list: nothing cut ($width pt, $lang, ×$scale${dark ? ', dark' : ''})', (tester) async {
          await pumpWsScreen(
            tester,
            const LawyerTemplatesScreen(),
            overrides: [apiClientProvider.overrideWithValue(tplPreviewApi(total: 10))],
            width: width,
            height: 2600 * scale,
            lang: lang,
            scale: scale,
            dark: dark,
          );
          expect(find.byType(TemplateTile), findsNWidgets(10));
          expectWsWhole(tester, 'templates');
          expectWsTargets(tester, 'templates');
          await closeWsScreen(tester);
        });
      }
    }
  }
}
