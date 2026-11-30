import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/language_picker.dart';
import 'package:tezkor_himoya_app/features/profile/ui/language_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/radio_dot.dart';

class _Host extends ConsumerWidget {
  const _Host();

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp(
    theme: AppTheme.light(),
    locale: ref.watch(localeProvider),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    home: const LanguageScreen(),
  );
}

Future<Prefs> _pump(WidgetTester tester, {Size size = const Size(393, 852), double textScale = 1}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = Prefs(await SharedPreferences.getInstance());
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(retry: (_, _) => null, overrides: [prefsProvider.overrideWithValue(prefs)], child: const _Host()),
  );
  await tester.pumpAndSettle();
  return prefs;
}

List<bool> _selection(WidgetTester tester) =>
    tester.widgetList<RadioDot>(find.byType(RadioDot)).map((d) => d.selected).toList();

void main() {
  testWidgets('five languages, default selected, badges and hints', (tester) async {
    await _pump(tester);
    for (final name in ["O'zbekcha", 'Özbekça', 'Ўзбекча', 'Русский', 'English']) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    expect(find.widgetWithText(LanguageBadge, 'eski'), findsOneWidget);
    expect(find.widgetWithText(LanguageBadge, 'yangi'), findsOneWidget);
    expect(find.text('Hozirgi lotin yozuvi'), findsOneWidget);
    expect(_selection(tester), [true, false, false, false, false]);
  });

  testWidgets('choosing each language updates the screen and prefs', (tester) async {
    final prefs = await _pump(tester);
    await tester.tap(find.text('Özbekça'));
    await tester.pumpAndSettle();
    expect(prefs.locale, 'uz_Latn');
    expect(_selection(tester), [false, true, false, false, false]);
    expect(find.text('Til va mavzu'), findsOneWidget);

    await tester.tap(find.text('Ўзбекча'));
    await tester.pumpAndSettle();
    expect(prefs.locale, 'uz_Cyrl');
    expect(find.text('Тил ва мавзу'), findsOneWidget);
    expect(find.widgetWithText(LanguageBadge, 'эски'), findsOneWidget);
    expect(find.text('Кирилл ёзуви'), findsOneWidget);
    expect(_selection(tester), [false, false, true, false, false]);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(prefs.locale, 'en');
    expect(find.widgetWithText(LanguageBadge, 'new'), findsOneWidget);
  });

  for (final width in [320.0, 393.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('no overflow at $width pt, text ×$scale', (tester) async {
        await _pump(tester, size: Size(width, 852), textScale: scale);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Ўзбекча'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
