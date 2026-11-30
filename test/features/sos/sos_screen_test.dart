import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;
import 'sos_fakes.dart';

/// Telefon o'lchami (pt).
void _phone(WidgetTester tester, {double width = 393, double height = 852}) {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  late AppLocalizations l;

  // Haqiqiy shriftlar (Onest, Inter): sig'ish so'z kengligiga bog'liq.
  setUpAll(() async {
    await loadPreviewFonts();
    l = await AppLocalizations.delegate.load(const Locale('uz'));
  });

  Future<FakeSosApi> open(
    WidgetTester tester, {
    FakeSosApi? api,
    Locale locale = const Locale('uz'),
    double textScale = 1,
  }) async {
    final a = api ?? FakeSosApi();
    await tester.pumpWidget(sosTestApp(a, locale: locale, textScale: textScale));
    await tester.pumpAndSettle();
    return a;
  }

  testWidgets('information only: the lead and the hotline, no form and no send button', (tester) async {
    _phone(tester);
    await open(tester);
    expect(find.text(l.sosTitle), findsOneWidget);
    expect(find.text(l.sosLead), findsOneWidget);
    expect(find.text(Env.hotline), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('the hotline card dials the number; if it cannot, the number is shown', (tester) async {
    _phone(tester);
    final launched = mockLauncher(tester);
    await open(tester);
    await tester.tap(find.text(Env.hotline));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(launched, ['tel:+998787770000']);
    expect(find.text(l.sosCallFailed(Env.hotline)), findsOneWidget);
  });

  for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('fits 320 pt: $lang, text ×$scale', (tester) async {
        _phone(tester, width: 320, height: 568);
        final parts = lang.split('_');
        final locale = parts.length > 1
            ? Locale.fromSubtags(languageCode: parts[0], scriptCode: parts[1])
            : Locale(lang);
        final t = await AppLocalizations.delegate.load(locale);
        await open(tester, locale: locale, textScale: scale);
        expect(tester.takeException(), isNull);
        expect(find.text(t.sosLead), findsOneWidget);
        await tester.scrollUntilVisible(find.text(Env.hotline), 120, scrollable: find.byType(Scrollable).first);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
