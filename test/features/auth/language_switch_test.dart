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
import 'package:tezkor_himoya_app/features/auth/ui/widgets/language_switch.dart';

/// Ilova kabi: til `localeProvider` dan, almashsa butun ilova qayta chiziladi.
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
    home: const Scaffold(body: Center(child: LanguageSwitch())),
  );
}

Future<Prefs> _pump(WidgetTester tester, {Map<String, Object> stored = const {}}) async {
  SharedPreferences.setMockInitialValues(stored);
  final prefs = Prefs(await SharedPreferences.getInstance());
  await tester.pumpWidget(
    ProviderScope(retry: (_, _) => null, overrides: [prefsProvider.overrideWithValue(prefs)], child: const _Host()),
  );
  await tester.pump();
  return prefs;
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.byType(LanguageSwitch));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sheet lists five languages with "eski" and "yangi" badges', (tester) async {
    await _pump(tester);
    expect(find.text("O'zbekcha"), findsOneWidget);
    await _open(tester);
    final sheet = find.byType(BottomSheet);
    for (final name in ["O'zbekcha", 'Özbekça', 'Ўзбекча', 'Русский', 'English']) {
      expect(
        find.descendant(of: sheet, matching: find.text(name)),
        findsOneWidget,
        reason: name,
      );
    }
    expect(find.descendant(of: sheet, matching: find.widgetWithText(LanguageBadge, 'eski')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.widgetWithText(LanguageBadge, 'yangi')), findsOneWidget);
    expect(find.text('Yangi lotin alifbosi: Ö, Ğ, Ş, Ç'), findsOneWidget);
    expect(find.text('Kirill yozuvi'), findsOneWidget);
    // Tartib: o'zbekcha (eski, yangi, kirill), ruscha, inglizcha.
    final ys = [
      for (final name in ["O'zbekcha", 'Özbekça', 'Ўзбекча', 'Русский', 'English'])
        tester.getTopLeft(find.descendant(of: sheet, matching: find.text(name))).dy,
    ];
    expect([...ys]..sort(), ys);
  });

  testWidgets('choosing Cyrillic switches the whole UI and is saved', (tester) async {
    final prefs = await _pump(tester);
    await _open(tester);
    await tester.tap(find.text('Ўзбекча'));
    await tester.pumpAndSettle();
    expect(prefs.locale, 'uz_Cyrl');
    expect(find.byType(BottomSheet), findsNothing);
    // Tanlagich endi joriy tilni o'z yozuvida ko'rsatadi.
    expect(find.descendant(of: find.byType(LanguageSwitch), matching: find.text('Ўзбекча')), findsOneWidget);
    await _open(tester);
    expect(find.text('Илова тили'), findsOneWidget);
    expect(find.widgetWithText(LanguageBadge, 'эски'), findsOneWidget);
    expect(find.widgetWithText(LanguageBadge, 'янги'), findsOneWidget);
    // Til nomlari o'z yozuvida qoladi.
    expect(find.text("O'zbekcha"), findsOneWidget);
    expect(find.text('Özbekça'), findsOneWidget);
  });

  testWidgets('new alphabet and back to the default', (tester) async {
    final prefs = await _pump(tester, stored: {'flutter.locale': 'uz_Latn'});
    expect(find.text('Özbekça'), findsOneWidget);
    await _open(tester);
    expect(find.text('Ilova tili'), findsOneWidget);
    await tester.tap(find.text("O'zbekcha"));
    await tester.pumpAndSettle();
    expect(prefs.locale, 'uz');
    expect(find.descendant(of: find.byType(LanguageSwitch), matching: find.text("O'zbekcha")), findsOneWidget);
  });

  testWidgets('disabled switch does not open the sheet', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = Prefs(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [prefsProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          locale: const Locale('uz'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          home: const Scaffold(body: Center(child: LanguageSwitch(enabled: false))),
        ),
      ),
    );
    await tester.tap(find.byType(LanguageSwitch));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
  });
}
